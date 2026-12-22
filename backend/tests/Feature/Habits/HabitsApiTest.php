<?php

declare(strict_types=1);

namespace Tests\Feature\Habits;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Push\PushSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Tests\Concerns\InteractsWithMoney;
use Tests\Feature\Notifications\RecordingPushSender;
use Tests\TestCase;

final class HabitsApiTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private User $other;

    protected function setUp(): void
    {
        parent::setUp();
        // 2026-12-23 09:00 in Tashkent (Wednesday).
        Carbon::setTestNow('2026-12-23 04:00:00');
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent']);
        $this->other = User::factory()->create();
        foreach ([$this->user, $this->other] as $u) {
            $this->plus($u);
        }
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function plus(User $user): void
    {
        Subscription::query()->forceCreate(['user_id' => $user->id, 'plan_code' => 'plus', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
    }

    public function test_create_log_and_streak_flow(): void
    {
        $id = (string) Str::uuid7();
        $this->postJson('/api/v1/habits', [
            'id' => $id, 'name' => 'Suv ichish', 'target_per_day' => 3, 'reminder_time' => '08:30', 'color' => '#06B6D4',
        ], $this->as($this->user))->assertCreated()
            ->assertJsonPath('data.id', $id)
            ->assertJsonPath('data.frequency', 'daily')
            ->assertJsonPath('data.weekdays', null)
            ->assertJsonPath('data.reminder_time', '08:30')
            ->assertJsonPath('data.today', ['date' => '2026-12-23', 'count' => 0, 'done' => false, 'scheduled' => true])
            ->assertJsonPath('data.current_streak', 0);

        // Same client id again: no second habit.
        $this->postJson('/api/v1/habits', ['id' => $id, 'name' => 'Suv ichish'], $this->as($this->user))->assertOk();

        // Back-filled yesterday, then today step by step (absolute counts → safe to repeat).
        $this->putJson("/api/v1/habits/{$id}/logs/2026-12-22", ['count' => 3], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.current_streak', 1);
        $this->putJson("/api/v1/habits/{$id}/logs/2026-12-23", ['count' => 2], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.today.count', 2)
            ->assertJsonPath('data.today.done', false)
            ->assertJsonPath('data.current_streak', 1);
        $this->putJson("/api/v1/habits/{$id}/logs/2026-12-23", ['count' => 3, 'note' => 'Zo‘r'], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.today.done', true)
            ->assertJsonPath('data.current_streak', 2)
            ->assertJsonPath('data.longest_streak', 2);
        $this->putJson("/api/v1/habits/{$id}/logs/2026-12-23", ['count' => 3], $this->as($this->user))->assertOk();
        $this->assertSame(2, HabitLog::query()->count());
        $this->assertDatabaseHas('habits', ['id' => $id, 'current_streak' => 2, 'longest_streak' => 2]);

        // Un-checking removes the day (tombstone) and re-checking restores the same row.
        $this->putJson("/api/v1/habits/{$id}/logs/2026-12-23", ['count' => 0], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.current_streak', 1);
        $this->assertSoftDeleted('habit_logs', ['habit_id' => $id, 'logged_on' => '2026-12-23']);
        $this->putJson("/api/v1/habits/{$id}/logs/2026-12-23", ['count' => 3], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.current_streak', 2);
        $this->assertSame(2, HabitLog::query()->withTrashed()->count());

        $this->getJson("/api/v1/habits/{$id}/logs", $this->as($this->user))->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.1.date', '2026-12-23')
            ->assertJsonPath('data.1.note', 'Zo‘r');
        $this->getJson("/api/v1/habits/{$id}", $this->as($this->user))->assertOk()
            ->assertJsonCount(35, 'data.days')
            ->assertJsonPath('data.completion_rate_30d', 100);
        $this->assertDatabaseHas('audit_logs', ['user_id' => $this->user->id, 'action' => 'habit.logged']);
    }

    public function test_dates_are_the_users_days_and_future_is_refused(): void
    {
        $habit = Habit::factory()->for($this->user)->create();
        // 23:30 in Tashkent is still the 23rd there, already the 24th nowhere else matters.
        Carbon::setTestNow('2026-12-23 18:30:00');
        $this->putJson("/api/v1/habits/{$habit->id}/logs/2026-12-24", ['count' => 1], $this->as($this->user))->assertStatus(422);
        Carbon::setTestNow('2026-12-23 19:30:00'); // 00:30 on the 24th in Tashkent
        $this->putJson("/api/v1/habits/{$habit->id}/logs/2026-12-24", ['count' => 1], $this->as($this->user))->assertOk()
            ->assertJsonPath('data.today.date', '2026-12-24');
        $this->putJson("/api/v1/habits/{$habit->id}/logs/2024-01-01", ['count' => 1], $this->as($this->user))->assertStatus(422);
        $this->putJson("/api/v1/habits/{$habit->id}/logs/23-12-2026", ['count' => 1], $this->as($this->user))->assertStatus(422);
    }

    public function test_weekly_habits_need_weekdays_and_list_reports_today(): void
    {
        $this->postJson('/api/v1/habits', ['name' => 'Sport', 'frequency' => 'weekly'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['weekdays'], 'error.fields');
        $this->postJson('/api/v1/habits', ['name' => 'Sport', 'frequency' => 'weekly', 'weekdays' => [5, 1, 1]], $this->as($this->user))
            ->assertStatus(422);
        $this->postJson('/api/v1/habits', ['name' => 'Sport', 'frequency' => 'weekly', 'weekdays' => ['5', 1]], $this->as($this->user))
            ->assertCreated()
            ->assertJsonPath('data.weekdays', [1, 5])
            ->assertJsonPath('data.today.scheduled', false); // Wednesday

        $archived = Habit::factory()->for($this->user)->create(['is_archived' => true]);
        Habit::factory()->for($this->other)->create();
        $this->getJson('/api/v1/habits', $this->as($this->user))->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('meta.plan_allows', true);
        $this->getJson('/api/v1/habits?filter[archived]=1', $this->as($this->user))->assertOk()
            ->assertJsonPath('data.0.id', $archived->id);
    }

    public function test_free_plan_can_read_and_delete_but_not_create_or_log(): void
    {
        $free = User::factory()->create();
        $old = Habit::factory()->for($free)->create(); // made while on Plus

        $this->postJson('/api/v1/habits', ['name' => 'Sport'], $this->as($free))
            ->assertStatus(426)->assertJsonPath('error.code', 'UPGRADE_REQUIRED')->assertJsonPath('error.details.feature', 'habits');
        $this->putJson("/api/v1/habits/{$old->id}/logs/2026-12-23", ['count' => 1], $this->as($free))->assertStatus(426);
        $this->patchJson("/api/v1/habits/{$old->id}", ['name' => 'X'], $this->as($free))->assertStatus(426);
        $this->getJson('/api/v1/habits', $this->as($free))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('meta.plan_allows', false);
        $this->getJson("/api/v1/habits/{$old->id}", $this->as($free))->assertOk();
        $this->deleteJson("/api/v1/habits/{$old->id}", [], $this->as($free))->assertOk();
    }

    public function test_update_revision_and_delete_with_logs(): void
    {
        $habit = Habit::factory()->for($this->user)->create();
        $this->putJson("/api/v1/habits/{$habit->id}/logs/2026-12-23", ['count' => 1], $this->as($this->user))->assertOk();
        $habit->refresh();

        $this->patchJson("/api/v1/habits/{$habit->id}", ['name' => 'Yangi', 'base_revision' => $habit->revision - 1], $this->as($this->user))
            ->assertStatus(409);
        $this->patchJson("/api/v1/habits/{$habit->id}", ['is_archived' => true, 'base_revision' => $habit->revision], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.is_archived', true);

        $this->deleteJson("/api/v1/habits/{$habit->id}", [], $this->as($this->user))->assertOk();
        $this->assertSoftDeleted('habits', ['id' => $habit->id]);
        $this->assertSoftDeleted('habit_logs', ['habit_id' => $habit->id]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'habit.deleted', 'subject_id' => $habit->id]);
    }

    public function test_isolation_every_endpoint_404s_on_foreign_habits(): void
    {
        $foreign = Habit::factory()->for($this->other)->create();
        $h = $this->as($this->user);

        $this->getJson("/api/v1/habits/{$foreign->id}", $h)->assertNotFound();
        $this->patchJson("/api/v1/habits/{$foreign->id}", ['name' => 'X'], $h)->assertNotFound();
        $this->deleteJson("/api/v1/habits/{$foreign->id}", [], $h)->assertNotFound();
        $this->getJson("/api/v1/habits/{$foreign->id}/logs", $h)->assertNotFound();
        $this->putJson("/api/v1/habits/{$foreign->id}/logs/2026-12-23", ['count' => 1], $h)->assertNotFound();
        $this->getJson('/api/v1/habits/not-a-uuid', $h)->assertNotFound();
        // Someone else's id as a client id is a conflict, never an overwrite.
        $this->postJson('/api/v1/habits', ['id' => $foreign->id, 'name' => 'X'], $h)->assertStatus(409);

        $this->assertSame(0, HabitLog::query()->count());
        $this->assertNull($foreign->fresh()?->deleted_at);
        $this->app['auth']->forgetGuards();
        $this->getJson('/api/v1/habits')->assertUnauthorized();
    }

    public function test_reminders_once_per_day_only_when_due_and_not_done(): void
    {
        $push = new RecordingPushSender;
        $this->app->instance(PushSender::class, $push);

        $due = Habit::factory()->for($this->user)->create(['name' => 'Kitob', 'reminder_time' => '08:55']);
        $done = Habit::factory()->for($this->user)->create(['reminder_time' => '08:55']);
        $this->putJson("/api/v1/habits/{$done->id}/logs/2026-12-23", ['count' => 1], $this->as($this->user))->assertOk();
        Habit::factory()->for($this->user)->create(['reminder_time' => '09:30']); // later today
        Habit::factory()->for($this->user)->create(['reminder_time' => '08:55', 'frequency' => 'weekly', 'weekdays' => [1]]); // not today
        Habit::factory()->for($this->user)->create(['reminder_time' => '08:55', 'is_archived' => true]);
        $free = User::factory()->create(['timezone' => 'Asia/Tashkent']);
        Habit::factory()->for($free)->create(['reminder_time' => '08:55']); // plan without habits

        $this->artisan('nova:habits:remind')->assertSuccessful();
        $this->artisan('nova:habits:remind')->assertSuccessful();

        $this->assertDatabaseCount('notifications', 1);
        $this->assertDatabaseHas('notifications', [
            'user_id' => $this->user->id, 'type' => 'habit_reminder', 'dedup_key' => "habit:{$due->id}:2026-12-23",
        ]);
    }

    public function test_dashboard_and_sync_feed_include_habits(): void
    {
        $habit = Habit::factory()->for($this->user)->create(['name' => 'Sport']);
        Habit::factory()->for($this->user)->create(['frequency' => 'weekly', 'weekdays' => [1]]);
        $this->putJson("/api/v1/habits/{$habit->id}/logs/2026-12-23", ['count' => 1], $this->as($this->user))->assertOk();

        $this->getJson('/api/v1/dashboard', $this->as($this->user))->assertOk()
            ->assertJsonPath('data.habits.total', 2)
            ->assertJsonPath('data.habits.scheduled_today', 1)
            ->assertJsonPath('data.habits.done_today', 1)
            ->assertJsonPath('data.habits.best_streak', 1)
            ->assertJsonPath('data.habits.items.0.name', 'Sport');

        $this->getJson('/api/v1/sync/changes', $this->as($this->user))->assertOk()
            ->assertJsonCount(2, 'data.changes.habits')
            ->assertJsonPath('data.changes.habit_logs.0.habit_id', $habit->id);

        $free = User::factory()->create();
        $this->getJson('/api/v1/dashboard', $this->as($free))->assertOk()->assertJsonPath('data.habits', null);
    }
}
