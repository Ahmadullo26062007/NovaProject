<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use App\Modules\Identity\Models\User;
use Illuminate\Support\Carbon;

/**
 * Calendar periods in the user's own time zone, returned as UTC instants for querying.
 * "This month" for a user in Tashkent starts at 00:00 Tashkent time, not UTC.
 */
final readonly class UserPeriod
{
    private function __construct(
        public Carbon $from,
        public Carbon $to,
    ) {}

    public static function month(User $user, ?Carbon $reference = null): self
    {
        $local = ($reference ?? now())->copy()->setTimezone($user->timezone);

        return new self($local->copy()->startOfMonth()->utc(), $local->copy()->endOfMonth()->utc());
    }

    public static function between(User $user, string $fromDate, string $toDate): self
    {
        return new self(
            Carbon::parse($fromDate, $user->timezone)->startOfDay()->utc(),
            Carbon::parse($toDate, $user->timezone)->endOfDay()->utc(),
        );
    }

    public static function today(User $user): string
    {
        return now($user->timezone)->toDateString();
    }

    public function days(): int
    {
        return (int) $this->from->diffInDays($this->to) + 1;
    }
}
