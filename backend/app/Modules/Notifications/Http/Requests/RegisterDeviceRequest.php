<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class RegisterDeviceRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'id' => ['required', 'uuid'],
            'platform' => ['required', 'string', 'in:android,ios,web'],
            'fcm_token' => ['present', 'nullable', 'string', 'min:20', 'max:4096'],
            'name' => ['nullable', 'string', 'max:100'],
            'app_version' => ['nullable', 'string', 'max:30'],
            'os_version' => ['nullable', 'string', 'max:30'],
        ];
    }
}
