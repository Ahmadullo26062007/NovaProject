<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Debts;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\DeleteTransaction;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\Transaction;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;

/**
 * Deletes a debt with its payments and reverts every wallet movement they caused.
 */
final class DeleteDebt
{
    public function __construct(
        private readonly DeleteTransaction $deleteTransaction,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(User $user, Debt $debt): void
    {
        DB::transaction(function () use ($user, $debt) {
            $transactionIds = $debt->payments()->whereNotNull('transaction_id')->pluck('transaction_id')->all();
            if ($debt->initial_transaction_id !== null) {
                $transactionIds[] = $debt->initial_transaction_id;
            }

            foreach (Transaction::query()->whereKey($transactionIds)->get() as $transaction) {
                ($this->deleteTransaction)($user, $transaction, managedByDebt: true);
            }

            $debt->payments()->get()->each->delete();
            $debt->delete();

            $this->audit->record('debt.deleted', userId: $user->id, subject: $debt);
        });
    }
}
