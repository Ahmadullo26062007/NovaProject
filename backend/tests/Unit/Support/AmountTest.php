<?php

declare(strict_types=1);

namespace Tests\Unit\Support;

use App\Support\Money\Amount;
use InvalidArgumentException;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class AmountTest extends TestCase
{
    /**
     * @return array<string, array{string, string, int, string}>
     */
    public static function conversions(): array
    {
        return [
            'uzs integer' => ['150000', 'UZS', 15_000_000, '150000.00'],
            'uzs fraction' => ['150000.5', 'UZS', 15_000_050, '150000.50'],
            'usd cents' => ['19.99', 'USD', 1999, '19.99'],
            'zero' => ['0', 'UZS', 0, '0.00'],
            'jpy no fraction' => ['500', 'JPY', 500, '500'],
            'kwd three decimals' => ['1.234', 'KWD', 1234, '1.234'],
            'float trap' => ['0.3', 'USD', 30, '0.30'],
        ];
    }

    #[DataProvider('conversions')]
    public function test_round_trip(string $input, string $currency, int $minor, string $output): void
    {
        $this->assertSame($minor, Amount::toMinor($input, $currency));
        $this->assertSame($output, Amount::toDecimal($minor, $currency));
    }

    /**
     * @return array<string, array{string, string}>
     */
    public static function invalid(): array
    {
        return [
            'negative' => ['-5', 'UZS'],
            'too precise' => ['1.005', 'UZS'],
            'jpy fraction' => ['1.5', 'JPY'],
            'exponent' => ['1e5', 'UZS'],
            'comma' => ['1,5', 'UZS'],
            'spaces inside' => ['150 000', 'UZS'],
            'empty' => ['', 'UZS'],
            'too large' => ['99999999999999999', 'UZS'],
            'unknown currency' => ['1', 'XYZ'],
        ];
    }

    #[DataProvider('invalid')]
    public function test_rejects_invalid_input(string $input, string $currency): void
    {
        $this->expectException(InvalidArgumentException::class);
        Amount::toMinor($input, $currency);
    }
}
