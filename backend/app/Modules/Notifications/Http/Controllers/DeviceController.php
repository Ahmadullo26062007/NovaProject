<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Http\Controllers;

use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Http\Requests\RegisterDeviceRequest;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Push registration. The device row itself is created at sign-in (one token per device);
 * here the app attaches or refreshes its FCM token. Sessions are managed under /sessions.
 */
final class DeviceController
{
    public function store(RegisterDeviceRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $id = strtolower((string) $request->validated('id'));
        $token = $request->validated('fcm_token');

        $device = DB::transaction(function () use ($user, $id, $token, $request) {
            $device = Device::query()->lockForUpdate()->find($id);
            if ($device !== null && $device->user_id !== $user->id) {
                throw new ApiException(ErrorCode::NotFound); // never touch someone else's device
            }

            if ($token !== null) {
                // A token belongs to one installation: whoever registered it before loses it.
                Device::query()->where('fcm_token', $token)->where('id', '!=', $id)->update(['fcm_token' => null]);
            }

            $device ??= new Device(['id' => $id]);
            $device->fill([
                'platform' => $request->validated('platform'),
                'name' => $request->validated('name') ?? $device->name,
                'app_version' => $request->validated('app_version') ?? $device->getAttribute('app_version'),
                'os_version' => $request->validated('os_version') ?? $device->getAttribute('os_version'),
                'locale' => $user->locale,
                'fcm_token' => $token,
            ]);
            $device->user_id = $user->id;
            $device->last_seen_at = now();
            $device->save();

            return $device;
        });

        return ApiResponse::success([
            'id' => $device->id,
            'platform' => $device->platform->value,
            'push_enabled' => $device->fcm_token !== null,
        ]);
    }

    /**
     * Stops push to this device (the session stays; sign out via DELETE /sessions/{id}).
     */
    public function destroy(Request $request, string $device): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $updated = Str::isUuid($device)
            ? Device::query()->whereKey(strtolower($device))->where('user_id', $user->id)->update(['fcm_token' => null])
            : 0;
        if ($updated === 0) {
            throw new ApiException(ErrorCode::NotFound);
        }

        return ApiResponse::success(null);
    }
}
