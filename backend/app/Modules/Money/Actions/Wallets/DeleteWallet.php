<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Wallets;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;

/**
 * Only an unused wallet can be deleted; a wallet with history must be archived instead,
 * so past transactions and balances stay explainable.
 */
final class DeleteWallet
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user, Wallet $wallet): void
    {
        $used = Transaction::query()
            ->where(fn ($q) => $q->where('wallet_id', $wallet->id)->orWhere('transfer_wallet_id', $wallet->id))
            ->exists();

        if ($used) {
            throw new ApiException(ErrorCode::Conflict, __('money.wallet_has_transactions'), details: ['suggestion' => 'archive']);
        }

        $wallet->delete();
        $this->audit->record('wallet.deleted', userId: $user->id, subject: $wallet);
    }
}
