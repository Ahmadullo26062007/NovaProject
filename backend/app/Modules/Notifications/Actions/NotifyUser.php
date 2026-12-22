<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Notifications\Jobs\SendPushNotification;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Notifications\Support\QuietHours;
use Illuminate\Support\Str;

/**
 * The single way the system tells a person something: a history row always, a push only
 * when the person allows it (notifications on, outside quiet hours). A dedup key makes
 * repeated scheduler runs harmless — the same event never notifies twice.
 */
final class NotifyUser
{
    /**
     * @param  array<string, scalar|null>  $data  navigation hints for the app (ids, type); never secrets
     */
    public function __invoke(
        User $user,
        string $type,
        string $title,
        ?string $body = null,
        array $data = [],
        ?string $dedupKey = null,
        bool $push = true,
    ): ?Notification {
        $settings = UserSettings::for($user);
        $push = $push
            && $settings->notifications_enabled
            && ! QuietHours::contains($settings->quiet_hours_start, $settings->quiet_hours_end, now($user->timezone));

        $id = (string) Str::uuid7();
        $inserted = Notification::query()->insertOrIgnore([
            'id' => $id,
            'user_id' => $user->id,
            'type' => $type,
            'title' => Str::limit($title, 197),
            'body' => $body === null ? null : Str::limit($body, 997),
            'data' => json_encode((object) $data, JSON_THROW_ON_ERROR),
            'channel' => $push ? 'push' : 'in_app',
            'dedup_key' => $dedupKey,
            'created_at' => now(),
        ]);

        if ($inserted === 0) {
            return null; // already notified about this event
        }

        if ($push) {
            SendPushNotification::dispatch($id)->afterCommit();
        }

        return Notification::query()->find($id);
    }
}
