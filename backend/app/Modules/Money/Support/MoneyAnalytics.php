<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Modules\Identity\Models\User;
use App\Support\Money\Amount;
use Illuminate\Support\Facades\DB;

/**
 * Read-only aggregates for charts and the AI assistant. Figures are in the user's base
 * currency (other currencies are listed separately until conversion rates exist).
 */
final class MoneyAnalytics
{
    /**
     * @return array<string, mixed>
     */
    public function summary(User $user, UserPeriod $period): array
    {
        $row = DB::table('transactions')
            ->selectRaw("COALESCE(SUM(amount_minor) FILTER (WHERE type = 'income'), 0) AS income")
            ->selectRaw("COALESCE(SUM(amount_minor) FILTER (WHERE type = 'expense'), 0) AS expense")
            ->selectRaw("COUNT(*) FILTER (WHERE type <> 'transfer') AS count")
            ->where('user_id', $user->id)
            ->where('currency', $user->base_currency)
            ->whereNull('deleted_at')
            ->whereBetween('occurred_at', [$period->from, $period->to])
            ->first();

        $income = (int) $row->income;
        $expense = (int) $row->expense;
        $c = $user->base_currency;

        return [
            'currency' => $c,
            'from' => $period->from->copy()->setTimezone($user->timezone)->toDateString(),
            'to' => $period->to->copy()->setTimezone($user->timezone)->toDateString(),
            'income' => Amount::toDecimal($income, $c),
            'expense' => Amount::toDecimal($expense, $c),
            'net' => Amount::toDecimal($income - $expense, $c),
            'average_daily_expense' => Amount::toDecimal(intdiv($expense, max(1, $period->days())), $c),
            'transactions_count' => (int) $row->count,
        ];
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function byCategory(User $user, UserPeriod $period, string $type): array
    {
        $rows = DB::table('transactions as t')
            ->leftJoin('categories as c', 'c.id', '=', 't.category_id')
            ->selectRaw('t.category_id, c.name, c.icon, c.color, SUM(t.amount_minor) AS total, COUNT(*) AS count')
            ->where('t.user_id', $user->id)
            ->where('t.type', $type)
            ->where('t.currency', $user->base_currency)
            ->whereNull('t.deleted_at')
            ->whereBetween('t.occurred_at', [$period->from, $period->to])
            ->groupBy('t.category_id', 'c.name', 'c.icon', 'c.color')
            ->orderByDesc('total')
            ->get();

        $sum = max(1, (int) $rows->sum('total'));

        return $rows->map(fn ($r) => [
            'category_id' => $r->category_id,
            'name' => $r->name,
            'icon' => $r->icon,
            'color' => $r->color,
            'total' => Amount::toDecimal((int) $r->total, $user->base_currency),
            'count' => (int) $r->count,
            // Basis points avoid floats: 2534 = 25.34 %.
            'share_bp' => intdiv((int) $r->total * 10000, $sum),
        ])->values()->all();
    }

    /**
     * Monthly income/expense for the last $months months (current month included).
     *
     * @return list<array{month: string, income: string, expense: string}>
     */
    public function trend(User $user, int $months): array
    {
        $start = now($user->timezone)->startOfMonth()->subMonths($months - 1);

        $rows = DB::table('transactions')
            ->selectRaw("to_char(date_trunc('month', occurred_at AT TIME ZONE ?), 'YYYY-MM') AS month", [$user->timezone])
            ->selectRaw("COALESCE(SUM(amount_minor) FILTER (WHERE type = 'income'), 0) AS income")
            ->selectRaw("COALESCE(SUM(amount_minor) FILTER (WHERE type = 'expense'), 0) AS expense")
            ->where('user_id', $user->id)
            ->where('currency', $user->base_currency)
            ->whereNull('deleted_at')
            ->where('occurred_at', '>=', $start->copy()->utc())
            ->groupBy('month')
            ->get()
            ->keyBy('month');

        $result = [];
        for ($i = 0; $i < $months; $i++) {
            $key = $start->copy()->addMonths($i)->format('Y-m');
            $row = $rows->get($key);
            $result[] = [
                'month' => $key,
                'income' => Amount::toDecimal((int) ($row->income ?? 0), $user->base_currency),
                'expense' => Amount::toDecimal((int) ($row->expense ?? 0), $user->base_currency),
            ];
        }

        return $result;
    }

    /**
     * Total balance of active wallets included in totals, per currency.
     *
     * @return array<string, int> currency => minor units
     */
    public function totals(User $user): array
    {
        return DB::table('wallets')
            ->selectRaw('currency, SUM(balance_minor) AS total')
            ->where('user_id', $user->id)
            ->where('include_in_total', true)
            ->where('is_archived', false)
            ->whereNull('deleted_at')
            ->groupBy('currency')
            ->pluck('total', 'currency')
            ->map(fn ($v) => (int) $v)
            ->all();
    }
}
