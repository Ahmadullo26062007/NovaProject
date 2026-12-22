<?php

declare(strict_types=1);

namespace Tests\Feature\Sync;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Task;
use Illuminate\Support\Facades\DB;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

/**
 * ADR-004 known limitation: a row written by a transaction that commits late gets a smaller
 * revision than rows already served. The feed must wait for it instead of skipping it.
 * Needs two real connections, so it commits (and cleans up) instead of using RefreshDatabase.
 */
final class ChangeFeedConcurrencyTest extends TestCase
{
    use InteractsWithMoney;

    private ?User $user = null;

    protected function setUp(): void
    {
        parent::setUp();
        $this->artisan('migrate', ['--force' => true]);
        config(['database.connections.pgsql_side' => config('database.connections.pgsql')]);
        $this->user = User::factory()->create();
    }

    protected function tearDown(): void
    {
        DB::connection('pgsql_side')->rollBack();
        DB::purge('pgsql_side');
        if ($this->user !== null) {
            DB::table('personal_access_tokens')->where('tokenable_id', $this->user->id)->delete();
            $this->user->delete();
        }
        parent::tearDown();
    }

    public function test_a_slow_transaction_is_not_skipped_by_the_cursor(): void
    {
        assert($this->user !== null);
        $headers = $this->as($this->user);

        // A slow writer starts first (smaller xid) and has not committed yet…
        $side = DB::connection('pgsql_side');
        $side->beginTransaction();
        $slow = Task::factory()->for($this->user)->make(['title' => 'Sekin']);
        $slow->setConnection('pgsql_side')->save();

        // …while a fast one commits a later change.
        $fast = Task::factory()->for($this->user)->create(['title' => 'Tez']);

        $before = $this->getJson('/api/v1/sync/changes', $headers)->assertOk()->assertJsonPath('data.has_more', false);
        $this->assertSame([], $before->json('data.changes'), 'nothing may be served past an open transaction');

        $side->commit();

        $after = $this->getJson('/api/v1/sync/changes?since='.$before->json('data.next_since'), $headers)->assertOk();
        $this->assertSame([$slow->id, $fast->id], array_column($after->json('data.changes.tasks'), 'id'));
        $side->beginTransaction(); // balanced for tearDown
    }
}
