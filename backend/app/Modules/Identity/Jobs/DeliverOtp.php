<?php

declare(strict_types=1);

namespace App\Modules\Identity\Jobs;

use App\Modules\Identity\Contracts\SmsGateway;
use App\Modules\Identity\Enums\IdentifierType;
use App\Modules\Identity\Mail\OtpMail;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Support\Facades\Mail;

/**
 * Sends an OTP code. The payload is encrypted in the queue (it contains the code).
 */
final class DeliverOtp implements ShouldBeEncrypted, ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [5, 30];

    public function __construct(
        public readonly IdentifierType $type,
        public readonly string $destination,
        public readonly string $code,
        public readonly int $minutes,
        public readonly string $locale,
    ) {
        $this->afterCommit();
    }

    public function handle(SmsGateway $sms): void
    {
        if ($this->type === IdentifierType::Email) {
            Mail::to($this->destination)->locale($this->locale)->send(new OtpMail($this->code, $this->minutes));

            return;
        }

        $sms->send($this->destination, __('identity.otp.sms', ['code' => $this->code, 'minutes' => $this->minutes], $this->locale));
    }
}
