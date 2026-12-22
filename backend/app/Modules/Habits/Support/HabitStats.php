<?php

declare(strict_types=1);

namespace App\Modules\Habits\Support;

use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Identity\Models\User;
use Carbon\CarbonImmutable;

/**
 * Live statistics of habits "as of today" in the user's timezone (streaks decay on their own
 * when a scheduled day passes, so they are computed on read, from one query for all habits).
 */
final class HabitStats
{
    /**
     * @param  iterable<Habit>  $habits
     * @return array<string, array<string, mixed>> habit id => stats
     */
    public function for(User $user, iterable $habits, int $historyDays = 7): array
    {
        $list = [];
        foreach ($habits as $habit) {
            $list[$habit->id] = $habit;
        }
        if ($list === []) {
            return [];
        }

        $counts = [];
        HabitLog::query()->whereIn('habit_id', array_keys($list))
            ->get(['habit_id', 'logged_on', 'count'])
            ->each(function (HabitLog $log) use (&$counts) {
                $counts[$log->habit_id][$log->logged_on->toDateString()] = $log->count;
            });

        $today = $this->today($user);
        $out = [];
        foreach ($list as $id => $habit) {
            $calc = $this->calculator($habit, $counts[$id] ?? [], $today);
            $out[$id] = [
                'today' => ['date' => $today->toDateString(), 'count' => $calc->count($today), 'done' => $calc->done($today), 'scheduled' => $calc->scheduled($today)],
                'current_streak' => $calc->current(),
                'longest_streak' => $calc->longest(),
                'completion_rate_30d' => $calc->completionRate(30),
                'days' => $calc->lastDays($historyDays),
            ];
        }

        return $out;
    }

    /**
     * @param  array<string, int>  $counts
     */
    public function calculator(Habit $habit, array $counts, CarbonImmutable $today): StreakCalculator
    {
        $since = CarbonImmutable::parse(($habit->created_at ?? now())->setTimezone($today->getTimezone())->toDateString(), $today->getTimezone());

        return new StreakCalculator($counts, $habit->target_per_day, $habit->frequency === 'weekly' ? $habit->weekdays : null, $today, $since);
    }

    public function today(User $user): CarbonImmutable
    {
        return CarbonImmutable::now($user->timezone)->startOfDay();
    }
}
