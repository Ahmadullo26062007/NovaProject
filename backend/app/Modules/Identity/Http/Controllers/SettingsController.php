<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Http\Requests\UpdateSettingsRequest;
use App\Modules\Identity\Http\Resources\SettingsResource;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class SettingsController
{
    public function show(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new SettingsResource(UserSettings::for($user)));
    }

    public function update(UpdateSettingsRequest $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $settings = UserSettings::for($user);
        $data = $request->validated();

        if (isset($data['ai_preferences'])) {
            // Partial update of the preferences object.
            $data['ai_preferences'] = array_merge($settings->ai_preferences ?? [], $data['ai_preferences']);
        }

        $settings->fill($data)->save();

        return ApiResponse::success(new SettingsResource($settings));
    }
}
