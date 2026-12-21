<?php

declare(strict_types=1);

namespace Tests\Unit\Money;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Support\UserPeriod;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class UserPeriodTest extends TestCase
{
    /**
     * @return iterable<string, array{string, string, string, string, string}>
     */
    public static function cases(): iterable
    {
        // now (Tashkent) → [MTD from, MTD to, previous from, previous to] in Tashkent time
        yield 'mid month' => ['2026-12-21 15:00:00', '2026-12-01 00:00:00', '2026-12-21 15:00:00', '2026-11-01 00:00:00', '2026-11-21 15:00:00'];
        yield 'clamped to short month' => ['2027-03-31 20:00:00', '2027-03-01 00:00:00', '2027-03-31 20:00:00', '2027-02-01 00:00:00', '2027-02-28 23:59:59'];
        yield 'leap year' => ['2028-03-30 08:00:00', '2028-03-01 00:00:00', '2028-03-30 08:00:00', '2028-02-01 00:00:00', '2028-02-29 23:59:59'];
        yield 'january → december' => ['2027-01-10 09:30:00', '2027-01-01 00:00:00', '2027-01-10 09:30:00', '2026-12-01 00:00:00', '2026-12-10 09:30:00'];
    }

    #[DataProvider('cases')]
    public function test_month_to_date_and_previous_span(string $now, string $from, string $to, string $prevFrom, string $prevTo): void
    {
        $user = new User;
        $user->timezone = 'Asia/Tashkent';
        $at = Carbon::parse($now, 'Asia/Tashkent');
        $fmt = fn (Carbon $c) => $c->copy()->setTimezone('Asia/Tashkent')->format('Y-m-d H:i:s');

        $current = UserPeriod::monthToDate($user, $at);
        $previous = UserPeriod::previousMonthToDate($user, $at);

        $this->assertSame([$from, $to], [$fmt($current->from), $fmt($current->to)]);
        $this->assertSame([$prevFrom, $prevTo], [$fmt($previous->from), $fmt($previous->to)]);
    }
}
