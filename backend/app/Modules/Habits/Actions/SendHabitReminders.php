<?php

declare(strict_types=1);

namespace App\Modules\Habits\Actions;

use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Support\HabitAccess;
use App\Modules\Habits\Support\HabitStats;
use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Actions\NotifyUser;
use Carbon\CarbonImmutable;

/**
 * Every minute: habits whose reminder time passed within the last 10 minutes (user's local
 * time), scheduled today and not done yet. The dedup key keeps it to one per habit and day,
 * so a late or repeated run never sends twice. Paused while the plan has no habits.
 */
final class SendHabitReminders
{
    public const WINDOW_MINUTES = 10;

    public function __construct(
        private readonly NotifyUser $notify,
        private readonly HabitStats $stats,
        private readonly HabitAccess $access,
    ) {}

    public function __invoke(): int
    {
        $sent = 0;
        Habit::query()
            ->where('is_archived', false)
            ->whereNotNull('reminder_time')
            ->whereHas('user', fn ($q) => $q->where('status', 'active'))
            ->with('user')
            ->chunkById(500, function ($habits) use (&$sent) {
                foreach ($habits as $habit) {
                    /** @var User $user */
                    $user = $habit->user;
                    $now = CarbonImmutable::now($user->timezone);
                    $at = CarbonImmutable::parse($now->toDateString().' '.$habit->reminder_time, $user->timezone);
                    if ($at->gt($now) || $at->lt($now->subMinutes(self::WINDOW_MINUTES))) {
                        continue;
                    }
                    if (! $this->access->allowed($user)) {
                        continue; // downgraded: the habit stays, its reminders pause
                    }
                    $today = $this->stats->for($user, [$habit])[$habit->id]['today'];
                    if (! $today['scheduled'] || $today['done']) {
                        continue;
                    }
                    $locale = $user->locale;
                    $id = ($this->notify)(
                        $user,
                        'habit_reminder',
                        __('notifications.habit_reminder.title', ['name' => $habit->name], $locale),
                        __('notifications.habit_reminder.body', [], $locale),
                        ['habit_id' => $habit->id],
                        "habit:{$habit->id}:{$today['date']}",
                    );
                    $sent += $id !== null ? 1 : 0;
                }
            });

        return $sent;
    }
}
