<?php

declare(strict_types=1);

namespace App\Modules\Planner\Support;

use App\Support\Dates\RecurrenceCalculator;
use Illuminate\Support\Carbon;
use InvalidArgumentException;

/**
 * The RRULE subset NOVA supports (docs/PRD.md PLN-06):
 *   FREQ=DAILY[;INTERVAL=n]
 *   FREQ=WEEKLY[;INTERVAL=n][;BYDAY=MO,WE,FR]
 *   FREQ=MONTHLY[;INTERVAL=n][;BYMONTHDAY=1..31]
 * plus an optional UNTIL=YYYYMMDD or COUNT=n (COUNT includes the first occurrence).
 */
final readonly class TaskRecurrence
{
    private const DAYS = ['MO' => 1, 'TU' => 2, 'WE' => 3, 'TH' => 4, 'FR' => 5, 'SA' => 6, 'SU' => 7];

    private const MAX_COUNT = 1000;

    /**
     * @param  list<int>|null  $weekdays
     */
    private function __construct(
        public string $frequency,
        public int $interval,
        public ?array $weekdays,
        public ?int $monthDay,
        public ?Carbon $until,
        public ?int $count,
    ) {}

    /**
     * @throws InvalidArgumentException on anything outside the subset
     */
    public static function parse(string $rule): self
    {
        $parts = [];
        foreach (explode(';', strtoupper(trim(preg_replace('/^RRULE:/i', '', $rule) ?? ''))) as $part) {
            if ($part === '') {
                continue;
            }
            [$key, $value] = array_pad(explode('=', $part, 2), 2, '');
            if ($value === '' || isset($parts[$key])) {
                throw new InvalidArgumentException("Invalid RRULE part {$part}.");
            }
            $parts[$key] = $value;
        }

        $frequency = match ($parts['FREQ'] ?? null) {
            'DAILY' => 'daily',
            'WEEKLY' => 'weekly',
            'MONTHLY' => 'monthly',
            default => throw new InvalidArgumentException('FREQ must be DAILY, WEEKLY or MONTHLY.'),
        };

        $unknown = array_diff(array_keys($parts), ['FREQ', 'INTERVAL', 'BYDAY', 'BYMONTHDAY', 'UNTIL', 'COUNT']);
        if ($unknown !== []) {
            throw new InvalidArgumentException('Unsupported RRULE parts: '.implode(',', $unknown).'.');
        }

        $interval = isset($parts['INTERVAL']) ? self::int($parts['INTERVAL'], 1, 99) : 1;

        $weekdays = null;
        if (isset($parts['BYDAY'])) {
            if ($frequency !== 'weekly') {
                throw new InvalidArgumentException('BYDAY is only supported with FREQ=WEEKLY.');
            }
            $weekdays = [];
            foreach (explode(',', $parts['BYDAY']) as $day) {
                $weekdays[] = self::DAYS[$day] ?? throw new InvalidArgumentException("Unknown weekday {$day}.");
            }
            $weekdays = array_values(array_unique($weekdays));
            sort($weekdays);
        }

        $monthDay = null;
        if (isset($parts['BYMONTHDAY'])) {
            if ($frequency !== 'monthly') {
                throw new InvalidArgumentException('BYMONTHDAY is only supported with FREQ=MONTHLY.');
            }
            $monthDay = self::int($parts['BYMONTHDAY'], 1, 31);
        }

        if (isset($parts['UNTIL'], $parts['COUNT'])) {
            throw new InvalidArgumentException('UNTIL and COUNT cannot be combined.');
        }

        $until = null;
        if (isset($parts['UNTIL'])) {
            $until = preg_match('/^\d{8}$/', $parts['UNTIL']) === 1 ? Carbon::createFromFormat('!Ymd', $parts['UNTIL']) : false;
            if (! $until instanceof Carbon || $until->format('Ymd') !== $parts['UNTIL']) {
                throw new InvalidArgumentException('UNTIL must be a date like 20271231.');
            }
        }

        $count = isset($parts['COUNT']) ? self::int($parts['COUNT'], 1, self::MAX_COUNT) : null;

        return new self($frequency, $interval, $weekdays, $monthDay, $until, $count);
    }

    public static function isValid(string $rule): bool
    {
        try {
            self::parse($rule);

            return true;
        } catch (InvalidArgumentException) {
            return false;
        }
    }

    /**
     * Canonical text form (stable ordering), as stored in tasks.recurrence_rule.
     */
    public function toString(): string
    {
        $parts = ['FREQ='.strtoupper($this->frequency)];
        if ($this->interval > 1) {
            $parts[] = 'INTERVAL='.$this->interval;
        }
        if ($this->weekdays !== null) {
            $names = array_flip(self::DAYS);
            $parts[] = 'BYDAY='.implode(',', array_map(fn (int $d) => $names[$d], $this->weekdays));
        }
        if ($this->monthDay !== null) {
            $parts[] = 'BYMONTHDAY='.$this->monthDay;
        }
        if ($this->until !== null) {
            $parts[] = 'UNTIL='.$this->until->format('Ymd');
        }
        if ($this->count !== null) {
            $parts[] = 'COUNT='.$this->count;
        }

        return implode(';', $parts);
    }

    /**
     * Occurrence dates from the series start (inclusive) up to $to (inclusive), honouring UNTIL/COUNT.
     * The start itself is always the first occurrence (it is the series' own task).
     *
     * @return list<string> Y-m-d
     */
    public function occurrences(Carbon $start, Carbon $to): array
    {
        $date = $start->copy()->startOfDay();
        $monthDay = $this->monthDay ?? ($this->frequency === 'monthly' ? $date->day : null);
        $dates = [];

        while ($date->lte($to) && ($this->until === null || $date->lte($this->until)) && ($this->count === null || count($dates) < $this->count)) {
            $dates[] = $date->toDateString();
            $date = RecurrenceCalculator::next($this->frequency, $this->interval, $date, $monthDay, $this->weekdays);

            if (count($dates) > 5000) {
                break; // safety net, never reached with sane horizons
            }
        }

        return $dates;
    }

    private static function int(string $value, int $min, int $max): int
    {
        if (preg_match('/^\d+$/', $value) !== 1 || (int) $value < $min || (int) $value > $max) {
            throw new InvalidArgumentException("Value {$value} must be between {$min} and {$max}.");
        }

        return (int) $value;
    }
}
