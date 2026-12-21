<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Support;

use App\Modules\Identity\Models\User;
use Illuminate\Support\Carbon;

/**
 * Small helpers shared by tools: JSON schemas, user-facing amounts and dates.
 */
final class ToolFormat
{
    /**
     * @param  array<string, array<string, mixed>>  $properties
     * @param  list<string>  $required
     * @return array<string, mixed>
     */
    public static function object(array $properties, array $required = []): array
    {
        $schema = ['type' => 'object', 'properties' => $properties === [] ? new \stdClass : $properties];
        if ($required !== []) {
            $schema['required'] = $required;
        }
        $schema['additionalProperties'] = false;

        return $schema;
    }

    /**
     * @return array<string, string>
     */
    public static function string(string $description, ?string $format = null): array
    {
        return array_filter(['type' => 'string', 'description' => $description, 'format' => $format]);
    }

    /**
     * @param  list<string>  $values
     * @return array<string, mixed>
     */
    public static function enum(array $values, string $description): array
    {
        return ['type' => 'string', 'enum' => $values, 'description' => $description];
    }

    /**
     * Decimal string → "150 000 UZS" / "12.50 USD" (no floats; trailing zero cents dropped).
     */
    public static function money(string $decimal, string $currency): string
    {
        $negative = str_starts_with($decimal, '-');
        [$int, $frac] = array_pad(explode('.', ltrim($decimal, '-'), 2), 2, '');
        $grouped = strrev(implode(' ', str_split(strrev($int), 3)));
        $frac = rtrim($frac, '0') === '' ? '' : '.'.str_pad(rtrim($frac, '0'), 2, '0');

        return ($negative ? '-' : '').$grouped.$frac.' '.$currency;
    }

    public static function localDateTime(Carbon $moment, User $user): string
    {
        return $moment->copy()->setTimezone($user->timezone)->format('Y-m-d H:i');
    }

    public static function displayDateTime(Carbon $moment, User $user): string
    {
        return $moment->copy()->setTimezone($user->timezone)->format('d.m.Y H:i');
    }

    public static function displayDate(string $ymd): string
    {
        return Carbon::createFromFormat('Y-m-d', $ymd)?->format('d.m.Y') ?? $ymd;
    }
}
