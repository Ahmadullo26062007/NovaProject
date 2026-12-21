<?php

declare(strict_types=1);

namespace App\Modules\Planner\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use App\Support\Models\ClientId;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

/**
 * Reminders, standalone or attached to one of the user's tasks. Delivery (push) is the
 * Notifications module's job; here they are only scheduled.
 */
final class SaveReminder
{
    /** remindable_type => model; more types join with their modules. */
    private const REMINDABLE = ['task' => Task::class];

    /**
     * @param  array<string, mixed>  $attributes  validated: title, body, remind_at, remindable_type, remindable_id, status
     */
    public function __invoke(User $user, array $attributes, ?Reminder $reminder = null, ?string $id = null): Reminder
    {
        if ($reminder === null && ($existing = ClientId::existing(Reminder::class, $user, $id)) !== null) {
            return $existing;
        }

        $reminder ??= tap(new Reminder, function (Reminder $r) use ($user, $id) {
            $r->user_id = $user->id;
            if ($id !== null) {
                $r->id = $id;
            }
            $r->status = 'scheduled';
        });

        if (array_key_exists('remindable_type', $attributes) || array_key_exists('remindable_id', $attributes)) {
            $type = $attributes['remindable_type'] ?? null;
            $remindableId = $attributes['remindable_id'] ?? null;

            if ($type !== null || $remindableId !== null) {
                $model = self::REMINDABLE[$type] ?? null;
                if ($model === null || $remindableId === null || ! $model::query()->ownedBy($user)->whereKey($remindableId)->exists()) {
                    throw ValidationException::withMessages(['remindable_id' => __('planner.remindable_not_found')]);
                }
            }
        }

        if (isset($attributes['remind_at'])) {
            $attributes['remind_at'] = Carbon::parse((string) $attributes['remind_at'], $user->timezone)->utc();

            if ($attributes['remind_at']->lt(now()->subMinute())) {
                throw ValidationException::withMessages(['remind_at' => __('planner.remind_at_past')]);
            }
        }

        $status = $attributes['status'] ?? null;
        unset($attributes['status']);
        $reminder->fill($attributes);

        if ($status === 'cancelled') {
            $reminder->status = 'cancelled';
        } elseif ($reminder->isDirty('remind_at') || $status === 'scheduled') {
            // A moved (or re-enabled) reminder fires again.
            $reminder->status = 'scheduled';
            $reminder->sent_at = null;
        }

        $reminder->save();

        return $reminder;
    }
}
