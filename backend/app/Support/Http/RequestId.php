<?php

declare(strict_types=1);

namespace App\Support\Http;

use Illuminate\Support\Str;

/**
 * Holds the correlation id of the current request (set by AssignRequestId middleware).
 */
final class RequestId
{
    public const HEADER = 'X-Request-Id';

    public const ATTRIBUTE = 'request_id';

    public static function current(): string
    {
        $request = app()->bound('request') ? request() : null;

        $id = $request?->attributes->get(self::ATTRIBUTE);

        if (! is_string($id)) {
            $id = (string) Str::uuid7();
            $request?->attributes->set(self::ATTRIBUTE, $id);
        }

        return $id;
    }
}
