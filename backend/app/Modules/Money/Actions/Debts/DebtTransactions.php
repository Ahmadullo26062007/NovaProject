<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Debts;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\CreateTransaction;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\TransactionData;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

/**
 * Wallet movements caused by debts:
 *   issuing   — lent: money leaves the wallet (expense); borrowed: money arrives (income)
 *   repayment — lent: money comes back (income);       borrowed: money leaves (expense)
 */
final class DebtTransactions
{
    public function __construct(private readonly CreateTransaction $create) {}

    public function issue(User $user, Debt $debt, string $walletId, Carbon $at): Transaction
    {
        return $this->make($user, $debt, $walletId, $debt->amount_minor, $at, $debt->direction === 'lent' ? 'expense' : 'income');
    }

    public function repay(User $user, Debt $debt, string $walletId, int $amountMinor, Carbon $at, ?string $id = null): Transaction
    {
        return $this->make($user, $debt, $walletId, $amountMinor, $at, $debt->direction === 'lent' ? 'income' : 'expense', $id);
    }

    public function assertWalletCurrency(User $user, string $walletId, string $currency): void
    {
        $wallet = Wallet::query()->ownedBy($user)->find($walletId);

        if ($wallet === null) {
            throw ValidationException::withMessages(['wallet_id' => __('money.wallet_not_found')]);
        }

        if ($wallet->currency !== $currency) {
            throw ValidationException::withMessages(['wallet_id' => __('money.transfer_amount_mismatch')]);
        }
    }

    private function make(User $user, Debt $debt, string $walletId, int $amount, Carbon $at, string $type, ?string $id = null): Transaction
    {
        [$transaction] = ($this->create)($user, new TransactionData(
            type: $type,
            walletId: $walletId,
            amountMinor: $amount,
            occurredAt: $at,
            note: mb_substr($debt->counterparty_name, 0, 100),
            source: 'debt',
            id: $id,
        ));

        return $transaction;
    }
}
