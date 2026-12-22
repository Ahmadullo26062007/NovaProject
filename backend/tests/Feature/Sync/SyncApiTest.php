<?php

declare(strict_types=1);

namespace Tests\Feature\Sync;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class SyncApiTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private User $other;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent']);
        $this->other = User::factory()->create();
    }

    public function test_change_feed_pages_through_own_records_with_tombstones(): void
    {
        $wallet = $this->wallet($this->user, 500_000_00);
        $this->wallet($this->other, 1_00); // never visible
        $task = Task::factory()->for($this->user)->create(['title' => 'Kitob']);
        $gone = Task::factory()->for($this->user)->create(['title' => 'Eski']);
        $gone->delete();

        $first = $this->getJson('/api/v1/sync/changes?limit=1', $this->as($this->user))->assertOk()
            ->assertJsonPath('data.has_more', true)
            ->assertJsonPath('data.changes.wallets.0.id', $wallet->id)
            ->assertJsonPath('data.changes.wallets.0.balance', '500000.00');
        $this->assertCount(1, $first->json('data.changes.wallets'));

        $rest = $this->getJson('/api/v1/sync/changes?since='.$first->json('data.next_since'), $this->as($this->user))->assertOk()
            ->assertJsonPath('data.has_more', false)
            ->assertJsonPath('data.changes.tasks.0.id', $task->id)
            ->assertJsonPath('data.deleted.tasks.0', $gone->id);
        $this->assertArrayNotHasKey('wallets', $rest->json('data.changes'));

        // Nothing new → same cursor back, empty lists.
        $this->getJson('/api/v1/sync/changes?since='.$rest->json('data.next_since'), $this->as($this->user))->assertOk()
            ->assertJsonPath('data.next_since', $rest->json('data.next_since'))
            ->assertJsonPath('data.changes', []);

        // A later edit shows up again after the cursor.
        $task->update(['title' => 'Kitob o‘qish']);
        $this->getJson('/api/v1/sync/changes?since='.$rest->json('data.next_since'), $this->as($this->user))->assertOk()
            ->assertJsonPath('data.changes.tasks.0.title', 'Kitob o‘qish');

        $this->getJson('/api/v1/sync/changes?since=abc', $this->as($this->user))->assertStatus(422);
        $this->app['auth']->forgetGuards();
        $this->getJson('/api/v1/sync/changes')->assertUnauthorized();
    }

    public function test_offline_create_is_applied_once_even_when_pushed_again(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $category = $this->category($this->user);
        $mutation = $this->createTransaction($wallet, $category->id, '25000');

        $this->push([$mutation])->assertOk()
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.0.record.id', $mutation['record_id'])
            ->assertJsonPath('data.results.0.record.amount', '25000.00');

        // The network dropped the answer: the whole batch is sent again.
        $this->push([$mutation])->assertOk()
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.0.replayed', true);

        // A new mutation for the same record (e.g. outbox rebuilt) is a duplicate, not a second expense.
        $this->push([['id' => (string) Str::uuid7()] + $mutation])->assertOk()
            ->assertJsonPath('data.results.0.status', 'duplicate')
            ->assertJsonPath('data.results.0.record.id', $mutation['record_id']);

        $this->assertSame(1, Transaction::query()->count());
        $this->assertSame(1_000_000_00 - 25_000_00, $this->balance($wallet));
        $this->assertLedgerConsistent();
    }

    public function test_mutations_run_in_order_through_the_rest_rules(): void
    {
        $wallet = $this->wallet($this->user, 100_000_00);
        $create = $this->createTransaction($wallet, null, '1000');
        $update = $this->mutation('transactions', 'update', $create['record_id'], ['amount' => '3000']);
        $invalid = $this->mutation('transactions', 'update', $create['record_id'], ['amount' => '-5']);
        $delete = $this->mutation('transactions', 'delete', $create['record_id']);

        $this->push([$create, $update, $invalid, $delete])->assertOk()
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.1.status', 'applied')
            ->assertJsonPath('data.results.1.record.amount', '3000.00')
            ->assertJsonPath('data.results.2.status', 'rejected')
            ->assertJsonPath('data.results.2.error.code', 'VALIDATION_FAILED')
            ->assertJsonStructure(['data' => ['results' => [2 => ['error' => ['fields' => ['amount']]]]]])
            ->assertJsonPath('data.results.3.status', 'applied');

        $this->assertSoftDeleted('transactions', ['id' => $create['record_id']]);
        $this->assertSame(100_000_00, $this->balance($wallet));

        // A rejection is remembered too: the replay gives the same answer.
        $this->push([$invalid])->assertJsonPath('data.results.0.status', 'rejected')->assertJsonPath('data.results.0.replayed', true);
        // Deleting twice is harmless.
        $this->push([$this->mutation('transactions', 'delete', $create['record_id'])])->assertJsonPath('data.results.0.status', 'duplicate');
        $this->assertDatabaseHas('audit_logs', ['user_id' => $this->user->id, 'action' => 'transaction.deleted']);
    }

    public function test_money_edit_of_a_field_changed_on_the_server_is_a_conflict(): void
    {
        $wallet = $this->wallet($this->user, 100_000_00);
        $this->push([$this->createTransaction($wallet, null, '1000', $id = (string) Str::uuid7(), 'Non')]);
        $base = Transaction::query()->findOrFail($id);

        // Edited online on another device: amount 1000 → 2000.
        $this->patchJson("/api/v1/transactions/{$id}", ['amount' => '2000'], $this->as($this->user))->assertOk();

        // Offline edit of the same field from the old version: server wins, both versions returned.
        $this->push([$this->mutation('transactions', 'update', $id, ['amount' => '1500'], $base->revision, ['amount' => '1000.00'])])
            ->assertJsonPath('data.results.0.status', 'conflict')
            ->assertJsonPath('data.results.0.fields', ['amount'])
            ->assertJsonPath('data.results.0.server_record.amount', '2000.00');
        $this->assertSame(100_000_00 - 2_000_00, $this->balance($wallet));

        // A different field merges cleanly, even when the client sends its whole form
        // (the unchanged amount must not overwrite the server's newer one).
        $this->push([$this->mutation('transactions', 'update', $id, ['amount' => '1000', 'note' => 'Non va sut'], $base->revision, ['amount' => '1000.00', 'note' => 'Non'])])
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.0.record.note', 'Non va sut')
            ->assertJsonPath('data.results.0.record.amount', '2000.00');
    }

    public function test_planner_uses_last_write_wins_and_keeps_completed_tasks_closed(): void
    {
        $task = Task::factory()->for($this->user)->create(['title' => 'Hisobot', 'priority' => 'low']);
        $base = $task->revision;
        $this->postJson("/api/v1/tasks/{$task->id}/complete", [], $this->as($this->user))->assertOk();

        // Edited offline an hour ago (before it was completed): the stale status is dropped, the rest applies.
        $this->push([$this->mutation('tasks', 'update', $task->id, ['status' => 'cancelled', 'priority' => 'high'], $base,
            ['status' => 'pending', 'priority' => 'low'], now()->subHour()->toIso8601String())])
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.0.discarded', ['status'])
            ->assertJsonPath('data.results.0.record.status', 'completed')
            ->assertJsonPath('data.results.0.record.priority', 'high');

        // A newer edit wins.
        $fresh = $task->fresh();
        $this->assertNotNull($fresh);
        $this->patchJson("/api/v1/tasks/{$task->id}", ['title' => 'Hisobot (server)'], $this->as($this->user))->assertOk();
        $this->push([$this->mutation('tasks', 'update', $task->id, ['title' => 'Hisobot (telefon)'], $fresh->revision,
            ['title' => 'Hisobot'], now()->addMinute()->toIso8601String())])
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.0.record.title', 'Hisobot (telefon)');
    }

    public function test_editing_a_deleted_record_is_a_conflict_and_delete_beats_edits(): void
    {
        $task = Task::factory()->for($this->user)->create();
        $other = Task::factory()->for($this->user)->create();
        $revision = $other->revision;
        $task->delete();
        $other->update(['title' => 'Serverda o‘zgardi']);

        $this->push([
            $this->mutation('tasks', 'update', $task->id, ['title' => 'Yangi'], 1),
            $this->mutation('tasks', 'delete', $other->id, [], $revision),
        ])
            ->assertJsonPath('data.results.0.status', 'conflict')
            ->assertJsonPath('data.results.0.reason', 'deleted')
            ->assertJsonPath('data.results.1.status', 'applied');
        $this->assertSoftDeleted('tasks', ['id' => $other->id]);
    }

    public function test_isolation_foreign_ids_and_read_only_entities_are_rejected(): void
    {
        $foreign = $this->wallet($this->other, 50_000_00);
        $foreignTx = Transaction::factory()->for($this->other)->create(['wallet_id' => $foreign->id, 'currency' => 'UZS']);
        $mine = $this->wallet($this->user);

        $this->push([
            // Reusing someone else's id never reveals or touches their record.
            $this->createTransaction($mine, null, '10', $foreignTx->id),
            $this->mutation('transactions', 'update', $foreignTx->id, ['amount' => '1']),
            $this->mutation('transactions', 'delete', $foreignTx->id),
            // Referencing their wallet from my record fails validation like the REST API.
            $this->createTransaction($foreign, null, '10'),
            // Balances are never synced from the client.
            $this->mutation('wallets', 'update', $mine->id, ['initial_balance' => '999999']),
        ])->assertOk()
            ->assertJsonPath('data.results.0.status', 'rejected')
            ->assertJsonPath('data.results.0.error.code', 'ID_CONFLICT')
            ->assertJsonPath('data.results.1.error.code', 'ID_CONFLICT')
            ->assertJsonPath('data.results.2.error.code', 'ID_CONFLICT')
            ->assertJsonPath('data.results.3.status', 'rejected')
            ->assertJsonPath('data.results.4.error.code', 'ENTITY_READ_ONLY')
            ->assertJsonMissing(['amount' => '50000.00']);

        $this->assertNull($foreignTx->fresh()?->deleted_at);
        $this->assertSame(50_000_00, $this->balance($foreign));
        $this->assertSame(0, $this->balance($mine));

        // Mutation ids are per user: the other user can use the same id independently.
        $shared = $this->mutation('tasks', 'create', (string) Str::uuid7(), ['title' => 'A']);
        $this->push([$shared])->assertJsonPath('data.results.0.status', 'applied');
        $this->push([['record_id' => (string) Str::uuid7()] + $shared], $this->other)->assertJsonPath('data.results.0.status', 'applied');
        $this->assertSame(1, Task::query()->ownedBy($this->other)->count());
    }

    public function test_offline_habit_check_ins_set_the_day_count_and_replay_safely(): void
    {
        Subscription::query()->forceCreate(['user_id' => $this->user->id, 'plan_code' => 'plus', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        $habit = Habit::factory()->for($this->user)->create(['target_per_day' => 2]);
        $today = now('Asia/Tashkent')->toDateString();
        $yesterday = now('Asia/Tashkent')->subDay()->toDateString();

        $first = $this->mutation('habit_logs', 'update', $habit->id, ['date' => $today, 'count' => 1]);
        $this->push([
            $first,
            $this->mutation('habit_logs', 'update', $habit->id, ['date' => $today, 'count' => 2]),
            $this->mutation('habit_logs', 'update', $habit->id, ['date' => $yesterday, 'count' => 2]),
        ])->assertOk()
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.1.status', 'applied')
            ->assertJsonPath('data.results.1.record.habit_id', $habit->id)
            ->assertJsonPath('data.results.1.record.date', $today)
            ->assertJsonPath('data.results.1.record.count', 2)
            ->assertJsonPath('data.results.2.record.date', $yesterday);

        // A resent mutation is answered from the log, not applied again over the newer count.
        $this->push([$first])->assertJsonPath('data.results.0.replayed', true);
        $this->assertSame(2, HabitLog::query()->where('habit_id', $habit->id)->whereDate('logged_on', $today)->value('count'));
        $this->assertSame(2, $habit->fresh()?->current_streak);

        // 0 removes the day; the change feed then reports it as deleted.
        $this->push([$this->mutation('habit_logs', 'update', $habit->id, ['date' => $yesterday, 'count' => 0])])
            ->assertJsonPath('data.results.0.status', 'applied')
            ->assertJsonPath('data.results.0.record', null);
        $this->assertSame(1, HabitLog::query()->where('habit_id', $habit->id)->count());

        // Out-of-range day and bad input are rejected like the REST endpoint does.
        $this->push([
            $this->mutation('habit_logs', 'update', $habit->id, ['date' => now('Asia/Tashkent')->addDays(2)->toDateString(), 'count' => 1]),
            $this->mutation('habit_logs', 'update', $habit->id, ['date' => 'kecha', 'count' => 1]),
            $this->mutation('habit_logs', 'update', $habit->id, ['date' => $today, 'count' => -1]),
            $this->mutation('habit_logs', 'create', $habit->id, ['date' => $today, 'count' => 1]),
        ])
            ->assertJsonPath('data.results.0.status', 'rejected')
            ->assertJsonPath('data.results.0.error.code', 'VALIDATION_FAILED')
            ->assertJsonPath('data.results.1.error.code', 'INVALID_DATE')
            ->assertJsonPath('data.results.2.error.code', 'VALIDATION_FAILED')
            ->assertJsonPath('data.results.3.error.code', 'ENTITY_READ_ONLY');

        // A habit deleted on another device: the check-in is a conflict, nothing is written.
        $habit->delete();
        $this->push([$this->mutation('habit_logs', 'update', $habit->id, ['date' => $today, 'count' => 1])])
            ->assertJsonPath('data.results.0.status', 'conflict')
            ->assertJsonPath('data.results.0.reason', 'deleted');
    }

    public function test_offline_habit_check_ins_respect_isolation_and_plan(): void
    {
        $foreign = Habit::factory()->for($this->other)->create();
        Subscription::query()->forceCreate(['user_id' => $this->other->id, 'plan_code' => 'plus', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        $mine = Habit::factory()->for($this->user)->create(); // user is on Free
        $today = now('Asia/Tashkent')->toDateString();

        $this->push([
            $this->mutation('habit_logs', 'update', $foreign->id, ['date' => $today, 'count' => 1]),
            $this->mutation('habit_logs', 'update', (string) Str::uuid7(), ['date' => $today, 'count' => 1]),
            $this->mutation('habit_logs', 'update', $mine->id, ['date' => $today, 'count' => 1]),
        ])->assertOk()
            ->assertJsonPath('data.results.0.error.code', 'NOT_FOUND')
            ->assertJsonPath('data.results.1.error.code', 'NOT_FOUND')
            ->assertJsonPath('data.results.2.status', 'rejected')
            ->assertJsonPath('data.results.2.error.code', 'UPGRADE_REQUIRED');

        $this->assertSame(0, HabitLog::query()->withoutGlobalScopes()->count());
    }

    public function test_batch_validation(): void
    {
        $many = array_map(fn () => $this->mutation('tasks', 'create', (string) Str::uuid7(), ['title' => 'x']), range(1, 101));
        $this->push($many)->assertStatus(422);
        $dup = $this->mutation('tasks', 'create', (string) Str::uuid7(), ['title' => 'x']);
        $this->push([$dup, $dup])->assertStatus(422);
        $this->push([$this->mutation('notes', 'create', (string) Str::uuid7(), [])])->assertStatus(422);
        $this->app['auth']->forgetGuards();
        $this->postJson('/api/v1/sync/push', ['mutations' => [$dup]])->assertUnauthorized();
    }

    /**
     * @param  list<array<string, mixed>>  $mutations
     */
    private function push(array $mutations, ?User $as = null): TestResponse
    {
        return $this->postJson('/api/v1/sync/push', ['mutations' => $mutations], $this->as($as ?? $this->user));
    }

    /**
     * @param  array<string, mixed>  $data
     * @param  array<string, mixed>|null  $base
     * @return array<string, mixed>
     */
    private function mutation(string $entity, string $op, string $recordId, array $data = [], ?int $baseRevision = null, ?array $base = null, ?string $clientUpdatedAt = null): array
    {
        return array_filter([
            'id' => (string) Str::uuid7(),
            'entity' => $entity,
            'op' => $op,
            'record_id' => $recordId,
            'base_revision' => $baseRevision,
            'data' => $data,
            'base' => $base,
            'client_updated_at' => $clientUpdatedAt,
        ], fn ($v) => $v !== null);
    }

    /**
     * @return array<string, mixed>
     */
    private function createTransaction(Wallet $wallet, ?string $categoryId, string $amount, ?string $id = null, ?string $note = null): array
    {
        return $this->mutation('transactions', 'create', $id ?? (string) Str::uuid7(), array_filter([
            'type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $categoryId, 'amount' => $amount, 'note' => $note,
        ], fn ($v) => $v !== null));
    }
}
