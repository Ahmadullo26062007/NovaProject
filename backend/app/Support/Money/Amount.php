<?php

declare(strict_types=1);

namespace App\Support\Money;

use Brick\Math\BigDecimal;
use Brick\Math\Exception\MathException;
use Brick\Math\RoundingMode;
use Brick\Money\Currency;
use Brick\Money\Exception\UnknownCurrencyException;
use InvalidArgumentException;

/**
 * Conversion between API decimal strings and stored minor units (ADR-002).
 * Never uses float: "150000.5" UZS → 15000050, and back to "150000.50".
 */
final class Amount
{
    /**
     * Largest accepted amount in minor units (well below BIGINT, leaves room for sums).
     */
    public const MAX_MINOR = 1_000_000_000_000_000; // 10^15 minor = 10 trillion UZS

    /**
     * @throws InvalidArgumentException when the string is not a plain positive/zero decimal,
     *                                  has more fraction digits than the currency allows, or is too large.
     */
    public static function toMinor(string $amount, string $currency): int
    {
        $amount = trim($amount);

        if (preg_match('/^\d{1,16}(\.\d{1,4})?$/', $amount) !== 1) {
            throw new InvalidArgumentException('Amount must be a decimal string like "150000" or "150000.50".');
        }

        $scale = self::scale($currency);

        try {
            $minor = BigDecimal::of($amount)->withPointMovedRight($scale)->toScale(0, RoundingMode::Unnecessary);
        } catch (MathException) {
            throw new InvalidArgumentException("Too many decimal places for {$currency}.");
        }

        if ($minor->isGreaterThan(self::MAX_MINOR)) {
            throw new InvalidArgumentException('Amount is too large.');
        }

        return $minor->toInt();
    }

    public static function toDecimal(int $minor, string $currency): string
    {
        return (string) BigDecimal::ofUnscaledValue($minor, self::scale($currency));
    }

    /**
     * Human-readable amount for notification texts: "150 000 UZS", "12.50 USD".
     */
    public static function format(int $minor, string $currency): string
    {
        $decimal = self::toDecimal(abs($minor), $currency);
        [$int, $frac] = array_pad(explode('.', $decimal, 2), 2, '');
        $grouped = strrev(implode(' ', str_split(strrev($int), 3)));
        $frac = rtrim($frac, '0') === '' ? '' : '.'.$frac;

        return ($minor < 0 ? '-' : '').$grouped.$frac.' '.strtoupper($currency);
    }

    public static function isValid(string $amount, string $currency): bool
    {
        try {
            self::toMinor($amount, $currency);

            return true;
        } catch (InvalidArgumentException) {
            return false;
        }
    }

    public static function scale(string $currency): int
    {
        try {
            return Currency::of(strtoupper($currency))->getDefaultFractionDigits();
        } catch (UnknownCurrencyException) {
            throw new InvalidArgumentException("Unknown currency {$currency}.");
        }
    }
}
