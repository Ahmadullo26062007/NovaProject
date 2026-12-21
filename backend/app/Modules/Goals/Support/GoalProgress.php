<?php

declare(strict_types=1);

namespace App\Modules\Goals\Support;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Support\Money\Amount;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;

/**
 * Progress of a goal (docs/PRD.md GOL-04), integer arithmetic only:
 *   amount     → current / target
 *   milestones → completed / total
 *   manual     → manual_progress
 * plus the pace towards target_date (required per month, on track or not).
 */
final class GoalProgress
{
    /**
     * Adds the counters progress needs, so lists don't run one query per goal.
     *
     * @param  Builder<Goal>  $query
     * @return Builder<Goal>
     */
    public static function withCounts(Builder $query): Builder
    {
        return $query->withCount([
            'milestones',
            'milestones as milestones_completed_count' => fn (Builder $q) => $q->where('is_completed', true),
            'tasks' => fn (Builder $q) => $q->where('status', '<>', 'cancelled'),
            'tasks as tasks_completed_count' => fn (Builder $q) => $q->where('status', 'completed'),
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function of(Goal $goal, User $user): array
    {
        if (! array_key_exists('milestones_count', $goal->getAttributes())) {
            $goal->loadCount([
                'milestones',
                'milestones as milestones_completed_count' => fn (Builder $q) => $q->where('is_completed', true),
                'tasks' => fn (Builder $q) => $q->where('status', '<>', 'cancelled'),
                'tasks as tasks_completed_count' => fn (Builder $q) => $q->where('status', 'completed'),
            ]);
        }

        $milestones = (int) $goal->milestones_count;
        $milestonesDone = (int) $goal->milestones_completed_count;
        $target = (int) $goal->target_amount_minor;
        $current = max(0, $goal->current_amount_minor);

        $percent = match (true) {
            $goal->status === 'completed' => 100,
            $goal->progress_mode === 'amount' => $target > 0 ? min(100, intdiv($current * 100, $target)) : 0,
            $goal->progress_mode === 'milestones' => $milestones > 0 ? intdiv($milestonesDone * 100, $milestones) : 0,
            default => $goal->manual_progress,
        };

        $amount = $goal->progress_mode === 'amount' && $goal->currency !== null;

        return [
            'percent' => $percent,
            'mode' => $goal->progress_mode,
            'current' => $amount ? Amount::toDecimal($goal->current_amount_minor, (string) $goal->currency) : null,
            'target' => $amount ? Amount::toDecimal($target, (string) $goal->currency) : null,
            'currency' => $amount ? $goal->currency : null,
            'target_reached' => $amount ? $current >= $target : $percent >= 100,
            'milestones' => ['total' => $milestones, 'completed' => $milestonesDone],
            'tasks' => ['total' => (int) $goal->tasks_count, 'completed' => (int) $goal->tasks_completed_count],
            'pace' => $this->pace($goal, $user, $percent, $amount ? $target - $current : null),
        ];
    }

    /**
     * @return array<string, mixed>|null
     */
    private function pace(Goal $goal, User $user, int $percent, ?int $remainingMinor): ?array
    {
        if ($goal->target_date === null || $goal->status !== 'active') {
            return null;
        }

        $today = Carbon::parse(now($user->timezone)->toDateString());
        $daysLeft = (int) $today->diffInDays($goal->target_date, false);
        $totalDays = max(1, (int) $goal->starts_on->diffInDays($goal->target_date));
        $elapsedDays = min($totalDays, max(0, (int) $goal->starts_on->diffInDays($today, false)));

        // On track when progress share ≥ elapsed time share (cross-multiplied, no division).
        $onTrack = $percent * $totalDays >= 100 * $elapsedDays;

        $requiredPerMonth = null;
        if ($remainingMinor !== null && $goal->currency !== null) {
            $monthsLeft = max(1, intdiv(max(0, $daysLeft) + 29, 30));
            $remaining = max(0, $remainingMinor);
            $requiredPerMonth = Amount::toDecimal(intdiv($remaining + $monthsLeft - 1, $monthsLeft), $goal->currency);
        }

        return [
            'days_left' => $daysLeft,
            'overdue' => $daysLeft < 0 && $percent < 100,
            'on_track' => $onTrack,
            'required_per_month' => $requiredPerMonth,
        ];
    }
}
