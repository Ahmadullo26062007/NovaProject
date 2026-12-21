<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Http\Resources\SessionResource;
use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\PersonalAccessToken;

/**
 * Signed-in devices of the current user.
 */
final class SessionController
{
    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $devices = $user->devices()->whereNotNull('token_id')->orderByDesc('last_seen_at')->get();

        return ApiResponse::success(SessionResource::collection($devices));
    }

    public function destroy(Request $request, string $device, AuditLogger $audit): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        // Scoped lookup: another user's device id is indistinguishable from a missing one (404).
        $model = $user->devices()->whereKey($device)->firstOrFail();

        DB::transaction(function () use ($model, $user, $audit) {
            if ($model->token_id !== null) {
                PersonalAccessToken::query()->whereKey($model->token_id)->delete();
            }
            $model->forceFill(['token_id' => null, 'fcm_token' => null])->save();

            $audit->record('auth.session_revoked', userId: $user->id, subject: $model);
        });

        return ApiResponse::noContent();
    }
}
