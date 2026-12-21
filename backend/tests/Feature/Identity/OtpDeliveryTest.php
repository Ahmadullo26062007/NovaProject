<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Contracts\SmsGateway;
use App\Modules\Identity\Enums\IdentifierType;
use App\Modules\Identity\Jobs\DeliverOtp;
use App\Modules\Identity\Mail\OtpMail;
use App\Modules\Identity\Sms\LogSmsGateway;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Support\Facades\Mail;
use RuntimeException;
use Tests\TestCase;

final class OtpDeliveryTest extends TestCase
{
    public function test_email_code_is_mailed_in_users_language(): void
    {
        Mail::fake();

        (new DeliverOtp(IdentifierType::Email, 'aziz@nova.uz', '123456', 5, 'ru'))->handle(app(SmsGateway::class));

        Mail::assertSent(OtpMail::class, function (OtpMail $mail) {
            return $mail->hasTo('aziz@nova.uz')
                && $mail->locale === 'ru'
                && $mail->code === '123456';
        });
    }

    public function test_phone_code_is_sent_by_sms_in_users_language(): void
    {
        $sms = new class implements SmsGateway
        {
            /** @var list<array{string, string}> */
            public array $sent = [];

            public function send(string $phone, string $message): void
            {
                $this->sent[] = [$phone, $message];
            }
        };

        (new DeliverOtp(IdentifierType::Phone, '+998901234567', '654321', 5, 'uz'))->handle($sms);

        $this->assertSame('+998901234567', $sms->sent[0][0]);
        $this->assertStringContainsString('654321', $sms->sent[0][1]);
        $this->assertStringContainsString('tasdiqlash kodingiz', $sms->sent[0][1]);
    }

    public function test_job_payload_is_encrypted_in_queue(): void
    {
        $this->assertInstanceOf(ShouldBeEncrypted::class, new DeliverOtp(IdentifierType::Email, 'a@b.uz', '1', 5, 'uz'));
    }

    public function test_log_sms_driver_refuses_to_run_in_production(): void
    {
        $this->app['env'] = 'production';

        $this->expectException(RuntimeException::class);
        (new LogSmsGateway)->send('+998901234567', 'code 1');
    }
}
