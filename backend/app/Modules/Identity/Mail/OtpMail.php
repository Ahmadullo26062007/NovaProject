<?php

declare(strict_types=1);

namespace App\Modules\Identity\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

final class OtpMail extends Mailable
{
    public function __construct(
        public readonly string $code,
        public readonly int $minutes,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: __('identity.otp.mail_subject', ['code' => $this->code]));
    }

    public function content(): Content
    {
        $text = __('identity.otp.mail_body', ['code' => $this->code, 'minutes' => $this->minutes]);

        return new Content(htmlString: '<p style="font-family:Inter,Arial,sans-serif;font-size:15px">'.e($text).'</p>');
    }
}
