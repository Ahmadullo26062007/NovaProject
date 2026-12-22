<?php

declare(strict_types=1);

namespace App\Modules\Notifications;

use App\Modules\Money\Events\TransactionsChanged;
use App\Modules\Notifications\Console\DispatchRemindersCommand;
use App\Modules\Notifications\Console\NotifyUpcomingPaymentsCommand;
use App\Modules\Notifications\Listeners\QueueBudgetCheck;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Notifications\Push\FcmSender;
use App\Modules\Notifications\Push\NullSender;
use App\Modules\Notifications\Push\PushSender;
use App\Support\Http\Routing\OwnedBinding;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Contracts\Cache\Repository as Cache;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Log;
use InvalidArgumentException;

/**
 * Push devices, notification history and the schedulers that feed it (stage 16).
 */
final class NotificationsServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function register(): void
    {
        $this->app->singleton(PushSender::class, function ($app): PushSender {
            if (config('nova.push.driver') !== 'fcm') {
                return new NullSender;
            }

            try {
                return FcmSender::fromConfig((array) config('nova.push.fcm'), $app->make(Cache::class));
            } catch (InvalidArgumentException $e) {
                Log::warning('push.not_configured', ['reason' => $e->getMessage()]);

                return new NullSender;
            }
        });
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'notification' => Notification::class,
        ]);

        OwnedBinding::register('notification', Notification::class);
        Event::listen(TransactionsChanged::class, QueueBudgetCheck::class);

        if ($this->app->runningInConsole()) {
            $this->commands([DispatchRemindersCommand::class, NotifyUpcomingPaymentsCommand::class]);
        }
    }
}
