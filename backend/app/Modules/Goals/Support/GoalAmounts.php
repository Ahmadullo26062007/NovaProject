<?php

declare(strict_types=1);

namespace App\Modules\Goals\Support;

use App\Modules\Goals\Models\Goal;
use Illuminate\Support\Facades\DB;

/**
 * current_amount_minor of amount-based goals = income/transfers linked to the goal minus
 * expenses linked to it, in the goal's currency. Recomputed from scratch (never drifts).
 */
final class GoalAmounts
{
    /**
     * @param  list<string>  $goalIds
     */
    public function recalculate(array $goalIds): void
    {
        foreach (Goal::query()->whereKey($goalIds)->lockForUpdate()->get() as $goal) {
            $sum = (int) DB::table('transactions')
                ->where('goal_id', $goal->id)
                ->whereNull('deleted_at')
                ->when($goal->currency !== null, fn ($q) => $q->where('currency', $goal->currency))
                ->selectRaw("COALESCE(SUM(CASE WHEN type = 'expense' THEN -amount_minor ELSE amount_minor END), 0) AS total")
                ->value('total');

            if ($goal->current_amount_minor !== $sum) {
                $goal->current_amount_minor = $sum;
                $goal->save();
            }
        }
    }
}
