<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Jobs\DeliverOtp;
use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLog;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Queue;
use Tests\Concerns\InteractsWithAuth;
use Tests\TestCase;

final class RegistrationTest extends TestCase
{
    use InteractsWithAuth, RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Queue::fake();
    }

    /**
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function payload(array $overrides = []): array
    {
        return array_merge([
            'name' => 'Aziz',
            'email' => 'Aziz@Nova.uz',
            'password' => 'secret-pass-1',
            'password_confirmation' => 'secret-pass-1',
            'locale' => 'uz',
        ], $overrides);
    }

    public function test_register_with_email_creates_unverified_user_and_sends_code(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())
            ->assertCreated()
            ->assertJsonPath('data.otp.channel', 'email')
            ->assertJsonPath('data.otp.identifier', 'a***z@nova.uz')
            ->assertJsonPath('data.otp.expires_in', 300)
            ->assertJsonMissingPath('data.token');

        $user = User::query()->sole();
        $this->assertSame('aziz@nova.uz', $user->email);
        $this->assertFalse($user->isVerified());
        Queue::assertPushed(DeliverOtp::class, fn (DeliverOtp $job) => $job->destination === 'aziz@nova.uz' && strlen($job->code) === 6);
        $this->assertDatabaseHas('audit_logs', ['user_id' => $user->id, 'action' => 'auth.registered']);
    }

    public function test_code_is_never_stored_in_plain_text(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();
        $code = $this->lastOtp();

        $row = (array) \DB::table('otp_codes')->sole();
        $this->assertStringNotContainsString($code, implode('|', array_map('strval', $row)));
        $this->assertStringNotContainsString('aziz', implode('|', array_map('strval', $row)));
    }

    public function test_register_with_local_phone_format_is_normalized(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload(['email' => null, 'phone' => '90 123-45-67']))
            ->assertCreated()
            ->assertJsonPath('data.otp.channel', 'sms')
            ->assertJsonPath('data.otp.identifier', '+99890*****67');

        $this->assertSame('+998901234567', User::query()->sole()->phone);
    }

    public function test_verify_issues_token_and_registers_device(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();
        $device = $this->device();

        $response = $this->postJson('/api/v1/auth/otp/verify', [
            'identifier' => 'aziz@nova.uz',
            'code' => $this->lastOtp(),
            'device' => $device,
        ])->assertOk()
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.email_verified', true)
            ->assertJsonPath('data.user.status', 'active');

        $token = $response->json('data.token');
        $this->assertMatchesRegularExpression('/^\d+\|nova_[A-Za-z0-9]{40}/', $token); // Sanctum: "<id>|<prefix><secret>"
        $this->assertNotNull($response->json('data.expires_at'));

        $this->getJson('/api/v1/auth/me', ['Authorization' => "Bearer {$token}"])
            ->assertOk()
            ->assertJsonPath('data.user.email', 'aziz@nova.uz');

        $this->assertDatabaseHas('devices', ['id' => $device['id'], 'platform' => 'android']);
        $this->assertNotNull(Device::query()->sole()->token_id);
    }

    public function test_code_can_be_used_only_once(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();
        $body = ['identifier' => 'aziz@nova.uz', 'code' => $this->lastOtp(), 'device' => $this->device()];

        $this->postJson('/api/v1/auth/otp/verify', $body)->assertOk();
        $this->postJson('/api/v1/auth/otp/verify', $body)
            ->assertStatus(422)
            ->assertJsonPath('error.code', 'INVALID_OTP');
    }

    public function test_wrong_code_is_rejected_and_attempts_are_limited(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();
        $code = $this->lastOtp();
        $body = fn (string $c) => ['identifier' => 'aziz@nova.uz', 'code' => $c, 'device' => $this->device()];

        $this->withoutMiddleware(ThrottleRequests::class);

        for ($i = 1; $i <= 4; $i++) {
            $this->postJson('/api/v1/auth/otp/verify', $body($this->wrongCode($code)))
                ->assertStatus(422)
                ->assertJsonPath('error.details.reason', 'invalid');
        }

        $this->postJson('/api/v1/auth/otp/verify', $body($this->wrongCode($code)))
            ->assertJsonPath('error.details.reason', 'too_many_attempts');

        // Even the correct code no longer works.
        $this->postJson('/api/v1/auth/otp/verify', $body($code))
            ->assertStatus(422)
            ->assertJsonPath('error.details.reason', 'too_many_attempts');
    }

    public function test_expired_code_is_rejected(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();
        $code = $this->lastOtp();
        $this->travel(6)->minutes();

        $this->postJson('/api/v1/auth/otp/verify', ['identifier' => 'aziz@nova.uz', 'code' => $code, 'device' => $this->device()])
            ->assertStatus(422)
            ->assertJsonPath('error.details.reason', 'expired');
    }

    public function test_resend_respects_cooldown_and_invalidates_previous_code(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();
        $first = $this->lastOtp();

        $this->postJson('/api/v1/auth/otp/send', ['identifier' => 'aziz@nova.uz', 'purpose' => 'register'])
            ->assertStatus(429)
            ->assertHeader('Retry-After');

        $this->travel(61)->seconds();
        $this->postJson('/api/v1/auth/otp/send', ['identifier' => 'aziz@nova.uz', 'purpose' => 'register'])->assertOk();
        $second = $this->lastOtp();

        if ($first !== $second) {
            $this->postJson('/api/v1/auth/otp/verify', ['identifier' => 'aziz@nova.uz', 'code' => $first, 'device' => $this->device()])
                ->assertStatus(422);
        }
        $this->postJson('/api/v1/auth/otp/verify', ['identifier' => 'aziz@nova.uz', 'code' => $second, 'device' => $this->device()])
            ->assertOk();
    }

    public function test_resend_for_unknown_identifier_looks_identical_and_sends_nothing(): void
    {
        $this->postJson('/api/v1/auth/otp/send', ['identifier' => 'ghost@nova.uz', 'purpose' => 'register'])
            ->assertOk()
            ->assertJsonPath('data.otp.channel', 'email');

        Queue::assertNothingPushed();
    }

    public function test_verified_email_cannot_be_registered_again(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);

        $this->postJson('/api/v1/auth/register', $this->payload())
            ->assertStatus(422)
            ->assertJsonStructure(['error' => ['fields' => ['email']]]);
    }

    public function test_pending_registration_can_be_restarted(): void
    {
        User::factory()->unverified()->create(['email' => 'aziz@nova.uz', 'name' => 'Old']);

        $this->postJson('/api/v1/auth/register', $this->payload(['name' => 'New']))->assertCreated();

        $this->assertSame('New', User::query()->sole()->name);
    }

    public function test_validation_rules(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload(['phone' => '+998901234567']))
            ->assertStatus(422)->assertJsonStructure(['error' => ['fields' => ['email']]]);

        $this->postJson('/api/v1/auth/register', $this->payload(['email' => null]))
            ->assertStatus(422)->assertJsonStructure(['error' => ['fields' => ['email', 'phone']]]);

        $this->postJson('/api/v1/auth/register', $this->payload(['password' => 'short', 'password_confirmation' => 'short']))
            ->assertStatus(422)->assertJsonStructure(['error' => ['fields' => ['password']]]);

        $this->postJson('/api/v1/auth/register', $this->payload(['email' => null, 'phone' => 'abc']))
            ->assertStatus(422)->assertJsonStructure(['error' => ['fields' => ['phone']]]);
    }

    public function test_audit_never_contains_password(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();

        foreach (AuditLog::all() as $log) {
            $this->assertStringNotContainsString('secret-pass-1', (string) json_encode($log->changes));
        }
    }
}
