<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\ChangePassword;
use App\Modules\Identity\Http\Requests\ChangePasswordRequest;
use App\Modules\Identity\Http\Requests\UpdateAvatarRequest;
use App\Modules\Identity\Http\Requests\UpdateProfileRequest;
use App\Modules\Identity\Http\Resources\UserResource;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

final class ProfileController
{
    public function show(Request $request): JsonResponse
    {
        return ApiResponse::success(new UserResource($request->user()));
    }

    public function update(UpdateProfileRequest $request, AuditLogger $audit): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $user->fill($request->validated());
        $changes = $user->getDirty();
        $user->save();

        if ($changes !== []) {
            $audit->record('profile.updated', userId: $user->id, subject: $user, changes: ['fields' => array_keys($changes)]);
        }

        return ApiResponse::success(new UserResource($user));
    }

    public function updateAvatar(UpdateAvatarRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $disk = Storage::disk(config('nova.account.avatar_disk'));

        $file = $request->file('avatar');
        // Random name, extension derived from the detected MIME type (never from the client file name).
        $path = $file->storeAs("avatars/{$user->id}", Str::uuid7().'.'.$file->extension(), ['disk' => config('nova.account.avatar_disk')]);

        if ($user->avatar_path) {
            $disk->delete($user->avatar_path);
        }

        $user->forceFill(['avatar_path' => $path])->save();

        return ApiResponse::success(new UserResource($user));
    }

    public function destroyAvatar(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        if ($user->avatar_path) {
            Storage::disk(config('nova.account.avatar_disk'))->delete($user->avatar_path);
            $user->forceFill(['avatar_path' => null])->save();
        }

        return ApiResponse::success(new UserResource($user));
    }

    public function changePassword(ChangePasswordRequest $request, ChangePassword $change): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $change($user, $request->string('current_password')->value(), $request->string('password')->value(), (int) $user->currentAccessToken()->getKey());

        return ApiResponse::success(['message' => __('identity.password.changed')]);
    }
}
