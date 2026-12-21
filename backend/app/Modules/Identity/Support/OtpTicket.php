<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

/**
 * What the client learns after an OTP was issued (never the code itself).
 */
final readonly class OtpTicket
{
    public function __construct(
        public Identifier $identifier,
        public int $expiresIn,
        public int $resendIn,
    ) {}

    /**
     * @return array{identifier: string, channel: string, expires_in: int, resend_in: int}
     */
    public function toArray(): array
    {
        return [
            'identifier' => $this->identifier->masked(),
            'channel' => $this->identifier->isEmail() ? 'email' : 'sms',
            'expires_in' => $this->expiresIn,
            'resend_in' => $this->resendIn,
        ];
    }
}
