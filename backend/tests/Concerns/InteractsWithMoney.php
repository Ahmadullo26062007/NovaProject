<?php

declare(strict_types=1);

namespace Tests\Concerns;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\WalletLedger;
use Illuminate\Support\Facades\DB;

trait InteractsWithMoney
{
    /** @var array<string, string> */
    private array $tokens = [];

    /**
     * Real bearer token headers (not actingAs), so isolation tests exercise the true auth path.
     *
     * @return array<string, string>
     */
    protected function as(User $user): array
    {
        $this->tokens[$user->id] ??= $user->createToken('test')->plainTextToken;

        return ['Authorization' => 'Bearer '.$this->tokens[$user->id]];
    }

    protected function wallet(User $user, int $balanceMinor = 0, string $currency = 'UZS', array $attributes = []): Wallet
    {
        return Wallet::factory()->for($user)->withBalance($balanceMinor)->create(['currency' => $currency] + $attributes);
    }

    protected function category(User $user, string $type = 'expense', array $attributes = []): Category
    {
        return Category::factory()->for($user)->create(['type' => $type] + $attributes);
    }

    protected function balance(Wallet $wallet): int
    {
        return (int) DB::table('wallets')->where('id', $wallet->id)->value('balance_minor');
    }

    /**
     * The ledger invariant must hold for every wallet after any sequence of operations.
     */
    protected function assertLedgerConsistent(): void
    {
        $ledger = app(WalletLedger::class);

        foreach (Wallet::query()->withTrashed()->get() as $wallet) {
            $this->assertSame($ledger->computedBalance($wallet), $wallet->balance_minor, "Wallet {$wallet->name} drifted.");
        }
    }
}
