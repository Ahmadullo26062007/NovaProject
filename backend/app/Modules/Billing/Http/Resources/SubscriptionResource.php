<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Resources;

use App\Modules\Billing\Models\Plan;
use App\Modules\Billing\Models\Subscription;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Current plan of a user. Works without a subscription row (falls back to Free).
 *
 * @property array{plan: Plan, subscription: Subscription|null} $resource
 */
final class SubscriptionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $subscription = $this->resource['subscription'];

        return [
            'plan' => (new PlanResource($this->resource['plan']))->resolve($request),
            'status' => $subscription->status ?? 'active',
            'provider' => $subscription->provider ?? 'system',
            'current_period_end' => $subscription?->current_period_end?->toIso8601ZuluString(),
            'cancel_at_period_end' => (bool) ($subscription->cancel_at_period_end ?? false),
        ];
    }
}
