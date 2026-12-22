<?php

declare(strict_types=1);

namespace App\Modules\Sync\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Sync\Actions\ApplyMutations;
use App\Modules\Sync\Actions\BuildChangeFeed;
use App\Modules\Sync\Http\Requests\PushRequest;
use App\Modules\Sync\Support\FeedCursor;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class SyncController
{
    public function changes(Request $request, BuildChangeFeed $feed): JsonResponse
    {
        $validated = $request->validate([
            'since' => ['sometimes', 'nullable', 'string', 'max:41'],
            'limit' => ['sometimes', 'integer', 'between:1,1000'],
        ]);
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success($feed($user, FeedCursor::parse($validated['since'] ?? null), (int) ($validated['limit'] ?? 500), $request));
    }

    public function push(PushRequest $request, ApplyMutations $apply): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(['results' => $apply($user, $request->mutations(), $request)]);
    }
}
