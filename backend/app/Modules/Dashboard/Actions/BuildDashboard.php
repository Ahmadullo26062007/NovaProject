<?php

declare(strict_types=1);

namespace App\Modules\Dashboard\Actions;

use App\Modules\Goals\Http\Resources\GoalResource;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Support\GoalProgress;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Support\HabitAccess;
use App\Modules\Habits\Support\HabitStats;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\BudgetCalculator;
use App\Modules\Money\Support\MoneyAnalytics;
use App\Modules\Money\Support\UserPeriod;
use App\Modules\Planner\Http\Resources\TaskResource;
use App\Modules\Planner\Support\PlannerViews;
use App\Support\Money\Amount;
use Illuminate\Support\Carbon;

/**
 * The home screen in one read: only widgets the user has switched on are computed
 * (hidden ones are `null`). Read-only; shared by the REST controller and, later, the AI.
 *
 * Money is decimal strings; percentages are integers (basis points or whole percent) — no floats.
 */
final class BuildDashboard
{
    public const TODAY_TASKS_LIMIT = 8;

    public const PAYMENTS_DAYS = 7;

    public const PAYMENTS_LIMIT = 6;

    public const GOALS_LIMIT = 3;

    public function __construct(
        private readonly MoneyAnalytics $analytics,
        private readonly PlannerViews $planner,
        private readonly BudgetCalculator $budgets,
        private readonly HabitStats $habitStats,
        private readonly HabitAccess $habitAccess,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function __invoke(User $user): array
    {
        $widgets = UserSettings::for($user)->widgets();
        $on = collect($widgets)->where('visible', true)->pluck('key')->flip();
        $now = now($user->timezone);
        $today = $now->toDateString();

        // Shared by today_tasks and insights.
        $overdue = $on->has('today_tasks') || $on->has('insights') ? $this->planner->overdue($user, $today) : null;

        return [
            'date' => $today,
            'greeting' => ['part_of_day' => $this->partOfDay($now), 'name' => $this->firstName($user)],
            'currency' => $user->base_currency,
            'widgets' => $widgets,
            'balance' => $on->has('balance') ? $this->balance($user) : null,
            'month_summary' => $on->has('month_summary') ? $this->monthSummary($user) : null,
            'today_tasks' => $on->has('today_tasks') ? $this->todayTasks($user, $today, $overdue?->count() ?? 0) : null,
            'upcoming_payments' => $on->has('upcoming_payments') ? $this->upcomingPayments($user, $now) : null,
            'goals' => $on->has('goals') ? $this->goals($user) : null,
            'habits' => $on->has('habits') ? $this->habits($user) : null,
            'insights' => $on->has('insights') ? $this->insights($user, $overdue?->count() ?? 0) : null,
        ];
    }

    private function partOfDay(Carbon $now): string
    {
        return match (true) {
            $now->hour >= 5 && $now->hour < 12 => 'morning',
            $now->hour >= 12 && $now->hour < 18 => 'afternoon',
            default => 'evening',
        };
    }

    private function firstName(User $user): string
    {
        return (string) strtok(trim((string) $user->name), " \t");
    }

    /**
     * @return array<string, mixed>
     */
    private function balance(User $user): array
    {
        $totals = $this->analytics->totals($user);
        $base = $user->base_currency;

        $other = [];
        foreach ($totals as $currency => $minor) {
            if ($currency !== $base) {
                $other[] = ['currency' => $currency, 'total' => Amount::toDecimal($minor, $currency)];
            }
        }

        return [
            'total' => Amount::toDecimal($totals[$base] ?? 0, $base),
            'currency' => $base,
            'other_currencies' => $other,
            'wallets_count' => Wallet::query()->ownedBy($user)->where('is_archived', false)->count(),
        ];
    }

    /**
     * This month so far, and expense change against the same span of last month.
     *
     * @return array<string, mixed>
     */
    private function monthSummary(User $user): array
    {
        $current = $this->analytics->summary($user, UserPeriod::monthToDate($user));
        $previous = $this->analytics->summary($user, UserPeriod::previousMonthToDate($user));

        $currentExpense = Amount::toMinor($current['expense'], $user->base_currency);
        $previousExpense = Amount::toMinor($previous['expense'], $user->base_currency);

        return [
            'from' => $current['from'],
            'to' => $current['to'],
            'currency' => $current['currency'],
            'income' => $current['income'],
            'expense' => $current['expense'],
            'net' => $current['net'],
            'previous_expense' => $previous['expense'],
            // Basis points (−1240 = −12.40 %); null when there is nothing to compare with.
            'expense_change_bp' => $previousExpense > 0 ? intdiv(($currentExpense - $previousExpense) * 10000, $previousExpense) : null,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function todayTasks(User $user, string $today, int $overdueCount): array
    {
        $tasks = $this->planner->tasksBetween($user, $today, $today);
        // Unfinished first, keeping the planner's priority order.
        $ordered = $tasks->sortBy(fn ($t) => $t->status === 'completed' ? 1 : 0, SORT_REGULAR, false)->values();

        return [
            'total' => $tasks->count(),
            'completed' => $tasks->where('status', 'completed')->count(),
            'overdue_count' => $overdueCount,
            'items' => TaskResource::collection($ordered->take(self::TODAY_TASKS_LIMIT))->resolve(),
        ];
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function upcomingPayments(User $user, Carbon $now): array
    {
        $byDay = $this->planner->paymentsBetween(
            $user,
            $now->toDateString(),
            $now->copy()->addDays(self::PAYMENTS_DAYS - 1)->toDateString(),
        );

        $items = [];
        foreach ($byDay as $date => $payments) {
            foreach ($payments as $payment) {
                $items[] = ['date' => $date] + $payment;
            }
        }

        return array_slice($items, 0, self::PAYMENTS_LIMIT);
    }

    /**
     * Active goals, nearest deadline first.
     *
     * @return list<array<string, mixed>>
     */
    private function goals(User $user): array
    {
        $goals = GoalProgress::withCounts(Goal::query()->ownedBy($user)->where('status', 'active'))
            ->orderByRaw('target_date ASC NULLS LAST')->orderBy('id')
            ->limit(self::GOALS_LIMIT)
            ->get();

        return GoalResource::collection($goals)->resolve();
    }

    /**
     * Rule-based hints (the AI adds its own later). Text is localized by Accept-Language.
     *
     * @return list<array<string, mixed>>
     */
    private function insights(User $user, int $overdueCount): array
    {
        $insights = [];
        $today = UserPeriod::today($user);

        $budgets = Budget::query()->ownedBy($user)
            ->where('period', 'monthly')
            ->where('starts_on', '<=', $today)
            ->where(fn ($q) => $q->whereNull('ends_on')->orWhere('ends_on', '>=', $today))
            ->with('category')
            ->get();
        $spent = $this->budgets->spent($user, $budgets);

        foreach ($budgets as $budget) {
            $used = $spent[$budget->id] ?? 0;
            $percent = intdiv($used * 100, max(1, $budget->amount_minor));
            $warnAt = min($budget->alert_thresholds ?: [80]);
            $name = $budget->category->name ?? __('dashboard.insights.all_spending');

            if ($percent >= 100) {
                $type = 'budget_exceeded';
            } elseif ($percent >= $warnAt) {
                $type = 'budget_warning';
            } else {
                continue;
            }

            $insights[] = [
                'type' => $type,
                'severity' => $type === 'budget_exceeded' ? 'critical' : 'warning',
                'text' => __("dashboard.insights.{$type}", ['name' => $name, 'percent' => $percent]),
                'data' => ['budget_id' => $budget->id, 'percent' => $percent],
            ];
        }

        if ($overdueCount > 0) {
            $insights[] = [
                'type' => 'overdue_tasks',
                'severity' => 'warning',
                'text' => trans_choice('dashboard.insights.overdue_tasks', $overdueCount, ['count' => $overdueCount]),
                'data' => ['count' => $overdueCount],
            ];
        }

        // Most severe first.
        usort($insights, static fn (array $a, array $b) => ($a['severity'] === 'critical' ? 0 : 1) <=> ($b['severity'] === 'critical' ? 0 : 1));

        return $insights;
    }

    /**
     * Today's habits (Plus/Pro). Null when the plan has no habits.
     *
     * @return array<string, mixed>|null
     */
    private function habits(User $user): ?array
    {
        if (! $this->habitAccess->allowed($user)) {
            return null;
        }
        $habits = Habit::query()->ownedBy($user)->where('is_archived', false)->orderBy('created_at')->orderBy('id')->limit(50)->get();
        $stats = $this->habitStats->for($user, $habits);
        $scheduled = $habits->filter(fn (Habit $h) => $stats[$h->id]['today']['scheduled'] || $stats[$h->id]['today']['done']);

        return [
            'total' => $habits->count(),
            'scheduled_today' => $scheduled->count(),
            'done_today' => $scheduled->filter(fn (Habit $h) => $stats[$h->id]['today']['done'])->count(),
            'best_streak' => $habits->map(fn (Habit $h) => $stats[$h->id]['current_streak'])->max() ?? 0,
            'items' => $scheduled->take(6)->map(fn (Habit $h) => [
                'id' => $h->id,
                'name' => $h->name,
                'icon' => $h->icon,
                'color' => $h->color,
                'target_per_day' => $h->target_per_day,
                'today' => $stats[$h->id]['today'],
                'current_streak' => $stats[$h->id]['current_streak'],
            ])->values()->all(),
        ];
    }
}
