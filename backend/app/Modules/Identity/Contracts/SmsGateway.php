<?php

declare(strict_types=1);

namespace App\Modules\Identity\Contracts;

/**
 * Outbound SMS provider (Eskiz, Playmobile … — connected when credentials exist).
 */
interface SmsGateway
{
    /**
     * @param  string  $phone  E.164
     */
    public function send(string $phone, string $message): void;
}
