<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Push;

/**
 * No push provider configured: notifications live only in the in-app history.
 */
final class NullSender implements PushSender
{
    public function name(): string
    {
        return 'none';
    }

    public function send(PushMessage $message, array $tokens): PushReport
    {
        return new PushReport(0);
    }
}
