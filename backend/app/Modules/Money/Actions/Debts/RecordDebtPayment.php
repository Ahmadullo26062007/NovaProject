<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Debts;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\DeleteTransaction;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\DebtPayment;
use App\Modules\Money\Models\Transaction;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Repayments. debts.paid_minor and status always follow the payments; an optional wallet
 * gets the matching income/expense.
 */
final class RecordDebtPayment
{
    public function __construct(
        private readonly DebtTransactions $movements,
        private readonly DeleteTransaction $deleteTransaction,
        private readonly AuditLogger $audit,
    ) {}

    public function add(User $user, Debt $debt, int $amountMinor, Carbon $paidAt, ?string $walletId, ?string $note, ?string $id = null): DebtPayment
    {
        if ($id !== null && ($existing = DebtPayment::query()->withTrashed()->find($id)) !== null) {
            return $existing->user_id === $user->id ? $existing : throw ValidationException::withMessages(['id' => __('errors.conflict')]);
        }

        return DB::transaction(function () use ($user, $debt, $amountMinor, $paidAt, $walletId, $note, $id) {
            /** @var Debt $locked */
            $locked = Debt::query()->ownedBy($user)->lockForUpdate()->findOrFail($debt->id);

            if ($locked->status === 'cancelled') {
                throw ValidationException::withMessages(['debt' => __('money.debt_closed')]);
            }

            if ($amountMinor > $locked->amount_minor - $locked->paid_minor) {
                throw ValidationException::withMessages(['amount' => __('money.debt_overpaid')]);
            }

            $payment = new DebtPayment(['amount_minor' => $amountMinor, 'paid_at' => $paidAt, 'note' => $note]);
            if ($id !== null) {
                $payment->id = $id;
            }
            $payment->user_id = $user->id;
            $payment->debt_id = $locked->id;

            if ($walletId !== null) {
                $this->movements->assertWalletCurrency($user, $walletId, $locked->currency);
                $payment->wallet_id = $walletId;
                $payment->transaction_id = $this->movements->repay($user, $locked, $walletId, $amountMinor, $paidAt)->id;
            }
            $payment->save();

            $locked->paid_minor += $amountMinor;
            $locked->status = $locked->paid_minor >= $locked->amount_minor ? 'paid' : 'open';
            $locked->save();
            $debt->setRawAttributes($locked->getAttributes(), true);

            $this->audit->record('debt.payment_added', userId: $user->id, subject: $payment, changes: ['amount_minor' => $amountMinor]);

            return $payment;
        });
    }

    public function remove(User $user, Debt $debt, DebtPayment $payment): void
    {
        DB::transaction(function () use ($user, $debt, $payment) {
            /** @var Debt $locked */
            $locked = Debt::query()->ownedBy($user)->lockForUpdate()->findOrFail($debt->id);

            if ($payment->transaction_id !== null && ($transaction = Transaction::query()->find($payment->transaction_id)) !== null) {
                ($this->deleteTransaction)($user, $transaction, managedByDebt: true);
            }

            $payment->delete();

            $locked->paid_minor = max(0, $locked->paid_minor - $payment->amount_minor);
            if ($locked->status !== 'cancelled') {
                $locked->status = $locked->paid_minor >= $locked->amount_minor ? 'paid' : 'open';
            }
            $locked->save();

            $this->audit->record('debt.payment_deleted', userId: $user->id, subject: $payment);
        });
    }
}
