<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Wallets;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\WalletLedger;
use App\Support\Audit\AuditLogger;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Creates or updates a wallet. The balance is never set directly: on create it equals the
 * opening balance; later the opening balance can be corrected and the balance follows.
 */
final class SaveWallet
{
    public function __construct(
        private readonly WalletLedger $ledger,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated: name, type, currency, color, icon, include_in_total, is_archived, sort_order
     */
    public function __invoke(User $user, array $attributes, ?int $initialBalanceMinor = null, ?Wallet $wallet = null, ?string $id = null): Wallet
    {
        try {
            return DB::transaction(function () use ($user, $attributes, $initialBalanceMinor, $wallet, $id) {
                if ($wallet === null) {
                    $wallet = new Wallet($attributes);
                    if ($id !== null) {
                        $wallet->id = $id;
                    }
                    $wallet->user_id = $user->id;
                    $wallet->initial_balance_minor = $initialBalanceMinor ?? 0;
                    $wallet->balance_minor = $initialBalanceMinor ?? 0;
                    $wallet->save();
                    $this->audit->record('wallet.created', userId: $user->id, subject: $wallet);

                    return $wallet;
                }

                if (isset($attributes['currency']) && $attributes['currency'] !== $wallet->currency && $this->hasTransactions($wallet)) {
                    throw ValidationException::withMessages(['currency' => __('money.wallet_currency_locked')]);
                }

                $wallet->fill($attributes)->save();

                if ($initialBalanceMinor !== null) {
                    $this->ledger->setInitialBalance($wallet, $initialBalanceMinor);
                    $wallet->refresh();
                }

                $this->audit->record('wallet.updated', userId: $user->id, subject: $wallet);

                return $wallet;
            });
        } catch (UniqueConstraintViolationException) {
            throw ValidationException::withMessages(['name' => __('validation.unique', ['attribute' => __('validation.attributes.name')])]);
        }
    }

    private function hasTransactions(Wallet $wallet): bool
    {
        return Transaction::query()->where(fn ($q) => $q->where('wallet_id', $wallet->id)->orWhere('transfer_wallet_id', $wallet->id))->exists();
    }
}
