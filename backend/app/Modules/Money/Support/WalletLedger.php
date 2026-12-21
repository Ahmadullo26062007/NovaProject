<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use LogicException;

/**
 * The only code that changes wallets.balance_minor (docs/DATABASE.md §4).
 *
 * Invariant: balance = initial_balance + Σ effect(t) over non-deleted transactions, where
 *   income   → +amount on wallet
 *   expense  → −amount on wallet
 *   transfer → −amount on wallet, +transfer_amount (or amount) on transfer_wallet
 *
 * Callers must run inside DB::transaction(); wallets are locked FOR UPDATE in id order
 * so that concurrent writers cannot deadlock or lose updates.
 */
final class WalletLedger
{
    /**
     * Balance deltas of one transaction state.
     *
     * @param  array{type: string, wallet_id: string, transfer_wallet_id: ?string, amount_minor: int, transfer_amount_minor: ?int}  $state
     * @return array<string, int> wallet id => delta
     */
    public static function effects(array $state): array
    {
        $amount = (int) $state['amount_minor'];

        return match ($state['type']) {
            'income' => [$state['wallet_id'] => $amount],
            'expense' => [$state['wallet_id'] => -$amount],
            'transfer' => [
                $state['wallet_id'] => -$amount,
                (string) $state['transfer_wallet_id'] => (int) ($state['transfer_amount_minor'] ?? $amount),
            ],
            default => throw new LogicException("Unknown transaction type {$state['type']}."),
        };
    }

    /**
     * @return array{type: string, wallet_id: string, transfer_wallet_id: ?string, amount_minor: int, transfer_amount_minor: ?int}
     */
    public static function stateOf(Transaction $transaction, bool $original = false): array
    {
        $get = static fn (string $key) => $original ? $transaction->getOriginal($key) : $transaction->getAttribute($key);

        return [
            'type' => (string) $get('type'),
            'wallet_id' => (string) $get('wallet_id'),
            'transfer_wallet_id' => $get('transfer_wallet_id'),
            'amount_minor' => (int) $get('amount_minor'),
            'transfer_amount_minor' => $get('transfer_amount_minor') === null ? null : (int) $get('transfer_amount_minor'),
        ];
    }

    /**
     * Locks the given wallets (FOR UPDATE, ordered by id) and returns them keyed by id.
     *
     * @param  list<string>  $walletIds
     * @return Collection<string, Wallet>
     */
    public function lock(array $walletIds): Collection
    {
        $this->assertInTransaction();
        $ids = array_values(array_unique(array_filter($walletIds)));
        sort($ids);

        /** @var Collection<string, Wallet> $wallets */
        $wallets = Wallet::query()->withTrashed()->whereKey($ids)->orderBy('id')->lockForUpdate()->get()->keyBy('id');

        return $wallets;
    }

    /**
     * Applies "new − old" deltas. Pass [] as $old on create, [] as $new on delete.
     *
     * @param  array<string, int>  $old
     * @param  array<string, int>  $new
     */
    public function apply(array $old, array $new): void
    {
        $this->assertInTransaction();

        $deltas = [];
        foreach ($old as $wallet => $delta) {
            $deltas[$wallet] = ($deltas[$wallet] ?? 0) - $delta;
        }
        foreach ($new as $wallet => $delta) {
            $deltas[$wallet] = ($deltas[$wallet] ?? 0) + $delta;
        }

        $deltas = array_filter($deltas, static fn (int $d) => $d !== 0);
        if ($deltas === []) {
            return;
        }

        $this->lock(array_keys($deltas));

        foreach ($deltas as $walletId => $delta) {
            // Atomic increment in SQL (row already locked above); triggers bump the wallet revision.
            Wallet::query()->withTrashed()->whereKey($walletId)->update([
                'balance_minor' => DB::raw('balance_minor + '.(int) $delta),
                'updated_at' => now(),
            ]);
        }
    }

    /**
     * Changes the opening balance; the current balance moves by the same difference.
     */
    public function setInitialBalance(Wallet $wallet, int $initialMinor): void
    {
        $this->assertInTransaction();
        $locked = $this->lock([$wallet->id])->get($wallet->id) ?? throw new LogicException('Wallet not found.');
        $delta = $initialMinor - $locked->initial_balance_minor;

        if ($delta === 0) {
            return;
        }

        Wallet::query()->whereKey($wallet->id)->update([
            'initial_balance_minor' => $initialMinor,
            'balance_minor' => DB::raw('balance_minor + '.$delta),
            'updated_at' => now(),
        ]);
    }

    /**
     * Recomputes the balance of a wallet from its transactions (used by reconciliation).
     */
    public function computedBalance(Wallet $wallet): int
    {
        $row = DB::selectOne(<<<'SQL'
            SELECT
              COALESCE(SUM(CASE
                WHEN type = 'income'   AND wallet_id = :w1 THEN amount_minor
                WHEN type = 'expense'  AND wallet_id = :w2 THEN -amount_minor
                WHEN type = 'transfer' AND wallet_id = :w3 THEN -amount_minor
                WHEN type = 'transfer' AND transfer_wallet_id = :w4 THEN COALESCE(transfer_amount_minor, amount_minor)
                ELSE 0 END), 0) AS delta
            FROM transactions
            WHERE deleted_at IS NULL AND (wallet_id = :w5 OR transfer_wallet_id = :w6)
            SQL, ['w1' => $wallet->id, 'w2' => $wallet->id, 'w3' => $wallet->id, 'w4' => $wallet->id, 'w5' => $wallet->id, 'w6' => $wallet->id]);

        return $wallet->initial_balance_minor + (int) $row->delta;
    }

    private function assertInTransaction(): void
    {
        if (DB::transactionLevel() === 0) {
            throw new LogicException('WalletLedger must be used inside a database transaction.');
        }
    }
}
