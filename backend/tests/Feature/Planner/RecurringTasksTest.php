<?php

declare(strict_types=1);

namespace Tests\Feature\Planner;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class RecurringTasksTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00'); // Monday
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent']);
    }

    /**
     * @return list<string>
     */
    private function liveDates(string $masterId): array
    {
        return Task::query()->where(fn ($q) => $q->whereKey($masterId)->orWhere('recurrence_parent_id', $masterId))
            ->where('status', '<>', 'cancelled')
            ->orderBy('scheduled_for')->pluck('scheduled_for')->map(fn ($d) => $d->toDateString())->all();
    }

    public function test_series_is_materialized_within_horizon_exactly_once(): void
    {
        $h = $this->as($this->user);
        $master = $this->postJson('/api/v1/tasks', [
            'title' => 'Sport', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'freq=weekly;byday=we,mo',
            'due_at' => '2026-12-21T19:00:00+05:00', 'all_day' => false,
        ], $h)->assertCreated()
            ->assertJsonPath('data.recurrence_rule', 'FREQ=WEEKLY;BYDAY=MO,WE')
            ->assertJsonPath('data.is_recurring', true)
            ->json('data');

        $dates = $this->liveDates($master['id']);
        $this->assertSame(['2026-12-21', '2026-12-23', '2026-12-28', '2026-12-30'], array_slice($dates, 0, 4));
        $this->assertLessThanOrEqual('2027-02-19', end($dates)); // 60-day horizon
        $count = count($dates);

        // Same local time on every occurrence; occurrences are ordinary tasks.
        $occurrence = Task::query()->where('recurrence_parent_id', $master['id'])->where('scheduled_for', '2026-12-23')->firstOrFail();
        $this->assertSame('2026-12-23T14:00:00Z', $occurrence->due_at?->toIso8601ZuluString());
        $this->assertSame('recurring', $occurrence->source);

        $this->artisan('nova:tasks:materialize')->assertSuccessful();
        $this->assertCount($count, $this->liveDates($master['id']));

        // A week later the window moves on.
        Carbon::setTestNow('2026-12-28 10:00:00');
        $this->artisan('nova:tasks:materialize')->assertSuccessful();
        $this->assertCount($count + 2, $this->liveDates($master['id']));
    }

    public function test_rule_requires_date_and_must_be_valid(): void
    {
        $h = $this->as($this->user);
        $this->postJson('/api/v1/tasks', ['title' => 'x', 'recurrence_rule' => 'FREQ=DAILY'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['scheduled_for'], 'error.fields');
        $this->postJson('/api/v1/tasks', ['title' => 'x', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'FREQ=YEARLY'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['recurrence_rule'], 'error.fields');
        $this->postJson('/api/v1/tasks', ['title' => 'x', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'FREQ=DAILY;COUNT=3'], $h)->assertCreated();
        $this->assertSame(3, Task::query()->count());
    }

    public function test_single_occurrence_delete_and_complete_leave_the_rest(): void
    {
        $h = $this->as($this->user);
        $master = $this->postJson('/api/v1/tasks', ['title' => 'Vitamin', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'FREQ=DAILY;COUNT=5'], $h)->json('data.id');
        $tue = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-22')->firstOrFail();
        $wed = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-23')->firstOrFail();

        $this->deleteJson("/api/v1/tasks/{$tue->id}", [], $h)->assertOk();
        $this->postJson("/api/v1/tasks/{$wed->id}/complete", [], $h)->assertOk();
        $this->patchJson("/api/v1/tasks/{$wed->id}", ['recurrence_rule' => 'FREQ=WEEKLY'], $h)->assertStatus(422);

        $this->artisan('nova:tasks:materialize');
        $this->assertSame(['2026-12-21', '2026-12-23', '2026-12-24', '2026-12-25'], $this->liveDates($master));
        $this->assertSame('cancelled', $tue->fresh()?->status, 'A removed day stays as an exception and is not recreated.');
    }

    public function test_series_edit_from_an_occurrence_updates_future_unfinished_ones(): void
    {
        $h = $this->as($this->user);
        $master = $this->postJson('/api/v1/tasks', ['title' => 'Kitob', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'FREQ=DAILY;COUNT=4'], $h)->json('data.id');
        $done = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-22')->firstOrFail();
        $this->postJson("/api/v1/tasks/{$done->id}/complete", [], $h);
        $third = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-23')->firstOrFail();

        $this->patchJson("/api/v1/tasks/{$third->id}?scope=series", ['title' => 'Kitob o‘qish', 'priority' => 'high', 'scope' => 'series'], $h)->assertOk();

        $this->assertSame('Kitob', $done->fresh()?->title, 'Completed history is not rewritten.');
        $this->assertSame(['Kitob o‘qish', 'Kitob', 'Kitob o‘qish', 'Kitob o‘qish'],
            Task::query()->where(fn ($q) => $q->whereKey($master)->orWhere('recurrence_parent_id', $master))->orderBy('scheduled_for')->pluck('title')->all());
    }

    public function test_changing_the_rule_regenerates_future_occurrences(): void
    {
        $h = $this->as($this->user);
        $master = $this->postJson('/api/v1/tasks', ['title' => 'Ingliz', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'FREQ=DAILY;COUNT=5'], $h)->json('data.id');
        $future = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-24')->firstOrFail();
        $reminder = Reminder::factory()->for($this->user)->create(['remindable_type' => 'task', 'remindable_id' => $future->id]);

        $this->patchJson("/api/v1/tasks/{$master}", ['recurrence_rule' => 'FREQ=WEEKLY;BYDAY=MO,TH;COUNT=4'], $h)->assertOk();

        $this->assertSame(['2026-12-21', '2026-12-24', '2026-12-28', '2026-12-31'], $this->liveDates($master));
        $this->assertSoftDeleted('tasks', ['id' => $future->id]);
        $this->assertSame('cancelled', $reminder->fresh()?->status);
    }

    public function test_deleting_the_series_keeps_completed_history(): void
    {
        $h = $this->as($this->user);
        $master = $this->postJson('/api/v1/tasks', ['title' => 'Yugurish', 'scheduled_for' => '2026-12-21', 'recurrence_rule' => 'FREQ=DAILY;COUNT=4'], $h)->json('data.id');
        $done = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-22')->firstOrFail();
        $this->postJson("/api/v1/tasks/{$done->id}/complete", [], $h);
        $other = Task::query()->where('recurrence_parent_id', $master)->where('scheduled_for', '2026-12-24')->firstOrFail();

        $this->deleteJson("/api/v1/tasks/{$other->id}?scope=series", [], $h)->assertOk();

        $this->assertSame([$done->id], Task::query()->pluck('id')->all());
        $this->artisan('nova:tasks:materialize');
        $this->assertSame(1, Task::query()->count(), 'A deleted series is not extended.');
    }
}
