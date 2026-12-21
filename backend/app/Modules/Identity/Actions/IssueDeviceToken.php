<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\DeviceData;
use App\Modules\Identity\Support\IssuedToken;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\PersonalAccessToken;

/**
 * Issues an API token bound to one device. Signing in again on the same device
 * revokes the device's previous token; a device that switches accounts is moved
 * to the new user (its push token follows the person now holding the phone).
 */
final class IssueDeviceToken
{
    public function __invoke(User $user, DeviceData $data): IssuedToken
    {
        return DB::transaction(function () use ($user, $data) {
            $device = Device::query()->lockForUpdate()->find($data->id) ?? new Device(['id' => $data->id]);

            if ($device->exists && $device->token_id !== null) {
                PersonalAccessToken::query()->whereKey($device->token_id)->delete();
            }

            if ($device->exists && $device->user_id !== $user->id) {
                $device->fcm_token = null; // never deliver the previous owner's notifications
            }

            $minutes = config('sanctum.expiration');
            $expiresAt = $minutes ? now()->addMinutes((int) $minutes) : null;

            $token = $user->createToken($data->name ?? $data->platform->value, ['*'], $expiresAt);

            $device->fill([
                'platform' => $data->platform,
                'name' => $data->name,
                'app_version' => $data->appVersion,
                'os_version' => $data->osVersion,
                'locale' => $user->locale,
            ]);
            $device->user_id = $user->id;
            $device->token_id = $token->accessToken->getKey();
            $device->last_seen_at = now();
            $device->save();

            return new IssuedToken($user, $token->plainTextToken, $expiresAt);
        });
    }
}
