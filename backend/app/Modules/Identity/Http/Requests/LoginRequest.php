<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use App\Modules\Identity\Support\DeviceData;

final class LoginRequest extends IdentifierRequest
{
    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->identifierRules() + [
            'password' => ['required', 'string', 'max:255'],
        ] + DeviceData::rules();
    }

    public function device(): DeviceData
    {
        /** @var array{id: string, platform: string} $device */
        $device = $this->validated('device');

        return DeviceData::fromArray($device);
    }
}
