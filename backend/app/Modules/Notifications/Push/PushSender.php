<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Push;

interface PushSender
{
    public function name(): string;

    /**
     * @param  list<string>  $tokens
     *
     * @throws PushUnavailable
     */
    public function send(PushMessage $message, array $tokens): PushReport;
}
