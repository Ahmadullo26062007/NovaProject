<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Write;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\PreparedAction;
use App\Modules\Assistant\Tools\WriteTool;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\CreateTransaction as CreateTransactionAction;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\MoneyInput;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Money\Support\TransactionRules;
use App\Support\Audit\AuditLogger;
use App\Support\Money\Amount;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

final class CreateTransaction implements WriteTool
{
    public function __construct(
        private readonly TransactionRules $rules,
        private readonly CreateTransactionAction $create,
    ) {}

    public function name(): string
    {
        return 'create_transaction';
    }

    public function description(): string
    {
        return 'Propose recording an income or expense. It is NOT saved until the user confirms the card shown in the app. '
            .'Get wallet_id from get_balances and category_id from list_categories (same type). '
            .'amount is a positive decimal string in the wallet currency, e.g. "150000" or "12.50".';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'type' => ToolFormat::enum(['expense', 'income'], 'expense or income.'),
            'amount' => ToolFormat::string('Positive decimal string, e.g. "150000".'),
            'wallet_id' => ToolFormat::string('Wallet id from get_balances.', 'uuid'),
            'category_id' => ToolFormat::string('Category id from list_categories, same type. Optional.', 'uuid'),
            'occurred_at' => ToolFormat::string('Local date-time "YYYY-MM-DD HH:MM" or date. Default now.'),
            'note' => ToolFormat::string('Short note, max 500 chars.'),
        ], ['type', 'amount', 'wallet_id']);
    }

    public function rules(): array
    {
        return [
            'type' => ['required', Rule::in(['expense', 'income'])],
            'amount' => ['required', 'string', MoneyInput::RULE],
            'wallet_id' => ['required', 'uuid'],
            'category_id' => ['sometimes', 'uuid'],
            'occurred_at' => ['sometimes', 'date'],
            'note' => ['sometimes', 'string', 'max:500'],
        ];
    }

    public function prepare(User $user, array $args): PreparedAction
    {
        $wallet = Wallet::query()->ownedBy($user)->find($args['wallet_id']);
        if ($wallet === null) {
            throw ValidationException::withMessages(['wallet_id' => __('money.wallet_not_found')]);
        }

        $data = $this->data($user, $args, $wallet->currency);
        $this->rules->validate($user, $data);

        $category = $data->categoryId === null ? null : Category::query()->ownedBy($user)->find($data->categoryId);
        $amount = Amount::toDecimal($data->amountMinor, $wallet->currency);

        return new PreparedAction(
            payload: array_filter([
                'type' => $data->type,
                'amount' => $amount,
                'wallet_id' => $wallet->id,
                'category_id' => $data->categoryId,
                'occurred_at' => $data->occurredAt->copy()->setTimezone($user->timezone)->toIso8601String(),
                'note' => $data->note,
            ], fn ($v) => $v !== null),
            summary: implode(' · ', array_filter([
                __('assistant.summary.'.$data->type).': '.ToolFormat::money($amount, $wallet->currency),
                $category?->name,
                $wallet->name,
                ToolFormat::displayDateTime($data->occurredAt, $user),
            ])),
        );
    }

    public function execute(User $user, array $payload): array
    {
        $wallet = Wallet::query()->ownedBy($user)->findOrFail($payload['wallet_id']);
        [$transaction] = ($this->create)($user, $this->data($user, $payload, $wallet->currency, 'ai'), AuditLogger::ACTOR_AI);

        return ['type' => 'transaction', 'id' => $transaction->id];
    }

    /**
     * @param  array<string, mixed>  $args
     */
    private function data(User $user, array $args, string $currency, string $source = 'manual'): TransactionData
    {
        return new TransactionData(
            type: (string) $args['type'],
            walletId: (string) $args['wallet_id'],
            amountMinor: MoneyInput::minor($args['amount'], $currency, 'amount'),
            occurredAt: isset($args['occurred_at']) ? Carbon::parse((string) $args['occurred_at'], $user->timezone)->utc() : now(),
            categoryId: $args['category_id'] ?? null,
            note: $args['note'] ?? null,
            source: $source,
        );
    }
}
