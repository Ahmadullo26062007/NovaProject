<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Jobs;

use App\Modules\Identity\Models\Device;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Notifications\Push\PushMessage;
use App\Modules\Notifications\Push\PushSender;
use App\Modules\Notifications\Push\PushUnavailable;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

/**
 * Delivers one notification to every device of its owner. Tokens the provider reports as
 * gone are removed; temporary failures retry with backoff.
 */
final class SendPushNotification implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    public int $tries = 4;

    /** @var list<int> */
    public array $backoff = [30, 120, 600];

    public function __construct(public readonly string $notificationId) {}

    public function handle(PushSender $sender): void
    {
        $notification = Notification::query()->find($this->notificationId);
        if ($notification === null || $notification->sent_at !== null) {
            return;
        }

        $tokens = Device::query()->where('user_id', $notification->user_id)
            ->whereNotNull('fcm_token')->pluck('fcm_token')->filter()->values()->all();
        if ($tokens === []) {
            return;
        }

        $data = ['notification_id' => $notification->id, 'type' => $notification->type];
        foreach ((array) $notification->data as $key => $value) {
            if (is_scalar($value)) {
                $data[(string) $key] = (string) $value;
            }
        }

        try {
            $report = $sender->send(new PushMessage($notification->title, $notification->body, $data), $tokens);
        } catch (PushUnavailable $e) {
            Log::warning('push.failed', ['driver' => $sender->name(), 'notification' => $notification->id, 'reason' => $e->getMessage()]);
            $this->release($this->backoff[min($this->attempts() - 1, count($this->backoff) - 1)] ?? 60);

            return;
        }

        if ($report->invalidTokens !== []) {
            Device::query()->where('user_id', $notification->user_id)
                ->whereIn('fcm_token', $report->invalidTokens)->update(['fcm_token' => null]);
        }

        if ($report->delivered > 0) {
            $notification->sent_at = now();
            $notification->save();
        }
    }
}
