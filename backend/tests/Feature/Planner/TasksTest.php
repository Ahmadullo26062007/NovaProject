<?php

declare(strict_types=1);

namespace Tests\Feature\Planner;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class TasksTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00'); // Monday, 15:00 in Tashkent
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent']);
    }

    public function test_create_update_complete_reopen_delete(): void
    {
        $goal = Goal::factory()->for($this->user)->create();
        $h = $this->as($this->user);

        $task = $this->postJson('/api/v1/tasks', [
            'title' => 'Internet to‘lovi', 'priority' => 'high', 'scheduled_for' => '2026-12-22',
            'due_at' => '2026-12-22T18:00:00+05:00', 'all_day' => false, 'goal_id' => $goal->id,
        ], $h)->assertCreated()
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.due_at', '2026-12-22T13:00:00Z')
            ->assertJsonPath('data.is_recurring', false)
            ->json('data');

        $this->postJson('/api/v1/tasks', ['title' => 'x', 'status' => 'completed'], $h)->assertStatus(422);
        $this->postJson('/api/v1/tasks', ['title' => 'x', 'priority' => 'critical'], $h)->assertStatus(422);

        $this->patchJson("/api/v1/tasks/{$task['id']}", ['title' => 'Internet', 'status' => 'in_progress'], $h)
            ->assertOk()->assertJsonPath('data.title', 'Internet')->assertJsonPath('data.status', 'in_progress');

        $this->postJson("/api/v1/tasks/{$task['id']}/complete", [], $h)
            ->assertOk()->assertJsonPath('data.status', 'completed')->assertJsonPath('data.completed_at', '2026-12-21T10:00:00Z');
        $this->postJson("/api/v1/tasks/{$task['id']}/complete", [], $h)->assertOk(); // idempotent
        $this->postJson("/api/v1/tasks/{$task['id']}/reopen", [], $h)
            ->assertOk()->assertJsonPath('data.status', 'pending')->assertJsonPath('data.completed_at', null);

        $this->deleteJson("/api/v1/tasks/{$task['id']}", [], $h)->assertOk();
        $this->assertSoftDeleted('tasks', ['id' => $task['id']]);
    }

    public function test_client_id_idempotency_and_revision_conflict(): void
    {
        $h = $this->as($this->user);
        $id = (string) Str::uuid7();

        $created = $this->postJson('/api/v1/tasks', ['id' => $id, 'title' => 'Offline'], $h)->assertCreated()->json('data');
        $this->postJson('/api/v1/tasks', ['id' => $id, 'title' => 'Offline again'], $h)->assertOk()->assertJsonPath('data.title', 'Offline');
        $this->assertSame(1, Task::query()->count());

        $this->patchJson("/api/v1/tasks/{$id}", ['title' => 'A', 'base_revision' => $created['revision']], $h)->assertOk();
        $this->patchJson("/api/v1/tasks/{$id}", ['title' => 'B', 'base_revision' => $created['revision']], $h)
            ->assertStatus(409)->assertJsonPath('error.details.server_record.title', 'A');
    }

    public function test_filters(): void
    {
        $h = $this->as($this->user);
        $goal = Goal::factory()->for($this->user)->create();
        $this->postJson('/api/v1/tasks', ['title' => 'A', 'scheduled_for' => '2026-12-21', 'priority' => 'urgent'], $h);
        $this->postJson('/api/v1/tasks', ['title' => 'B', 'scheduled_for' => '2026-12-22', 'goal_id' => $goal->id], $h);
        // Deadline only: 23:30 Tashkent on the 22nd is still the 22nd for the user (18:30 UTC).
        $this->postJson('/api/v1/tasks', ['title' => 'C', 'due_at' => '2026-12-22T23:30:00+05:00'], $h);
        $this->postJson('/api/v1/tasks', ['title' => 'D'], $h);

        $this->getJson('/api/v1/tasks?filter[date]=2026-12-22', $h)->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/tasks?filter[from]=2026-12-21&filter[to]=2026-12-22', $h)->assertJsonCount(3, 'data');
        $this->getJson('/api/v1/tasks?filter[priority]=urgent', $h)->assertJsonCount(1, 'data')->assertJsonPath('data.0.title', 'A');
        $this->getJson("/api/v1/tasks?filter[goal_id]={$goal->id}", $h)->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/tasks?per_page=3', $h)->assertJsonCount(3, 'data')->assertJsonPath('meta.pagination.has_more', true);
    }

    public function test_reminders_follow_their_task(): void
    {
        $h = $this->as($this->user);
        $task = $this->postJson('/api/v1/tasks', ['title' => 'Doctor', 'scheduled_for' => '2026-12-23'], $h)->json('data.id');

        $reminder = $this->postJson('/api/v1/reminders', [
            'title' => 'Doctor', 'remind_at' => '2026-12-23T09:00:00+05:00', 'remindable_type' => 'task', 'remindable_id' => $task,
        ], $h)->assertCreated()->assertJsonPath('data.status', 'scheduled')->assertJsonPath('data.remind_at', '2026-12-23T04:00:00Z')->json('data.id');

        $this->postJson('/api/v1/reminders', ['title' => 'Past', 'remind_at' => '2026-12-20T09:00:00+05:00'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['remind_at'], 'error.fields');
        $this->postJson('/api/v1/reminders', ['title' => 'x', 'remind_at' => '2026-12-23T09:00:00+05:00', 'remindable_type' => 'task', 'remindable_id' => (string) Str::uuid7()], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['remindable_id'], 'error.fields');

        $this->postJson("/api/v1/tasks/{$task}/complete", [], $h)->assertOk();
        $this->assertSame('cancelled', Reminder::query()->find($reminder)?->status);

        // Moving it re-schedules it.
        $this->patchJson("/api/v1/reminders/{$reminder}", ['remind_at' => '2026-12-24T09:00:00+05:00'], $h)->assertOk()->assertJsonPath('data.status', 'scheduled');
        $this->getJson("/api/v1/reminders?filter[task_id]={$task}", $h)->assertJsonCount(1, 'data');
        $this->deleteJson("/api/v1/reminders/{$reminder}", [], $h)->assertOk();
    }

    public function test_isolation_on_every_planner_endpoint(): void
    {
        $owner = User::factory()->create();
        $task = Task::factory()->for($owner)->create();
        $reminder = Reminder::factory()->for($owner)->create();
        $foreignGoal = Goal::factory()->for($owner)->create();
        $h = $this->as($this->user);

        foreach ([['GET', "tasks/{$task->id}"], ['PATCH', "tasks/{$task->id}"], ['DELETE', "tasks/{$task->id}"],
            ['POST', "tasks/{$task->id}/complete"], ['POST', "tasks/{$task->id}/reopen"],
            ['PATCH', "reminders/{$reminder->id}"], ['DELETE', "reminders/{$reminder->id}"]] as [$method, $uri]) {
            $this->json($method, "/api/v1/{$uri}", ['title' => 'x'], $h)->assertNotFound()->assertJsonPath('error.code', 'NOT_FOUND');
        }

        $this->getJson('/api/v1/tasks', $h)->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/reminders', $h)->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/planner/day?date='.$task->scheduled_for?->toDateString(), $h)->assertJsonCount(0, 'data.tasks');

        $this->postJson('/api/v1/tasks', ['title' => 'x', 'goal_id' => $foreignGoal->id], $h)->assertStatus(422)->assertJsonValidationErrors(['goal_id'], 'error.fields');
        $this->postJson('/api/v1/reminders', ['title' => 'x', 'remind_at' => '2027-01-01T09:00:00Z', 'remindable_type' => 'task', 'remindable_id' => $task->id], $h)->assertStatus(422);
        $this->postJson('/api/v1/tasks', ['id' => $task->id, 'title' => 'steal'], $h)->assertStatus(409);

        $this->assertSame('pending', $task->fresh()?->status);
    }
}
