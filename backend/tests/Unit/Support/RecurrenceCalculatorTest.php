<?php

declare(strict_types=1);

namespace Tests\Unit\Support;

use App\Support\Dates\RecurrenceCalculator as R;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class RecurrenceCalculatorTest extends TestCase
{
    /**
     * @return iterable<string, array{string, int, string, ?int, ?list<int>, string}>
     */
    public static function nextCases(): iterable
    {
        yield 'daily' => ['daily', 1, '2026-12-31', null, null, '2027-01-01'];
        yield 'every 3 days' => ['daily', 3, '2026-12-30', null, null, '2027-01-02'];
        yield 'weekly plain' => ['weekly', 2, '2026-12-21', null, null, '2027-01-04'];
        yield 'weekly mon+fri from mon' => ['weekly', 1, '2026-12-21', null, [1, 5], '2026-12-25'];
        yield 'weekly mon+fri from fri' => ['weekly', 1, '2026-12-25', null, [1, 5], '2026-12-28'];
        yield 'every 2 weeks mon+thu, mid-week' => ['weekly', 2, '2026-12-21', null, [1, 4], '2026-12-24'];
        yield 'every 2 weeks mon+thu, wraps two weeks' => ['weekly', 2, '2026-12-24', null, [4, 1], '2027-01-04'];
        yield 'weekly sunday only' => ['weekly', 1, '2026-12-27', null, [7], '2027-01-03'];
        yield 'monthly 31 → feb clamps' => ['monthly', 1, '2027-01-31', 31, null, '2027-02-28'];
        yield 'monthly 31 → back to 31' => ['monthly', 1, '2027-02-28', 31, null, '2027-03-31'];
        yield 'monthly leap year' => ['monthly', 1, '2028-01-31', 31, null, '2028-02-29'];
        yield 'quarterly' => ['monthly', 3, '2026-11-15', 15, null, '2027-02-15'];
        yield 'yearly 29 feb' => ['yearly', 1, '2028-02-29', null, null, '2029-02-28'];
    }

    /**
     * @param  list<int>|null  $weekdays
     */
    #[DataProvider('nextCases')]
    public function test_next(string $frequency, int $interval, string $current, ?int $day, ?array $weekdays, string $expected): void
    {
        $this->assertSame($expected, R::next($frequency, $interval, Carbon::parse($current), $day, $weekdays)->toDateString());
    }

    public function test_first_occurrence(): void
    {
        $this->assertSame('2026-12-25', R::first('monthly', Carbon::parse('2026-12-21'), 25, null)->toDateString());
        $this->assertSame('2027-01-10', R::first('monthly', Carbon::parse('2026-12-21'), 10, null)->toDateString());
        $this->assertSame('2026-12-31', R::first('monthly', Carbon::parse('2026-12-21'), 31, null)->toDateString());
        $this->assertSame('2026-12-23', R::first('weekly', Carbon::parse('2026-12-21'), null, [3])->toDateString());
        $this->assertSame('2026-12-21', R::first('daily', Carbon::parse('2026-12-21'), null, null)->toDateString());
    }
}
