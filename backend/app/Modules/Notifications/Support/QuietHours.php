<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Support;

use Illuminate\Support\Carbon;

/**
 * "Do not disturb" window in the user's local time; may wrap past midnight (22:00–07:00).
 */
final class QuietHours
{
    public static function contains(?string $start, ?string $end, Carbon $localNow): bool
    {
        if ($start === null || $end === null) {
            return false;
        }

        $from = substr($start, 0, 5);
        $to = substr($end, 0, 5);
        $now = $localNow->format('H:i');

        if ($from === $to) {
            return false;
        }

        return $from < $to
            ? $now >= $from && $now < $to
            : $now >= $from || $now < $to;
    }
}
