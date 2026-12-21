<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Transactions;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Events\TransactionsChanged;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Support\WalletLedger;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Facades\DB;

/**
 * Soft-deletes a transaction (sync tombstone) and reverts its effect on balances.
 */
final class DeleteTransaction
{
    public function __construct(
        private readonly WalletLedger $ledger,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(User $user, Transaction $transaction, string $actor = AuditLogger::ACTOR_USER, bool $managedByDebt = false): void
    {
        if ($transaction->source === 'debt' && ! $managedByDebt) {
            throw new ApiException(ErrorCode::Conflict, __('money.managed_by_debt'));
        }

        DB::transaction(function () use ($user, $transaction, $actor) {
            /** @var Transaction|null $locked */
            $locked = Transaction::query()->ownedBy($user)->lockForUpdate()->find($transaction->id);

            if ($locked === null) {
                return; // already deleted: deleting twice is a no-op (idempotent)
            }

            $this->ledger->apply(WalletLedger::effects(WalletLedger::stateOf($locked)), []);
            $locked->delete();
            $transaction->setRawAttributes($locked->getAttributes(), true);

            TransactionsChanged::dispatch($user->id, $locked->goal_id !== null ? [$locked->goal_id] : []);
            $this->audit->record('transaction.deleted', userId: $user->id, subject: $locked, actor: $actor, changes: [
                'type' => $locked->type, 'amount_minor' => $locked->amount_minor,
            ]);
        });
    }
}
