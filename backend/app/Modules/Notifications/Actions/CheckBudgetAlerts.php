<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Support\BudgetCalculator;
use App\Support\Money\Amount;
use Brick\Math\BigInteger;

/**
 * After spending changes: for each budget, the highest alert threshold reached this month
 * (e.g. 80 % or 100 %) is announced once per budget, month and threshold.
 */
final class CheckBudgetAlerts
{
    public function __construct(
        private readonly BudgetCalculator $calculator,
        private readonly NotifyUser $notify,
    ) {}

    /**
     * @return int notifications created
     */
    public function __invoke(User $user): int
    {
        $today = now($user->timezone)->startOfDay();
        $budgets = Budget::query()->ownedBy($user)
            ->where('starts_on', '<=', $today->toDateString())
            ->where(fn ($q) => $q->whereNull('ends_on')->orWhere('ends_on', '>=', $today->toDateString()))
            ->with('category')
            ->get();

        $spent = $this->calculator->spent($user, $budgets);
        $month = $today->format('Y-m');
        $created = 0;

        foreach ($budgets as $budget) {
            $used = $spent[$budget->id] ?? 0;
            // Integer percent (floor), arbitrary precision: no floats and no overflow in money maths.
            $percent = BigInteger::of($used)->multipliedBy(100)->quotient(max(1, $budget->amount_minor))->toInt();
            $thresholds = array_values(array_filter(
                array_map('intval', (array) $budget->alert_thresholds),
                fn (int $t) => $t > 0 && $t <= $percent,
            ));
            if ($thresholds === []) {
                continue;
            }
            $threshold = max($thresholds);

            $name = $budget->category->name ?? __('notifications.budget_total', [], $user->locale);
            $key = $threshold >= 100 ? 'budget_exceeded' : 'budget_warning';
            $notification = ($this->notify)(
                $user,
                type: 'budget_threshold',
                title: __("notifications.{$key}.title", ['name' => $name, 'percent' => $threshold], $user->locale),
                body: __("notifications.{$key}.body", [
                    'spent' => Amount::format($used, $budget->currency),
                    'limit' => Amount::format($budget->amount_minor, $budget->currency),
                ], $user->locale),
                data: ['budget_id' => $budget->id, 'threshold' => $threshold],
                dedupKey: "budget:{$budget->id}:{$month}:{$threshold}",
            );
            $created += $notification !== null ? 1 : 0;
        }

        return $created;
    }
}
