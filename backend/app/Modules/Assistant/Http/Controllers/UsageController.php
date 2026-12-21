<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Http\Controllers;

use App\Modules\Assistant\Support\AiUsage;
use App\Modules\Identity\Models\User;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class UsageController
{
    public function __invoke(Request $request, AiUsage $usage): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $current = $usage->current($user);

        return ApiResponse::success([
            'date' => $current['date'],
            'used' => $current['used'],
            'limit' => $current['limit'],
            'remaining' => $current['limit'] === null ? null : max(0, $current['limit'] - $current['used']),
        ]);
    }
}
