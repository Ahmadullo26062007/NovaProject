<?php

declare(strict_types=1);

namespace App\Modules\Planner\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Task;
use App\Modules\Planner\Support\TaskRecurrence;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Recurring tasks are real rows: the series' own task is the first occurrence and holds the
 * RRULE; later occurrences are created as children up to HORIZON_DAYS ahead (user time zone),
 * so day/week views, reminders and offline sync treat them like any other task.
 * Past days are never back-filled. Idempotent: one live occurrence per series and day.
 */
final class MaterializeRecurringTasks
{
    public const HORIZON_DAYS = 60;

    /**
     * Extends every series (scheduled command).
     */
    public function all(): int
    {
        $created = 0;

        Task::query()->whereNotNull('recurrence_rule')->whereNull('recurrence_parent_id')
            ->with('user')
            ->lazyById(200)
            ->each(function (Task $master) use (&$created) {
                $created += $this->forSeries($master);
            });

        return $created;
    }

    public function forSeries(Task $master): int
    {
        if ($master->recurrence_rule === null || $master->scheduled_for === null || $master->trashed()) {
            return 0;
        }

        /** @var User $user */
        $user = $master->user;
        $today = Carbon::parse(now($user->timezone)->toDateString());
        $horizon = $today->copy()->addDays(self::HORIZON_DAYS);

        $dates = TaskRecurrence::parse($master->recurrence_rule)->occurrences($master->scheduled_for, $horizon);
        array_shift($dates); // the series' own task

        $existing = Task::query()->where('recurrence_parent_id', $master->id)
            ->pluck('scheduled_for')->map(fn (Carbon $d) => $d->toDateString())->flip();

        $created = 0;
        foreach ($dates as $date) {
            if ($date < $today->toDateString() || $existing->has($date)) {
                continue;
            }

            try {
                // Savepoint: a concurrent run creating the same day must not abort the outer transaction.
                DB::transaction(fn () => $this->occurrence($master, $user, $date)->save());
                $created++;
            } catch (UniqueConstraintViolationException) {
                // created meanwhile by another run
            }
        }

        return $created;
    }

    private function occurrence(Task $master, User $user, string $date): Task
    {
        $task = new Task([
            'title' => $master->title,
            'description' => $master->description,
            'priority' => $master->priority,
            'goal_id' => $master->goal_id,
            'all_day' => $master->all_day,
            'sort_order' => $master->sort_order,
        ]);
        $task->user_id = $user->id;
        $task->recurrence_parent_id = $master->id;
        $task->scheduled_for = Carbon::parse($date);
        $task->status = 'pending';
        $task->source = 'recurring';

        if ($master->due_at !== null) {
            // Same local wall-clock time on the occurrence's day (DST-safe).
            $time = $master->due_at->copy()->setTimezone($user->timezone)->format('H:i:s');
            $task->due_at = Carbon::parse("{$date} {$time}", $user->timezone)->utc();
        }

        return $task;
    }
}
