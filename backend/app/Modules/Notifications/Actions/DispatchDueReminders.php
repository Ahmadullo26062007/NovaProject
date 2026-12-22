<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use Illuminate\Support\Facades\DB;

/**
 * Turns due reminders into notifications (scheduler, every minute). Each reminder is claimed
 * with FOR UPDATE SKIP LOCKED, so parallel workers never send it twice; the dedup key covers
 * a crash between "notified" and "marked sent".
 */
final class DispatchDueReminders
{
    public function __construct(private readonly NotifyUser $notify) {}

    /**
     * @return int reminders processed
     */
    public function __invoke(int $limit = 500): int
    {
        $ids = Reminder::query()
            ->where('status', 'scheduled')
            ->where('remind_at', '<=', now())
            ->orderBy('remind_at')
            ->limit($limit)
            ->pluck('id');

        $done = 0;
        foreach ($ids as $id) {
            $done += DB::transaction(fn () => $this->dispatchOne((string) $id)) ? 1 : 0;
        }

        return $done;
    }

    private function dispatchOne(string $id): bool
    {
        /** @var Reminder|null $reminder */
        $reminder = Reminder::query()->whereKey($id)->where('status', 'scheduled')->lock('FOR UPDATE SKIP LOCKED')->first();
        if ($reminder === null) {
            return false; // taken by another worker, cancelled or deleted meanwhile
        }

        $user = User::query()->find($reminder->user_id);
        if ($user === null || ! $this->stillRelevant($reminder)) {
            $reminder->status = 'cancelled';
            $reminder->save();

            return true;
        }

        $stale = $reminder->remind_at->lt(now()->subMinutes((int) config('nova.notifications.stale_after_minutes', 360)));

        ($this->notify)(
            $user,
            type: 'reminder',
            title: $reminder->title,
            body: $reminder->body,
            data: array_filter([
                'reminder_id' => $reminder->id,
                'remindable_type' => $reminder->remindable_type,
                'remindable_id' => $reminder->remindable_id,
            ]),
            dedupKey: 'reminder:'.$reminder->id.':'.$reminder->remind_at->timestamp,
            push: ! $stale, // a reminder hours late only goes to the history
        );

        $reminder->status = 'sent';
        $reminder->sent_at = now();
        $reminder->save();

        return true;
    }

    /**
     * A reminder for a finished, cancelled or deleted task is pointless.
     */
    private function stillRelevant(Reminder $reminder): bool
    {
        if ($reminder->remindable_type !== 'task' || $reminder->remindable_id === null) {
            return true;
        }

        return Task::query()->whereKey($reminder->remindable_id)
            ->whereIn('status', ['pending', 'in_progress'])->exists();
    }
}
