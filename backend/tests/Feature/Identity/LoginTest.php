<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Jobs\DeliverOtp;
use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Queue;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\Concerns\InteractsWithAuth;
use Tests\TestCase;

final class LoginTest extends TestCase
{
    use InteractsWithAuth, RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Queue::fake();
    }

    private function login(string $identifier, string $password = 'password', ?array $device = null): TestResponse
    {
        return $this->postJson('/api/v1/auth/login', [
            'identifier' => $identifier,
            'password' => $password,
            'device' => $device ?? $this->device(),
        ]);
    }

    public function test_login_with_email_returns_working_token(): void
    {
        $user = User::factory()->create(['email' => 'aziz@nova.uz']);

        $token = $this->login('AZIZ@nova.uz')->assertOk()->json('data.token');

        $this->getJson('/api/v1/auth/me', ['Authorization' => "Bearer {$token}"])
            ->assertOk()
            ->assertJsonPath('data.user.id', $user->id);
        $this->assertNotNull($user->fresh()->last_login_at);
        $this->assertDatabaseHas('audit_logs', ['user_id' => $user->id, 'action' => 'auth.login']);
    }

    public function test_login_with_phone_in_local_format(): void
    {
        User::factory()->withPhone()->create(['phone' => '+998901234567']);

        $this->login('90 123 45 67')->assertOk();
    }

    public function test_wrong_password_and_unknown_user_are_indistinguishable(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);

        $wrong = $this->login('aziz@nova.uz', 'nope-nope-1')->assertUnauthorized();
        $unknown = $this->login('ghost@nova.uz', 'nope-nope-1')->assertUnauthorized();

        $this->assertSame('INVALID_CREDENTIALS', $wrong->json('error.code'));
        $this->assertSame($wrong->json('error'), $unknown->json('error'));
    }

    public function test_account_is_locked_after_repeated_failures(): void
    {
        $this->withoutMiddleware(ThrottleRequests::class);
        User::factory()->create(['email' => 'aziz@nova.uz']);

        for ($i = 0; $i < 10; $i++) {
            $this->login('aziz@nova.uz', 'wrong-pass-1')->assertUnauthorized();
        }

        // Even the correct password is refused while locked.
        $this->login('aziz@nova.uz')->assertStatus(429)->assertJsonPath('error.code', 'TOO_MANY_REQUESTS');

        $this->travel(16)->minutes();
        $this->login('aziz@nova.uz')->assertOk();
    }

    public function test_route_throttle_limits_bursts_per_identifier(): void
    {
        for ($i = 0; $i < 5; $i++) {
            $this->login('ghost@nova.uz', 'wrong-pass-1');
        }

        $this->login('ghost@nova.uz', 'wrong-pass-1')->assertStatus(429);
    }

    public function test_unverified_user_gets_new_code_instead_of_token(): void
    {
        User::factory()->unverified()->create(['email' => 'aziz@nova.uz']);

        $this->login('aziz@nova.uz')
            ->assertForbidden()
            ->assertJsonPath('error.code', 'ACCOUNT_NOT_VERIFIED')
            ->assertJsonPath('error.details.otp.channel', 'email');

        Queue::assertPushed(DeliverOtp::class);
        $this->assertSame(0, PersonalAccessToken::query()->count());
    }

    public function test_suspended_user_cannot_login(): void
    {
        $user = User::factory()->create(['email' => 'aziz@nova.uz']);
        $user->forceFill(['status' => 'suspended'])->save();

        $this->login('aziz@nova.uz')->assertForbidden()->assertJsonPath('error.code', 'ACCOUNT_SUSPENDED');
    }

    public function test_second_login_on_same_device_revokes_previous_token(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);
        $device = $this->device();

        $old = $this->login('aziz@nova.uz', device: $device)->json('data.token');
        $new = $this->login('aziz@nova.uz', device: $device)->json('data.token');

        $this->assertSame(1, PersonalAccessToken::query()->count());
        $this->assertNull(PersonalAccessToken::findToken($old));
        $this->assertNotNull(PersonalAccessToken::findToken($new));
    }

    public function test_device_switching_accounts_drops_previous_push_token(): void
    {
        User::factory()->create(['email' => 'a@nova.uz']);
        $b = User::factory()->create(['email' => 'b@nova.uz']);
        $device = $this->device();

        $this->login('a@nova.uz', device: $device)->assertOk();
        Device::query()->whereKey($device['id'])->update(['fcm_token' => 'fcm-of-a']);

        $this->login('b@nova.uz', device: $device)->assertOk();

        $row = Device::query()->findOrFail($device['id']);
        $this->assertSame($b->id, $row->user_id);
        $this->assertNull($row->fcm_token);
    }

    public function test_logout_revokes_only_current_token(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);
        $phone = $this->login('aziz@nova.uz')->json('data.token');
        $tablet = $this->login('aziz@nova.uz')->json('data.token');

        $this->postJson('/api/v1/auth/logout', [], ['Authorization' => "Bearer {$phone}"])->assertOk();

        $this->assertNull(PersonalAccessToken::findToken($phone));
        $this->assertNotNull(PersonalAccessToken::findToken($tablet));
    }

    public function test_logout_all_revokes_every_token(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);
        $phone = $this->login('aziz@nova.uz')->json('data.token');
        $this->login('aziz@nova.uz')->assertOk();

        $this->postJson('/api/v1/auth/logout-all', [], ['Authorization' => "Bearer {$phone}"])->assertOk();

        $this->assertSame(0, PersonalAccessToken::query()->count());
    }

    public function test_expired_token_is_rejected(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);
        $token = $this->login('aziz@nova.uz')->json('data.token');

        $this->travel(91)->days();

        $this->getJson('/api/v1/auth/me', ['Authorization' => "Bearer {$token}"])->assertUnauthorized();
    }

    public function test_me_requires_token(): void
    {
        $this->getJson('/api/v1/auth/me')->assertUnauthorized()->assertJsonPath('error.code', 'UNAUTHENTICATED');
        $this->getJson('/api/v1/auth/me', ['Authorization' => 'Bearer nova_forged'])->assertUnauthorized();
    }

    public function test_device_payload_is_validated(): void
    {
        User::factory()->create(['email' => 'aziz@nova.uz']);

        $this->login('aziz@nova.uz', device: ['id' => 'not-a-uuid', 'platform' => 'symbian'])
            ->assertStatus(422)
            ->assertJsonStructure(['error' => ['fields' => ['device.id', 'device.platform']]]);
    }
}
