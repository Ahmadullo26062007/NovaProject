<?php

declare(strict_types=1);

namespace App\Modules\Goals\Actions;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\CreateTransaction;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\TransactionData;
use App\Support\Audit\AuditLogger;
use Illuminate\Validation\ValidationException;

/**
 * "Put money towards the goal": a transfer from one of the user's wallets into the goal's
 * savings wallet, linked to the goal. Goes through the money ledger like any transaction.
 */
final class ContributeToGoal
{
    public function __construct(private readonly CreateTransaction $create) {}

    /**
     * @return array{0: Transaction, 1: bool}
     */
    public function __invoke(User $user, Goal $goal, string $fromWalletId, int $amountMinor, ?string $note = null, ?string $id = null, string $actor = AuditLogger::ACTOR_USER): array
    {
        if ($goal->progress_mode !== 'amount' || $goal->status !== 'active') {
            throw ValidationException::withMessages(['goal' => __('goals.not_contributable')]);
        }

        if ($goal->wallet_id === null) {
            throw ValidationException::withMessages(['wallet_id' => __('goals.wallet_required')]);
        }

        $from = Wallet::query()->ownedBy($user)->find($fromWalletId);
        if ($from !== null && $from->currency !== $goal->currency) {
            throw ValidationException::withMessages(['from_wallet_id' => __('goals.currency_mismatch')]);
        }

        return ($this->create)($user, new TransactionData(
            type: 'transfer',
            walletId: $fromWalletId,
            amountMinor: $amountMinor,
            occurredAt: now(),
            transferWalletId: $goal->wallet_id,
            note: $note ?? $goal->title,
            goalId: $goal->id,
            source: $actor === AuditLogger::ACTOR_AI ? 'ai' : 'manual',
            id: $id,
        ), $actor);
    }
}
