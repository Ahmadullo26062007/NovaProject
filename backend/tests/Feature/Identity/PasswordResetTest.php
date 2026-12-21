<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Jobs\DeliverOtp;
use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\Concerns\InteractsWithAuth;
use Tests\TestCase;

final class PasswordResetTest extends TestCase
{
    use InteractsWithAuth, RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Queue::fake();
    }

    public function test_forgot_response_is_identical_for_existing_and_unknown_accounts(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);

        $known = $this->postJson('/api/v1/auth/password/forgot', ['identifier' => 'aziz@nova.uz'])->assertOk();
        $unknown = $this->postJson('/api/v1/auth/password/forgot', ['identifier' => 'ghost@nova.uz'])->assertOk();

        $this->assertSame($known->json('data'), $unknown->json('data'));
        Queue::assertPushed(DeliverOtp::class, 1);
    }

    public function test_reset_changes_password_and_signs_out_everywhere(): void
    {
        $user = User::factory()->create(['email' => 'aziz@nova.uz']);
        $user->createToken('old-phone');

        $this->postJson('/api/v1/auth/password/forgot', ['identifier' => 'aziz@nova.uz'])->assertOk();

        $this->postJson('/api/v1/auth/password/reset', [
            'identifier' => 'aziz@nova.uz',
            'code' => $this->lastOtp(),
            'password' => 'brand-new-pass-2',
            'password_confirmation' => 'brand-new-pass-2',
        ])->assertOk();

        $this->assertTrue(Hash::check('brand-new-pass-2', $user->fresh()->password));
        $this->assertSame(0, PersonalAccessToken::query()->count());
        $this->assertDatabaseHas('audit_logs', ['user_id' => $user->id, 'action' => 'auth.password_reset']);

        $this->postJson('/api/v1/auth/login', [
            'identifier' => 'aziz@nova.uz', 'password' => 'brand-new-pass-2', 'device' => $this->device(),
        ])->assertOk();
    }

    public function test_registration_code_cannot_reset_password(): void
    {
        User::factory()->unverified()->create(['email' => 'aziz@nova.uz']);
        $this->postJson('/api/v1/auth/otp/send', ['identifier' => 'aziz@nova.uz', 'purpose' => 'register'])->assertOk();

        $this->postJson('/api/v1/auth/password/reset', [
            'identifier' => 'aziz@nova.uz',
            'code' => $this->lastOtp(),
            'password' => 'brand-new-pass-2',
            'password_confirmation' => 'brand-new-pass-2',
        ])->assertStatus(422)->assertJsonPath('error.code', 'INVALID_OTP');
    }

    public function test_reset_with_wrong_code_fails(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz', 'password' => 'old-pass-1']);
        $this->postJson('/api/v1/auth/password/forgot', ['identifier' => 'aziz@nova.uz'])->assertOk();

        $this->postJson('/api/v1/auth/password/reset', [
            'identifier' => 'aziz@nova.uz',
            'code' => $this->wrongCode($this->lastOtp()),
            'password' => 'brand-new-pass-2',
            'password_confirmation' => 'brand-new-pass-2',
        ])->assertStatus(422);

        $this->assertTrue(Hash::check('old-pass-1', User::query()->sole()->password));
    }
}
