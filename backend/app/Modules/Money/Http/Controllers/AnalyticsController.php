<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Support\MoneyAnalytics;
use App\Modules\Money\Support\UserPeriod;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class AnalyticsController
{
    public function __construct(private readonly MoneyAnalytics $analytics) {}

    public function summary(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success($this->analytics->summary($user, $this->period($request, $user)));
    }

    public function byCategory(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $type = $request->validate(['type' => ['sometimes', 'in:income,expense']])['type'] ?? 'expense';

        return ApiResponse::success($this->analytics->byCategory($user, $this->period($request, $user), $type));
    }

    public function trend(Request $request, PlanResolver $plans): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $requested = $request->validate(['months' => ['sometimes', 'integer', 'between:1,24']])['months'] ?? null;
        $allowed = $plans->planFor($user)->limit('analytics_months');

        // Without ?months the default (6) is trimmed to what the plan allows instead of failing.
        $months = $requested !== null ? (int) $requested : min(6, $allowed ?? 6);
        if ($allowed !== null && $months > $allowed) {
            throw new ApiException(ErrorCode::UpgradeRequired, details: ['limit' => 'analytics_months', 'allowed' => $allowed]);
        }

        return ApiResponse::success($this->analytics->trend($user, $months));
    }

    private function period(Request $request, User $user): UserPeriod
    {
        $v = $request->validate([
            'from' => ['sometimes', 'date_format:Y-m-d', 'required_with:to'],
            'to' => ['sometimes', 'date_format:Y-m-d', 'required_with:from', 'after_or_equal:from'],
        ]);

        return isset($v['from'], $v['to']) ? UserPeriod::between($user, $v['from'], $v['to']) : UserPeriod::month($user);
    }
}
