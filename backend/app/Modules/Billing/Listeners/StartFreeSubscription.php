<?php

declare(strict_types=1);

namespace App\Modules\Billing\Listeners;

use App\Modules\Billing\Models\Plan;
use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Events\UserRegistered;

final class StartFreeSubscription
{
    public function handle(UserRegistered $event): void
    {
        $alreadyLive = Subscription::query()->ownedBy($event->user)->whereIn('status', Subscription::LIVE_STATUSES)->exists();

        if ($alreadyLive) {
            return;
        }

        $subscription = new Subscription([
            'plan_code' => Plan::FREE,
            'status' => 'active',
            'provider' => 'system',
            'current_period_start' => now(),
        ]);
        $subscription->user_id = $event->user->id;
        $subscription->save();
    }
}
