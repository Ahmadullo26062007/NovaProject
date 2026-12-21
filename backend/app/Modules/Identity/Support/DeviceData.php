<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Enums\DevicePlatform;

final readonly class DeviceData
{
    public function __construct(
        public string $id,
        public DevicePlatform $platform,
        public ?string $name = null,
        public ?string $appVersion = null,
        public ?string $osVersion = null,
    ) {}

    /**
     * @param  array{id: string, platform: string, name?: string|null, app_version?: string|null, os_version?: string|null}  $data
     */
    public static function fromArray(array $data): self
    {
        return new self(
            id: strtolower($data['id']),
            platform: DevicePlatform::from($data['platform']),
            name: $data['name'] ?? null,
            appVersion: $data['app_version'] ?? null,
            osVersion: $data['os_version'] ?? null,
        );
    }

    /**
     * Validation rules for a nested "device" object.
     *
     * @return array<string, list<mixed>>
     */
    public static function rules(string $prefix = 'device'): array
    {
        return [
            $prefix => ['required', 'array'],
            "{$prefix}.id" => ['required', 'uuid'],
            "{$prefix}.platform" => ['required', 'string', 'in:android,ios,web'],
            "{$prefix}.name" => ['nullable', 'string', 'max:100'],
            "{$prefix}.app_version" => ['nullable', 'string', 'max:30'],
            "{$prefix}.os_version" => ['nullable', 'string', 'max:30'],
        ];
    }
}
