<?php

declare(strict_types=1);

namespace Tests\Unit\Planner;

use App\Modules\Planner\Support\TaskRecurrence;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class TaskRecurrenceTest extends TestCase
{
    /**
     * @return iterable<string, array{string, string}>
     */
    public static function canonical(): iterable
    {
        yield 'daily' => ['FREQ=DAILY', 'FREQ=DAILY'];
        yield 'prefix + lowercase + order' => ['rrule:byday=fr,mo;freq=weekly', 'FREQ=WEEKLY;BYDAY=MO,FR'];
        yield 'interval 1 dropped' => ['FREQ=DAILY;INTERVAL=1', 'FREQ=DAILY'];
        yield 'monthly' => ['FREQ=MONTHLY;BYMONTHDAY=31;COUNT=3', 'FREQ=MONTHLY;BYMONTHDAY=31;COUNT=3'];
        yield 'until' => ['FREQ=WEEKLY;INTERVAL=2;UNTIL=20270131', 'FREQ=WEEKLY;INTERVAL=2;UNTIL=20270131'];
    }

    #[DataProvider('canonical')]
    public function test_parse_and_canonical_form(string $rule, string $expected): void
    {
        $this->assertSame($expected, TaskRecurrence::parse($rule)->toString());
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function invalid(): iterable
    {
        foreach (['', 'FREQ=YEARLY', 'FREQ=HOURLY', 'FREQ=DAILY;BYDAY=MO', 'FREQ=WEEKLY;BYDAY=XX', 'FREQ=WEEKLY;BYMONTHDAY=3',
            'FREQ=MONTHLY;BYMONTHDAY=32', 'FREQ=DAILY;INTERVAL=0', 'FREQ=DAILY;COUNT=2;UNTIL=20270101', 'FREQ=DAILY;UNTIL=20270231',
            'FREQ=DAILY;BYHOUR=9', 'FREQ=DAILY;FREQ=WEEKLY', 'FREQ=DAILY;COUNT=-1', 'FREQ'] as $rule) {
            yield $rule === '' ? 'empty' : $rule => [$rule];
        }
    }

    #[DataProvider('invalid')]
    public function test_rejects_rules_outside_the_subset(string $rule): void
    {
        $this->assertFalse(TaskRecurrence::isValid($rule));
    }

    public function test_occurrences(): void
    {
        $start = Carbon::parse('2026-12-21'); // Monday
        $to = Carbon::parse('2027-01-10');

        $this->assertSame(['2026-12-21', '2026-12-24', '2026-12-28', '2026-12-31', '2027-01-04', '2027-01-07'],
            TaskRecurrence::parse('FREQ=WEEKLY;BYDAY=MO,TH')->occurrences($start, $to));
        $this->assertSame(['2026-12-21', '2026-12-23', '2026-12-25'],
            TaskRecurrence::parse('FREQ=DAILY;INTERVAL=2;COUNT=3')->occurrences($start, $to));
        $this->assertSame(['2026-12-21', '2026-12-22'],
            TaskRecurrence::parse('FREQ=DAILY;UNTIL=20261222')->occurrences($start, $to));
        $this->assertSame(['2026-12-21', '2027-01-21', '2027-02-21'],
            TaskRecurrence::parse('FREQ=MONTHLY')->occurrences($start, Carbon::parse('2027-03-01')));
        $this->assertSame(['2027-01-31', '2027-02-28', '2027-03-31'],
            TaskRecurrence::parse('FREQ=MONTHLY;BYMONTHDAY=31')->occurrences(Carbon::parse('2027-01-31'), Carbon::parse('2027-04-01')));
    }
}
