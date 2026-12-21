<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Debts;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\UpdateTransaction;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Money\Support\WalletLedger;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class SaveDebt
{
    public function __construct(
        private readonly DebtTransactions $movements,
        private readonly UpdateTransaction $updateTransaction,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated: direction, counterparty_name, counterparty_phone, currency, issued_at, due_date, note, status
     */
    public function create(User $user, array $attributes, int $amountMinor, ?string $walletId, ?string $id = null): Debt
    {
        if ($id !== null && ($existing = Debt::query()->withTrashed()->find($id)) !== null) {
            return $existing->user_id === $user->id ? $existing : throw ValidationException::withMessages(['id' => __('errors.conflict')]);
        }

        return DB::transaction(function () use ($user, $attributes, $amountMinor, $walletId, $id) {
            $debt = new Debt($attributes);
            if ($id !== null) {
                $debt->id = $id;
            }
            $debt->user_id = $user->id;
            $debt->amount_minor = $amountMinor;
            $debt->paid_minor = 0;
            $debt->status = 'open';
            $debt->currency ??= $user->base_currency;

            if ($walletId !== null) {
                $this->movements->assertWalletCurrency($user, $walletId, $debt->currency);
                $debt->wallet_id = $walletId;
            }
            $debt->save();

            if ($walletId !== null) {
                $transaction = $this->movements->issue($user, $debt, $walletId, $debt->issued_at->copy()->setTimeFrom(now()));
                $debt->initial_transaction_id = $transaction->id;
                $debt->save();
            }

            $this->audit->record('debt.created', userId: $user->id, subject: $debt, changes: ['amount_minor' => $amountMinor, 'direction' => $debt->direction]);

            return $debt;
        });
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    public function update(User $user, Debt $debt, array $attributes, ?int $amountMinor): Debt
    {
        return DB::transaction(function () use ($user, $debt, $attributes, $amountMinor) {
            /** @var Debt $locked */
            $locked = Debt::query()->ownedBy($user)->lockForUpdate()->findOrFail($debt->id);
            unset($attributes['currency'], $attributes['direction']); // fixed after creation

            if ($amountMinor !== null && $amountMinor !== $locked->amount_minor) {
                if ($amountMinor < $locked->paid_minor) {
                    throw ValidationException::withMessages(['amount' => __('money.debt_amount_below_paid')]);
                }

                if ($locked->initial_transaction_id !== null) {
                    $transaction = Transaction::query()->findOrFail($locked->initial_transaction_id);
                    $state = WalletLedger::stateOf($transaction);
                    ($this->updateTransaction)($user, $transaction, new TransactionData(
                        type: $state['type'], walletId: $state['wallet_id'], amountMinor: $amountMinor,
                        occurredAt: $transaction->occurred_at, note: $transaction->note, source: 'debt',
                    ), managedByDebt: true);
                }

                $locked->amount_minor = $amountMinor;
            }

            $locked->fill($attributes);
            $locked->status = match (true) {
                ($attributes['status'] ?? null) === 'cancelled' => 'cancelled',
                $locked->paid_minor >= $locked->amount_minor => 'paid',
                default => 'open',
            };
            $locked->save();

            return $locked;
        });
    }
}
