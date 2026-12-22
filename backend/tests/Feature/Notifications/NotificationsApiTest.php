<?php

declare(strict_types=1);

namespace Tests\Feature\Notifications;

use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Actions\NotifyUser;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Notifications\Push\PushSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class NotificationsApiTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private User $other;

    private RecordingPushSender $push;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create();
        $this->other = User::factory()->create();
        $this->push = new RecordingPushSender;
        $this->app->instance(PushSender::class, $this->push);
    }

    private function notify(User $user, string $title, ?string $key = null): ?Notification
    {
        return app(NotifyUser::class)($user, 'reminder', $title, 'body', ['task_id' => 't1'], $key);
    }

    private function token(string $suffix = 'a'): string
    {
        return 'fcm-token-'.str_repeat($suffix, 30);
    }

    private function register(User $user, string $id, ?string $token): TestResponse
    {
        return $this->postJson('/api/v1/devices', ['id' => $id, 'platform' => 'android', 'fcm_token' => $token, 'name' => 'Pixel'], $this->as($user));
    }

    public function test_history_lists_only_own_notifications_newest_first_with_unread_count(): void
    {
        $this->notify($this->user, 'Birinchi');
        $this->travel(1)->minutes();
        $this->notify($this->user, 'Ikkinchi');
        $this->notify($this->other, 'Begona');

        $response = $this->getJson('/api/v1/notifications', $this->as($this->user))->assertOk();
        $this->assertSame(['Ikkinchi', 'Birinchi'], array_column($response->json('data'), 'title'));
        $this->assertSame(2, $response->json('meta.unread_count'));
        $this->assertSame(['task_id' => 't1'], $response->json('data.0.data'));
        $this->assertArrayNotHasKey('dedup_key', $response->json('data.0'));
    }

    public function test_read_one_read_all_and_unread_filter(): void
    {
        $first = $this->notify($this->user, 'Birinchi');
        $this->notify($this->user, 'Ikkinchi');
        $h = $this->as($this->user);

        $this->postJson("/api/v1/notifications/{$first?->id}/read", [], $h)->assertOk()->assertJsonPath('data.read_at', fn ($v) => $v !== null);
        $unread = $this->getJson('/api/v1/notifications?filter[unread]=1', $h)->assertOk();
        $this->assertSame(['Ikkinchi'], array_column($unread->json('data'), 'title'));
        $this->assertSame(1, $unread->json('meta.unread_count'));

        $this->postJson('/api/v1/notifications/read-all', [], $h)->assertOk()->assertJsonPath('data.updated', 1);
        $this->assertSame(0, $this->getJson('/api/v1/notifications', $h)->json('meta.unread_count'));
    }

    public function test_foreign_notification_is_404_and_read_all_touches_only_own(): void
    {
        $foreign = $this->notify($this->other, 'Begona');

        $this->postJson("/api/v1/notifications/{$foreign?->id}/read", [], $this->as($this->user))->assertNotFound();
        $this->postJson('/api/v1/notifications/not-a-uuid/read', [], $this->as($this->user))->assertNotFound();
        $this->postJson('/api/v1/notifications/read-all', [], $this->as($this->user))->assertOk();

        $this->assertNull($foreign?->fresh()?->read_at);
    }

    public function test_endpoints_need_authentication(): void
    {
        $this->getJson('/api/v1/notifications')->assertUnauthorized();
        $this->postJson('/api/v1/devices', [])->assertUnauthorized();
    }

    public function test_register_device_token_and_push_reaches_it(): void
    {
        $id = (string) Str::uuid7();
        $this->register($this->user, $id, $this->token())->assertOk()->assertJsonPath('data.push_enabled', true)
            ->assertJsonMissingPath('data.fcm_token');

        $this->notify($this->user, 'Salom');

        $this->assertCount(1, $this->push->sent);
        $this->assertSame([$this->token()], $this->push->sent[0]['tokens']);
        $this->assertSame('reminder', $this->push->sent[0]['message']->data['type']);
        $this->assertSame('t1', $this->push->sent[0]['message']->data['task_id']);
        $this->assertNotNull(Notification::query()->first()?->sent_at);
    }

    public function test_a_token_moves_to_the_new_registration_and_never_reaches_the_old_owner(): void
    {
        $this->register($this->other, (string) Str::uuid7(), $this->token())->assertOk();
        $this->register($this->user, (string) Str::uuid7(), $this->token())->assertOk();

        $this->notify($this->other, 'Eski egasiga');

        $this->assertSame([], $this->push->sent);
        $this->assertSame(1, Device::query()->where('fcm_token', $this->token())->count());
    }

    public function test_someone_elses_device_id_cannot_be_taken_over(): void
    {
        $id = (string) Str::uuid7();
        $this->register($this->other, $id, $this->token('o'))->assertOk();

        $this->register($this->user, $id, $this->token('u'))->assertNotFound();
        $this->deleteJson("/api/v1/devices/{$id}", [], $this->as($this->user))->assertNotFound();
        $this->deleteJson('/api/v1/devices/garbage', [], $this->as($this->user))->assertNotFound();

        $this->assertSame($this->token('o'), Device::query()->find($id)?->fcm_token);
    }

    public function test_unregister_stops_push_and_validation_errors(): void
    {
        $id = (string) Str::uuid7();
        $this->register($this->user, $id, $this->token())->assertOk();
        $this->deleteJson("/api/v1/devices/{$id}", [], $this->as($this->user))->assertOk();
        $this->assertNull(Device::query()->find($id)?->fcm_token);

        $this->notify($this->user, 'Jim');
        $this->assertSame([], $this->push->sent);
        $this->assertNull(Notification::query()->first()?->sent_at); // kept in history, delivered nowhere

        $this->postJson('/api/v1/devices', ['id' => 'x', 'platform' => 'symbian'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['id', 'platform', 'fcm_token'], 'error.fields');
    }

    public function test_invalid_tokens_reported_by_the_provider_are_removed(): void
    {
        $this->register($this->user, (string) Str::uuid7(), $this->token('a'))->assertOk();
        $this->register($this->user, (string) Str::uuid7(), $this->token('b'))->assertOk();
        $this->push->invalid = [$this->token('a')];

        $this->notify($this->user, 'Salom');

        $this->assertSame([$this->token('b')], Device::query()->whereNotNull('fcm_token')->pluck('fcm_token')->all());
    }

    public function test_dedup_key_quiet_hours_and_disabled_notifications(): void
    {
        $this->register($this->user, (string) Str::uuid7(), $this->token())->assertOk();

        $this->assertNotNull($this->notify($this->user, 'Bir marta', 'event:1'));
        $this->assertNull($this->notify($this->user, 'Bir marta', 'event:1'));
        $this->assertCount(1, $this->push->sent);

        // 23:00 in Tashkent, quiet 22:00–07:00 → history only.
        $this->travelTo(now()->setTimezone('Asia/Tashkent')->setTime(23, 0)->utc());
        $this->patchJson('/api/v1/settings', ['quiet_hours_start' => '22:00', 'quiet_hours_end' => '07:00'], $this->as($this->user))->assertOk();
        $quiet = $this->notify($this->user, 'Tunda');
        $this->assertSame('in_app', $quiet?->channel);

        $this->patchJson('/api/v1/settings', ['quiet_hours_start' => null, 'quiet_hours_end' => null, 'notifications_enabled' => false], $this->as($this->user))->assertOk();
        $this->assertSame('in_app', $this->notify($this->user, 'O‘chirilgan')?->channel);

        $this->assertCount(1, $this->push->sent);
        $this->assertSame(3, $this->getJson('/api/v1/notifications', $this->as($this->user))->json('meta.unread_count'));
    }

    public function test_temporary_provider_failure_leaves_it_unsent(): void
    {
        $this->register($this->user, (string) Str::uuid7(), $this->token())->assertOk();
        $this->push->down = true;

        $notification = $this->notify($this->user, 'Salom');

        $this->assertNull($notification?->fresh()?->sent_at);
        $this->assertNotNull(Device::query()->first()?->fcm_token);
    }
}
