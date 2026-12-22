<?php

declare(strict_types=1);

namespace App\Modules\Habits\Actions;

use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Habits\Support\HabitAccess;
use App\Modules\Habits\Support\HabitStats;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use Carbon\CarbonImmutable;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Sets a day's count (absolute, so repeating the same request changes nothing). 0 removes the
 * day. Streak columns are refreshed for quick reads (the API computes them live anyway).
 */
final class LogHabit
{
    public const MAX_DAYS_BACK = 365;

    public function __construct(
        private readonly HabitAccess $access,
        private readonly HabitStats $stats,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(User $user, Habit $habit, string $date, int $count, ?string $note = null, string $actor = AuditLogger::ACTOR_USER): ?HabitLog
    {
        $this->access->assertAllowed($user);

        $today = $this->stats->today($user);
        $day = CarbonImmutable::parse($date, $user->timezone)->startOfDay();
        if ($day->gt($today) || $day->lt($today->subDays(self::MAX_DAYS_BACK))) {
            throw ValidationException::withMessages(['date' => __('validation.between.numeric', ['attribute' => 'date', 'min' => $today->subDays(self::MAX_DAYS_BACK)->toDateString(), 'max' => $today->toDateString()])]);
        }

        return DB::transaction(function () use ($user, $habit, $day, $count, $note, $actor) {
            // One writer per habit: the (habit, day) row is unique.
            Habit::query()->whereKey($habit->id)->lockForUpdate()->first();

            $log = HabitLog::query()->withTrashed()->where('habit_id', $habit->id)->whereDate('logged_on', $day->toDateString())->first();
            if ($count === 0) {
                if ($log !== null && ! $log->trashed()) {
                    $log->delete();
                }
                $log = null;
            } else {
                if ($log === null) {
                    $log = new HabitLog;
                    $log->user_id = $user->id;
                    $log->habit_id = $habit->id;
                    $log->logged_on = Carbon::instance($day);
                } elseif ($log->trashed()) {
                    $log->restore();
                }
                $log->count = $count;
                if ($note !== null) {
                    $log->note = $note === '' ? null : $note;
                }
                $log->save();
            }

            $this->refreshStreaks($user, $habit);
            $this->audit->record('habit.logged', userId: $user->id, subject: $habit, changes: ['new' => ['date' => $day->toDateString(), 'count' => $count]], actor: $actor);

            return $log;
        });
    }

    private function refreshStreaks(User $user, Habit $habit): void
    {
        $stats = $this->stats->for($user, [$habit])[$habit->id];
        $habit->forceFill(['current_streak' => $stats['current_streak'], 'longest_streak' => $stats['longest_streak']])->save();
    }
}
