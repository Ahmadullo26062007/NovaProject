<?php

declare(strict_types=1);

namespace App\Support\Dates;

use Illuminate\Support\Carbon;

/**
 * Next occurrence dates of a recurring rule (money rules and recurring tasks). Pure date arithmetic, no time zones.
 * Monthly rules on day 29–31 are clamped to the month's last day (31 Jan → 28/29 Feb → 31 Mar).
 */
final class RecurrenceCalculator
{
    /**
     * @param  list<int>|null  $weekdays  ISO weekdays 1 (Mon) … 7 (Sun)
     */
    public static function first(string $frequency, Carbon $startsOn, ?int $dayOfMonth, ?array $weekdays): Carbon
    {
        $date = $startsOn->copy()->startOfDay();

        return match ($frequency) {
            'weekly' => $weekdays ? self::nextWeekday($date, $weekdays, inclusive: true) : $date,
            'monthly' => self::clampDay($date->copy()->startOfMonth(), $dayOfMonth ?? $date->day)->lt($date)
                ? self::clampDay($date->copy()->startOfMonth()->addMonthNoOverflow(), $dayOfMonth ?? $date->day)
                : self::clampDay($date->copy()->startOfMonth(), $dayOfMonth ?? $date->day),
            default => $date,
        };
    }

    /**
     * @param  list<int>|null  $weekdays
     */
    public static function next(string $frequency, int $interval, Carbon $current, ?int $dayOfMonth, ?array $weekdays): Carbon
    {
        $current = $current->copy()->startOfDay();
        $interval = max(1, $interval);

        return match ($frequency) {
            'daily' => $current->addDays($interval),
            'weekly' => $weekdays ? self::nextWeeklyByDay($current, $interval, $weekdays) : $current->addWeeks($interval),
            'monthly' => self::clampDay($current->startOfMonth()->addMonthsNoOverflow($interval), $dayOfMonth ?? 1),
            'yearly' => $current->addYearsNoOverflow($interval),
            default => throw new \InvalidArgumentException("Unknown frequency {$frequency}."),
        };
    }

    /**
     * Next listed weekday in the same ISO week, otherwise the first listed weekday $interval weeks later
     * ("every 2 weeks on Mon and Thu").
     *
     * @param  list<int>  $weekdays
     */
    private static function nextWeeklyByDay(Carbon $current, int $interval, array $weekdays): Carbon
    {
        sort($weekdays);
        $today = $current->isoWeekday();

        foreach ($weekdays as $day) {
            if ($day > $today) {
                return $current->copy()->addDays($day - $today);
            }
        }

        return $current->copy()->startOfWeek(Carbon::MONDAY)->addWeeks($interval)->addDays($weekdays[0] - 1);
    }

    /**
     * @param  list<int>  $weekdays
     */
    private static function nextWeekday(Carbon $from, array $weekdays, bool $inclusive): Carbon
    {
        $date = $inclusive ? $from->copy() : $from->copy()->addDay();

        for ($i = 0; $i < 7; $i++) {
            if (in_array($date->isoWeekday(), $weekdays, true)) {
                return $date;
            }
            $date->addDay();
        }

        return $date;
    }

    private static function clampDay(Carbon $monthStart, int $day): Carbon
    {
        return $monthStart->copy()->day(min($day, $monthStart->daysInMonth));
    }
}
