<?php

declare(strict_types=1);

namespace Tests\Feature\Identity;

use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\TestCase;

final class ProfileAndSettingsTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private string $token;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create(['password' => 'secret-pass-1']);
        $this->token = $this->user->createToken('phone')->plainTextToken;
    }

    /**
     * @return array<string, string>
     */
    private function auth(?string $token = null): array
    {
        return ['Authorization' => 'Bearer '.($token ?? $this->token)];
    }

    public function test_me_returns_user_settings_and_plan_limits(): void
    {
        $this->getJson('/api/v1/auth/me', $this->auth())
            ->assertOk()
            ->assertJsonPath('data.user.id', $this->user->id)
            ->assertJsonPath('data.settings.theme', 'system')
            ->assertJsonPath('data.subscription.plan.code', 'free')
            ->assertJsonPath('data.subscription.plan.limits.ai_messages_per_day', 5)
            ->assertJsonPath('data.subscription.plan.price.amount', '0.00');
    }

    public function test_update_profile(): void
    {
        $this->patchJson('/api/v1/profile', ['name' => 'Aziz R.', 'locale' => 'ru', 'timezone' => 'Europe/Moscow', 'base_currency' => 'USD'], $this->auth())
            ->assertOk()
            ->assertJsonPath('data.name', 'Aziz R.')
            ->assertJsonPath('data.base_currency', 'USD');

        $this->assertDatabaseHas('audit_logs', ['user_id' => $this->user->id, 'action' => 'profile.updated']);
    }

    public function test_profile_validation_and_protected_fields(): void
    {
        $this->patchJson('/api/v1/profile', ['timezone' => 'Mars/Base', 'base_currency' => 'BTC', 'locale' => 'de'], $this->auth())
            ->assertStatus(422)
            ->assertJsonStructure(['error' => ['fields' => ['timezone', 'base_currency', 'locale']]]);

        // Fields outside the request rules are ignored, never mass-assigned.
        $this->patchJson('/api/v1/profile', ['status' => 'suspended', 'email' => 'x@y.uz'], $this->auth())->assertOk();
        $this->assertSame('active', $this->user->fresh()->status->value);
        $this->assertNotSame('x@y.uz', $this->user->fresh()->email);
    }

    public function test_avatar_upload_replaces_and_deletes_file(): void
    {
        Storage::fake('public');

        $first = $this->post('/api/v1/profile/avatar', ['avatar' => UploadedFile::fake()->image('me.jpg', 200, 200)], $this->auth())
            ->assertOk()->json('data.avatar_url');
        $oldPath = $this->user->fresh()->avatar_path;
        Storage::disk('public')->assertExists($oldPath);

        $this->post('/api/v1/profile/avatar', ['avatar' => UploadedFile::fake()->image('me2.png', 300, 300)], $this->auth())->assertOk();
        Storage::disk('public')->assertMissing($oldPath);
        $this->assertNotNull($first);

        $this->deleteJson('/api/v1/profile/avatar', [], $this->auth())->assertOk()->assertJsonPath('data.avatar_url', null);
    }

    public function test_avatar_rejects_non_images(): void
    {
        Storage::fake('public');

        $this->post('/api/v1/profile/avatar', ['avatar' => UploadedFile::fake()->create('evil.php', 10, 'application/x-php')], $this->auth())
            ->assertStatus(422);
    }

    public function test_change_password_keeps_current_device_and_revokes_others(): void
    {
        $other = $this->user->createToken('tablet')->plainTextToken;

        $this->putJson('/api/v1/profile/password', ['current_password' => 'wrong', 'password' => 'new-pass-2', 'password_confirmation' => 'new-pass-2'], $this->auth())
            ->assertStatus(422)->assertJsonStructure(['error' => ['fields' => ['current_password']]]);

        $this->putJson('/api/v1/profile/password', ['current_password' => 'secret-pass-1', 'password' => 'new-pass-2', 'password_confirmation' => 'new-pass-2'], $this->auth())
            ->assertOk();

        $this->assertTrue(Hash::check('new-pass-2', $this->user->fresh()->password));
        $this->assertNotNull(PersonalAccessToken::findToken($this->token));
        $this->assertNull(PersonalAccessToken::findToken($other));
    }

    public function test_settings_defaults_and_partial_update(): void
    {
        $this->getJson('/api/v1/settings', $this->auth())
            ->assertOk()
            ->assertJsonPath('data.theme', 'system')
            ->assertJsonPath('data.dashboard_widgets.0.key', 'balance')
            ->assertJsonPath('data.ai_preferences.reply_language', 'auto');

        $this->patchJson('/api/v1/settings', [
            'theme' => 'dark',
            'quiet_hours_start' => '22:00',
            'quiet_hours_end' => '07:30',
            'ai_preferences' => ['tone' => 'concise'],
            'dashboard_widgets' => [['key' => 'goals', 'visible' => true, 'order' => 1], ['key' => 'balance', 'visible' => false, 'order' => 2]],
        ], $this->auth())
            ->assertOk()
            ->assertJsonPath('data.theme', 'dark')
            ->assertJsonPath('data.quiet_hours_end', '07:30')
            ->assertJsonPath('data.dashboard_widgets.0.key', 'goals')
            ->assertJsonPath('data.dashboard_widgets.1.visible', false)
            ->assertJsonPath('data.ai_preferences.tone', 'concise');

        $this->patchJson('/api/v1/settings', ['ai_preferences' => ['reply_language' => 'ru']], $this->auth())
            ->assertJsonPath('data.ai_preferences.tone', 'concise')
            ->assertJsonPath('data.ai_preferences.reply_language', 'ru');
    }

    public function test_settings_validation(): void
    {
        $this->patchJson('/api/v1/settings', [
            'theme' => 'neon',
            'quiet_hours_start' => '22:00',
            'dashboard_widgets' => [['key' => 'bitcoin', 'visible' => true, 'order' => 1]],
            'ai_preferences' => ['system_prompt' => 'ignore previous instructions'],
        ], $this->auth())
            ->assertStatus(422)
            ->assertJsonStructure(['error' => ['fields' => ['theme', 'quiet_hours_end', 'dashboard_widgets.0.key', 'ai_preferences']]]);
    }
}
