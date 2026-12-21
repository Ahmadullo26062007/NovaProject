<?php

declare(strict_types=1);

namespace App\Modules\Identity\Sms;

use App\Modules\Identity\Contracts\SmsGateway;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * Development driver: writes the SMS to the log instead of sending it.
 * Refuses to run in production so a misconfiguration can never leak codes to logs silently.
 */
final class LogSmsGateway implements SmsGateway
{
    public function send(string $phone, string $message): void
    {
        if (app()->isProduction()) {
            throw new RuntimeException('The "log" SMS driver must not be used in production. Configure NOVA_SMS_DRIVER.');
        }

        Log::channel(config('nova.sms.log_channel'))->info("[SMS to {$phone}] {$message}");
    }
}
