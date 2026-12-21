<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Controllers;

use App\Modules\Billing\Http\Resources\PlanResource;
use App\Modules\Billing\Http\Resources\SubscriptionResource;
use App\Modules\Billing\Models\Plan;
use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class BillingController
{
    public function plans(): JsonResponse
    {
        return ApiResponse::success(PlanResource::collection(
            Plan::query()->where('is_active', true)->orderBy('sort_order')->get(),
        ));
    }

    public function subscription(Request $request, PlanResolver $resolver): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $subscription = $resolver->subscription($user);

        return ApiResponse::success(new SubscriptionResource([
            'plan' => $subscription->plan ?? $resolver->planFor($user),
            'subscription' => $subscription,
        ]));
    }

    /**
     * Payment providers (Click, Payme) are integrated when real credentials exist.
     * Until then upgrading is explicitly unavailable — no simulated payments.
     */
    public function checkout(): JsonResponse
    {
        throw new ApiException(ErrorCode::NotImplemented, __('billing.checkout_unavailable'));
    }
}
