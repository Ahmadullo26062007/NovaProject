<?php

declare(strict_types=1);

namespace App\Modules\Habits\Support;

use Carbon\CarbonImmutable;

/**
 * Pure streak rules (unit-tested in tests/Unit/Habits):
 *  - a day is done when its count reaches the daily target;
 *  - only scheduled days can break a streak (weekly habits skip the other weekdays);
 *  - a done day always counts, scheduled or not;
 *  - today never breaks a streak while it is still running.
 */
final class StreakCalculator
{
    /**
     * @param  array<string, int>  $counts  'Y-m-d' => count
     * @param  list<int>|null  $weekdays  ISO weekdays (1 = Monday); null = every day
     */
    public function __construct(
        private readonly array $counts,
        private readonly int $target,
        private readonly ?array $weekdays,
        private readonly CarbonImmutable $today,
        private readonly CarbonImmutable $since,
    ) {}

    public function scheduled(CarbonImmutable $day): bool
    {
        return $this->weekdays === null || in_array($day->isoWeekday(), $this->weekdays, true);
    }

    public function count(CarbonImmutable $day): int
    {
        return $this->counts[$day->toDateString()] ?? 0;
    }

    public function done(CarbonImmutable $day): bool
    {
        return $this->count($day) >= $this->target;
    }

    public function current(): int
    {
        $streak = 0;
        for ($day = $this->today; $day->gte($this->start()); $day = $day->subDay()) {
            if ($this->done($day)) {
                $streak++;
            } elseif ($this->scheduled($day) && ! $day->equalTo($this->today)) {
                break;
            }
        }

        return $streak;
    }

    public function longest(): int
    {
        $longest = 0;
        $run = 0;
        for ($day = $this->start(); $day->lte($this->today); $day = $day->addDay()) {
            if ($this->done($day)) {
                $longest = max($longest, ++$run);
            } elseif ($this->scheduled($day) && ! $day->equalTo($this->today)) {
                $run = 0;
            }
        }

        return $longest;
    }

    /**
     * Share of scheduled days done in the last [$days] days (today counts only once done).
     * Integer percent, null when nothing was scheduled yet.
     */
    public function completionRate(int $days = 30): ?int
    {
        $from = $this->today->subDays($days - 1);
        if ($from->lt($this->start())) {
            $from = $this->start();
        }
        $scheduled = 0;
        $done = 0;
        for ($day = $from; $day->lte($this->today); $day = $day->addDay()) {
            if (! $this->scheduled($day) || ($day->equalTo($this->today) && ! $this->done($day))) {
                continue;
            }
            $scheduled++;
            $done += $this->done($day) ? 1 : 0;
        }

        return $scheduled === 0 ? null : intdiv($done * 100, $scheduled);
    }

    /**
     * @return list<array{date: string, count: int, done: bool, scheduled: bool}>
     */
    public function lastDays(int $days): array
    {
        $out = [];
        for ($day = $this->today->subDays($days - 1); $day->lte($this->today); $day = $day->addDay()) {
            $out[] = ['date' => $day->toDateString(), 'count' => $this->count($day), 'done' => $this->done($day), 'scheduled' => $this->scheduled($day)];
        }

        return $out;
    }

    private function start(): CarbonImmutable
    {
        $first = $this->counts === [] ? null : CarbonImmutable::parse(min(array_keys($this->counts)), $this->today->getTimezone());

        return $first !== null && $first->lt($this->since) ? $first : $this->since;
    }
}
