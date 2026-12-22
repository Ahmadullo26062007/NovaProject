<?php

declare(strict_types=1);

namespace Tests\Unit\Notifications;

use App\Modules\Notifications\Support\QuietHours;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class QuietHoursTest extends TestCase
{
    /**
     * @return iterable<string, array{?string, ?string, string, bool}>
     */
    public static function cases(): iterable
    {
        yield 'not set' => [null, null, '23:00', false];
        yield 'overnight, late' => ['22:00:00', '07:00:00', '23:30', true];
        yield 'overnight, early' => ['22:00', '07:00', '06:59', true];
        yield 'overnight, end is exclusive' => ['22:00', '07:00', '07:00', false];
        yield 'overnight, daytime' => ['22:00', '07:00', '12:00', false];
        yield 'same day window' => ['13:00', '15:00', '14:00', true];
        yield 'same day, outside' => ['13:00', '15:00', '15:30', false];
        yield 'empty window' => ['08:00', '08:00', '08:00', false];
    }

    #[DataProvider('cases')]
    public function test_window(?string $start, ?string $end, string $now, bool $expected): void
    {
        $this->assertSame($expected, QuietHours::contains($start, $end, Carbon::parse("2026-12-22 {$now}")));
    }
}
