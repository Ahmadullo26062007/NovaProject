<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Transactions;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Events\TransactionsChanged;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Money\Support\TransactionRules;
use App\Modules\Money\Support\WalletLedger;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Facades\DB;

/**
 * Changes a transaction: the old effect is reverted and the new one applied atomically,
 * whatever changed (amount, wallet, type, transfer target).
 */
final class UpdateTransaction
{
    public function __construct(
        private readonly TransactionRules $rules,
        private readonly WalletLedger $ledger,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(User $user, Transaction $transaction, TransactionData $data, string $actor = AuditLogger::ACTOR_USER, bool $managedByDebt = false): Transaction
    {
        if ($transaction->source === 'debt' && ! $managedByDebt) {
            throw new ApiException(ErrorCode::Conflict, __('money.managed_by_debt'));
        }

        return DB::transaction(function () use ($user, $transaction, $data, $actor) {
            /** @var Transaction $locked */
            $locked = Transaction::query()->ownedBy($user)->lockForUpdate()->findOrFail($transaction->id);
            $before = WalletLedger::stateOf($locked);
            $oldGoal = $locked->goal_id;

            $walletChanged = $data->walletId !== $locked->wallet_id || $data->transferWalletId !== $locked->transfer_wallet_id;
            $wallet = $this->rules->validate($user, $data, allowArchived: ! $walletChanged);

            $locked->fill($data->attributes());
            $locked->currency = $wallet->currency;

            $this->ledger->apply(WalletLedger::effects($before), WalletLedger::effects(WalletLedger::stateOf($locked)));
            $changes = $locked->getDirty();
            $locked->save();

            TransactionsChanged::dispatch($user->id, array_values(array_unique(array_filter([$oldGoal, $locked->goal_id]))));
            $this->audit->record('transaction.updated', userId: $user->id, subject: $locked, actor: $actor, changes: [
                'fields' => array_keys($changes),
                'before' => ['amount_minor' => $before['amount_minor'], 'wallet_id' => $before['wallet_id'], 'type' => $before['type']],
            ]);

            return $locked;
        });
    }
}
