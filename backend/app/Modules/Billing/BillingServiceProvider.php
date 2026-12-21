<?php

declare(strict_types=1);

namespace App\Modules\Billing;

use App\Modules\Billing\Listeners\StartFreeSubscription;
use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Events\UserRegistered;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\Facades\Event;

/**
 * Plans, subscriptions and limits. Payment providers are added when credentials exist.
 */
final class BillingServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'subscription' => Subscription::class,
        ]);
        Event::listen(UserRegistered::class, StartFreeSubscription::class);
    }
}
