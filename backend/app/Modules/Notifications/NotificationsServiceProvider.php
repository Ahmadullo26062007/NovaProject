<?php

declare(strict_types=1);

namespace App\Modules\Notifications;

use App\Modules\Notifications\Models\Notification;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;

/**
 * Push devices and notification history (stage 16).
 */
final class NotificationsServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'notification' => Notification::class,
        ]);
    }
}
