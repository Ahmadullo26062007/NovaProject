<?php

declare(strict_types=1);

namespace App\Modules\Billing\Support;

use App\Modules\Billing\Models\Plan;
use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Models\User;

/**
 * The plan that currently governs a user's limits. Without a live subscription → Free.
 */
final class PlanResolver
{
    public function subscription(User $user): ?Subscription
    {
        return Subscription::query()
            ->ownedBy($user)
            ->whereIn('status', Subscription::LIVE_STATUSES)
            ->with('plan')
            ->first();
    }

    public function planFor(User $user): Plan
    {
        $subscription = $this->subscription($user);

        return $subscription !== null ? $subscription->plan : Plan::query()->findOrFail(Plan::FREE);
    }
}
