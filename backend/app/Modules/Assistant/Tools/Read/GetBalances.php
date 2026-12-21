<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Wallet;
use App\Support\Money\Amount;

final class GetBalances implements ReadTool
{
    public function name(): string
    {
        return 'get_balances';
    }

    public function description(): string
    {
        return "List the user's active wallets (id, name, type, currency, current balance) and the total per currency. "
            .'Use it to answer balance questions and to find the wallet_id for a transaction.';
    }

    public function schema(): array
    {
        return ToolFormat::object([]);
    }

    public function rules(): array
    {
        return [];
    }

    public function run(User $user, array $args): array
    {
        $wallets = Wallet::query()->ownedBy($user)->where('is_archived', false)
            ->orderBy('sort_order')->orderBy('name')->limit(50)->get();

        $totals = [];
        foreach ($wallets->where('include_in_total', true)->groupBy('currency') as $currency => $group) {
            $totals[] = ['currency' => $currency, 'total' => Amount::toDecimal((int) $group->sum('balance_minor'), (string) $currency)];
        }

        return [
            'wallets' => $wallets->map(fn (Wallet $w) => [
                'id' => $w->id,
                'name' => $w->name,
                'type' => $w->type,
                'currency' => $w->currency,
                'balance' => Amount::toDecimal($w->balance_minor, $w->currency),
            ])->values()->all(),
            'totals' => $totals,
        ];
    }
}
