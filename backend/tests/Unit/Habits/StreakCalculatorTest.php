<?php

declare(strict_types=1);

namespace Tests\Unit\Habits;

use App\Modules\Habits\Support\StreakCalculator;
use Carbon\CarbonImmutable;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class StreakCalculatorTest extends TestCase
{
    private const TODAY = '2026-12-23'; // Wednesday

    /**
     * @param  list<string>  $done  days logged with the full target
     * @param  list<int>|null  $weekdays
     */
    private function calc(array $done, ?array $weekdays = null, int $target = 1, string $since = '2026-11-01', array $partial = []): StreakCalculator
    {
        $counts = array_fill_keys($done, $target) + $partial;

        return new StreakCalculator($counts, $target, $weekdays, CarbonImmutable::parse(self::TODAY), CarbonImmutable::parse($since));
    }

    /**
     * @return iterable<string, array{0: list<string>, 1: list<int>|null, 2: int, 3: int}>
     */
    public static function streaks(): iterable
    {
        yield 'nothing logged' => [[], null, 0, 0];
        yield 'today only' => [['2026-12-23'], null, 1, 1];
        yield 'today still open keeps yesterday’s run' => [['2026-12-21', '2026-12-22'], null, 2, 2];
        yield 'a missed day breaks it' => [['2026-12-20', '2026-12-22', '2026-12-23'], null, 2, 2];
        yield 'missed yesterday, today open → 0' => [['2026-12-20', '2026-12-21'], null, 0, 2];
        yield 'longest is kept after a break' => [['2026-12-10', '2026-12-11', '2026-12-12', '2026-12-13', '2026-12-23'], null, 1, 4];
        // Mon/Wed/Fri: 21 (Mon) done, 22 (Tue) not scheduled, 23 (Wed) done.
        yield 'weekly skips unscheduled days' => [['2026-12-18', '2026-12-21', '2026-12-23'], [1, 3, 5], 3, 3];
        yield 'weekly: a missed scheduled day breaks' => [['2026-12-16', '2026-12-21'], [1, 3, 5], 1, 1];
        yield 'extra done day on an unscheduled day counts' => [['2026-12-21', '2026-12-22', '2026-12-23'], [1, 3, 5], 3, 3];
    }

    /**
     * @param  list<string>  $done
     * @param  list<int>|null  $weekdays
     */
    #[DataProvider('streaks')]
    public function test_streaks(array $done, ?array $weekdays, int $current, int $longest): void
    {
        $calc = $this->calc($done, $weekdays);
        $this->assertSame($current, $calc->current(), 'current');
        $this->assertSame($longest, $calc->longest(), 'longest');
        $this->assertGreaterThanOrEqual($calc->current(), $calc->longest());
    }

    public function test_partial_count_below_target_is_not_done(): void
    {
        $calc = $this->calc(['2026-12-22'], target: 3, partial: ['2026-12-23' => 2]);
        $this->assertFalse($calc->done(CarbonImmutable::parse(self::TODAY)));
        $this->assertSame(2, $calc->count(CarbonImmutable::parse(self::TODAY)));
        $this->assertSame(1, $calc->current());
    }

    public function test_days_before_the_start_never_break_a_streak(): void
    {
        $calc = $this->calc(['2026-12-22', '2026-12-23'], since: '2026-12-22');
        $this->assertSame(2, $calc->current());
        $this->assertSame(100, $calc->completionRate());
    }

    public function test_back_filled_logs_move_the_start(): void
    {
        $calc = $this->calc(['2026-12-01', '2026-12-02'], since: '2026-12-20');
        $this->assertSame(2, $calc->longest());
        $this->assertSame(0, $calc->current());
    }

    public function test_completion_rate_uses_integers_and_skips_open_today(): void
    {
        // Since 12-21: 21 done, 22 missed, 23 (today) open → 1 of 2.
        $this->assertSame(50, $this->calc(['2026-12-21'], since: '2026-12-21')->completionRate());
        // Today done counts: 2 of 3 → 66 (floor, never float).
        $this->assertSame(66, $this->calc(['2026-12-21', '2026-12-23'], since: '2026-12-21')->completionRate());
        $this->assertNull($this->calc([], since: '2026-12-23')->completionRate());
    }

    public function test_last_days(): void
    {
        $days = $this->calc(['2026-12-23'], [3])->lastDays(7);
        $this->assertCount(7, $days);
        $this->assertSame('2026-12-17', $days[0]['date']);
        $this->assertSame(['date' => '2026-12-23', 'count' => 1, 'done' => true, 'scheduled' => true], $days[6]);
        $this->assertFalse($days[5]['scheduled']);
    }
}
