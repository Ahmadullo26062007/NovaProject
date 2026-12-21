<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Spending against monthly budgets for the current month (user time zone).
 * Only transactions in the budget's currency count (currency conversion arrives with multi-currency).
 */
final class BudgetCalculator
{
    /**
     * @param  Collection<int, Budget>  $budgets
     * @return array<string, int> budget id => spent minor units
     */
    public function spent(User $user, Collection $budgets): array
    {
        if ($budgets->isEmpty()) {
            return [];
        }

        $period = UserPeriod::month($user);

        $byCategory = DB::table('transactions')
            ->selectRaw('category_id, currency, SUM(amount_minor) AS spent')
            ->where('user_id', $user->id)
            ->where('type', 'expense')
            ->whereNull('deleted_at')
            ->whereBetween('occurred_at', [$period->from, $period->to])
            ->groupBy('category_id', 'currency')
            ->get();

        $result = [];
        foreach ($budgets as $budget) {
            $rows = $byCategory->where('currency', $budget->currency);
            $result[$budget->id] = (int) ($budget->category_id === null
                ? $rows->sum('spent')
                : $rows->where('category_id', $budget->category_id)->sum('spent'));
        }

        return $result;
    }
}
