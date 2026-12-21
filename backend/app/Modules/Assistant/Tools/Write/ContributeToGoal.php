<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Write;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\PreparedAction;
use App\Modules\Assistant\Tools\WriteTool;
use App\Modules\Goals\Actions\ContributeToGoal as ContributeAction;
use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\MoneyInput;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Money\Support\TransactionRules;
use App\Support\Audit\AuditLogger;
use App\Support\Money\Amount;
use Illuminate\Validation\ValidationException;

final class ContributeToGoal implements WriteTool
{
    public function __construct(
        private readonly TransactionRules $rules,
        private readonly ContributeAction $contribute,
    ) {}

    public function name(): string
    {
        return 'contribute_to_goal';
    }

    public function description(): string
    {
        return "Propose moving money from one of the user's wallets into a savings goal's wallet (goals with "
            .'can_contribute=true from list_goals). NOT moved until the user confirms. amount is a decimal string in the goal currency.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'goal_id' => ToolFormat::string('Goal id from list_goals.', 'uuid'),
            'from_wallet_id' => ToolFormat::string('Source wallet id from get_balances (same currency as the goal).', 'uuid'),
            'amount' => ToolFormat::string('Positive decimal string.'),
            'note' => ToolFormat::string('Optional note, max 500 chars.'),
        ], ['goal_id', 'from_wallet_id', 'amount']);
    }

    public function rules(): array
    {
        return [
            'goal_id' => ['required', 'uuid'],
            'from_wallet_id' => ['required', 'uuid'],
            'amount' => ['required', 'string', MoneyInput::RULE],
            'note' => ['sometimes', 'string', 'max:500'],
        ];
    }

    public function prepare(User $user, array $args): PreparedAction
    {
        $goal = $this->goal($user, (string) $args['goal_id']);
        $from = Wallet::query()->ownedBy($user)->find($args['from_wallet_id']);
        if ($from === null) {
            throw ValidationException::withMessages(['from_wallet_id' => __('money.wallet_not_found')]);
        }
        if ($from->currency !== $goal->currency) {
            throw ValidationException::withMessages(['from_wallet_id' => __('goals.currency_mismatch')]);
        }

        $minor = MoneyInput::minor($args['amount'], $from->currency, 'amount');
        // Same ledger rules as the real transfer (archived wallets, same wallet, …).
        $this->rules->validate($user, new TransactionData(
            type: 'transfer', walletId: $from->id, amountMinor: $minor, occurredAt: now(),
            transferWalletId: $goal->wallet_id, goalId: $goal->id,
        ));
        $amount = Amount::toDecimal($minor, $from->currency);

        return new PreparedAction(
            payload: array_filter([
                'goal_id' => $goal->id,
                'from_wallet_id' => $from->id,
                'amount' => $amount,
                'note' => $args['note'] ?? null,
            ], fn ($v) => $v !== null),
            summary: __('assistant.summary.contribute').': '.ToolFormat::money($amount, $from->currency).' · '.$from->name.' → '.$goal->title,
        );
    }

    public function execute(User $user, array $payload): array
    {
        $goal = $this->goal($user, (string) $payload['goal_id']);
        $from = Wallet::query()->ownedBy($user)->findOrFail($payload['from_wallet_id']);

        [$transaction] = ($this->contribute)(
            $user, $goal, $from->id, MoneyInput::minor($payload['amount'], $from->currency, 'amount'),
            $payload['note'] ?? null, actor: AuditLogger::ACTOR_AI,
        );

        return ['type' => 'transaction', 'id' => $transaction->id];
    }

    private function goal(User $user, string $id): Goal
    {
        $goal = Goal::query()->ownedBy($user)->find($id);

        if ($goal === null) {
            throw ValidationException::withMessages(['goal_id' => __('assistant.goal_not_found')]);
        }
        if ($goal->progress_mode !== 'amount' || $goal->status !== 'active' || $goal->wallet_id === null) {
            throw ValidationException::withMessages(['goal_id' => __('goals.not_contributable')]);
        }

        return $goal;
    }
}
