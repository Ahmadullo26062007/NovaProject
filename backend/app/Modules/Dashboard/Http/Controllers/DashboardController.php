<?php

declare(strict_types=1);

namespace App\Modules\Dashboard\Http\Controllers;

use App\Modules\Dashboard\Actions\BuildDashboard;
use App\Modules\Identity\Models\User;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class DashboardController
{
    public function __invoke(Request $request, BuildDashboard $build): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success($build($user));
    }
}
