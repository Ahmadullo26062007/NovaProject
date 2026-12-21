<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Support\Money\Amount;
use Illuminate\Validation\ValidationException;
use InvalidArgumentException;

/**
 * Turns a validated decimal string into minor units of the right currency,
 * reporting problems as a normal 422 on the given field.
 */
final class MoneyInput
{
    public const RULE = 'regex:/^\d{1,16}(\.\d{1,4})?$/';

    public static function minor(mixed $value, string $currency, string $field, bool $allowZero = false): int
    {
        try {
            $minor = Amount::toMinor((string) $value, $currency);
        } catch (InvalidArgumentException) {
            throw ValidationException::withMessages([$field => __('money.invalid_amount')]);
        }

        if ($minor === 0 && ! $allowZero) {
            throw ValidationException::withMessages([$field => __('validation.gt.numeric', ['attribute' => $field, 'value' => 0])]);
        }

        return $minor;
    }

    public static function nullableMinor(mixed $value, string $currency, string $field, bool $allowZero = false): ?int
    {
        return $value === null || $value === '' ? null : self::minor($value, $currency, $field, $allowZero);
    }
}
