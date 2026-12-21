<?php

declare(strict_types=1);

namespace App\Modules\Planner\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Planner\Models\Task;
use App\Support\Dates\RecurrenceCalculator;
use App\Support\Money\Amount;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Carbon;

/**
 * Read models for the planner screens. "A task's day" is scheduled_for, or — for tasks with
 * only a deadline — the deadline's date in the user's time zone. Cancelled tasks are hidden.
 */
final class PlannerViews
{
    /**
     * Tasks whose day falls in [from, to] (inclusive, Y-m-d in user time zone).
     *
     * @return Collection<int, Task>
     */
    public function tasksBetween(User $user, string $from, string $to): Collection
    {
        $start = Carbon::parse($from, $user->timezone)->startOfDay()->utc();
        $end = Carbon::parse($to, $user->timezone)->endOfDay()->utc();

        return Task::query()->ownedBy($user)
            ->where('status', '<>', 'cancelled')
            ->where(fn (Builder $q) => $q->whereBetween('scheduled_for', [$from, $to])
                ->orWhere(fn (Builder $q) => $q->whereNull('scheduled_for')->whereBetween('due_at', [$start, $end])))
            ->orderByRaw("CASE priority WHEN 'urgent' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END")
            ->orderByRaw('due_at ASC NULLS LAST')
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();
    }

    /**
     * Unfinished tasks whose day is before $date.
     *
     * @return Collection<int, Task>
     */
    public function overdue(User $user, string $date): Collection
    {
        $start = Carbon::parse($date, $user->timezone)->startOfDay()->utc();

        return Task::query()->ownedBy($user)
            ->whereIn('status', ['pending', 'in_progress'])
            ->where(fn (Builder $q) => $q->where('scheduled_for', '<', $date)
                ->orWhere(fn (Builder $q) => $q->whereNull('scheduled_for')->where('due_at', '<', $start)))
            ->orderByRaw('COALESCE(scheduled_for, due_at::date)')
            ->limit(50)
            ->get();
    }

    public function dayOf(Task $task, User $user): ?string
    {
        return $task->scheduled_for?->toDateString() ?? $task->due_at?->copy()->setTimezone($user->timezone)->toDateString();
    }

    /**
     * Expected payments (recurring rules + open debts due) per day in [from, to].
     *
     * @return array<string, list<array<string, mixed>>> Y-m-d => items
     */
    public function paymentsBetween(User $user, string $from, string $to): array
    {
        $result = [];
        $fromDate = Carbon::parse($from);
        $toDate = Carbon::parse($to);

        $rules = RecurringTransaction::query()->ownedBy($user)
            ->where('is_active', true)
            ->where('next_run_on', '<=', $to)
            ->where(fn (Builder $q) => $q->whereNull('ends_on')->orWhere('ends_on', '>=', $from))
            ->with('category')
            ->get();

        foreach ($rules as $rule) {
            $date = $rule->next_run_on->copy();
            for ($i = 0; $i < 400 && $date->lte($toDate) && ($rule->ends_on === null || $date->lte($rule->ends_on)); $i++) {
                if ($date->gte($fromDate)) {
                    $result[$date->toDateString()][] = [
                        'kind' => 'recurring',
                        'id' => $rule->id,
                        'type' => $rule->type,
                        'title' => $rule->note ?? $rule->category?->name,
                        'amount' => Amount::toDecimal($rule->amount_minor, $rule->currency),
                        'currency' => $rule->currency,
                    ];
                }
                $date = RecurrenceCalculator::next($rule->frequency, $rule->interval, $date, $rule->day_of_month, $rule->weekdays);
            }
        }

        $debts = Debt::query()->ownedBy($user)->where('status', 'open')->whereBetween('due_date', [$from, $to])->get();
        foreach ($debts as $debt) {
            /** @var Carbon $due */
            $due = $debt->due_date;
            $result[$due->toDateString()][] = [
                'kind' => 'debt',
                'id' => $debt->id,
                'type' => $debt->direction === 'borrowed' ? 'expense' : 'income',
                'title' => $debt->counterparty_name,
                'amount' => Amount::toDecimal($debt->amount_minor - $debt->paid_minor, $debt->currency),
                'currency' => $debt->currency,
            ];
        }

        ksort($result);

        return $result;
    }

    /**
     * First day of the week containing $date, honouring the user's week_starts_on (1 = Monday, 7 = Sunday).
     */
    public function weekStart(User $user, string $date): Carbon
    {
        $startsOn = UserSettings::for($user)->week_starts_on === 7 ? Carbon::SUNDAY : Carbon::MONDAY;

        return Carbon::parse($date)->startOfWeek($startsOn);
    }
}
