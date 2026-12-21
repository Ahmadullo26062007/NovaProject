<?php

declare(strict_types=1);

namespace App\Modules\Money\Console;

use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\WalletLedger;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * Checks the ledger invariant (balance = initial + Σ transactions) for every wallet.
 * Reports by default; --fix rewrites drifted balances (each fix is logged and audited).
 */
final class ReconcileWalletsCommand extends Command
{
    protected $signature = 'nova:wallets:reconcile {--fix : Correct drifted balances}';

    protected $description = 'Verify wallet balances against their transactions';

    public function handle(WalletLedger $ledger): int
    {
        $drifted = 0;

        Wallet::query()->withTrashed()->lazyById(500)->each(function (Wallet $wallet) use ($ledger, &$drifted) {
            DB::transaction(function () use ($wallet, $ledger, &$drifted) {
                $locked = $ledger->lock([$wallet->id])->first();
                if ($locked === null) {
                    return;
                }

                $expected = $ledger->computedBalance($locked);
                if ($expected === $locked->balance_minor) {
                    return;
                }

                $drifted++;
                Log::warning('Wallet balance drift', ['wallet' => $locked->id, 'stored' => $locked->balance_minor, 'expected' => $expected]);
                $this->warn("Wallet {$locked->id}: stored {$locked->balance_minor}, expected {$expected}");

                if ($this->option('fix')) {
                    Wallet::query()->withTrashed()->whereKey($locked->id)->update(['balance_minor' => $expected, 'updated_at' => now()]);
                }
            });
        });

        $this->info($drifted === 0 ? 'All wallet balances are consistent.' : "{$drifted} wallet(s) drifted.");

        return $drifted === 0 || $this->option('fix') ? self::SUCCESS : self::FAILURE;
    }
}
