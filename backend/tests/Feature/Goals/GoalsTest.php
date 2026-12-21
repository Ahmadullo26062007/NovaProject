<?php

declare(strict_types=1);

namespace Tests\Feature\Goals;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class GoalsTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00');
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent', 'base_currency' => 'UZS']);
    }

    public function test_financial_goal_progress_and_pace(): void
    {
        $h = $this->as($this->user);
        $savings = $this->wallet($this->user, 0, 'UZS', ['type' => 'savings']);
        $card = $this->wallet($this->user, 20_000_000_00);

        $goal = $this->postJson('/api/v1/goals', [
            'title' => 'Noutbuk', 'type' => 'financial', 'target_amount' => '12000000', 'wallet_id' => $savings->id,
            'starts_on' => '2026-12-01', 'target_date' => '2027-06-01',
        ], $h)->assertCreated()
            ->assertJsonPath('data.progress_mode', 'amount')
            ->assertJsonPath('data.currency', 'UZS')
            ->assertJsonPath('data.progress.percent', 0)
            ->json('data');

        $this->postJson("/api/v1/goals/{$goal['id']}/contribute", ['from_wallet_id' => $card->id, 'amount' => '3000000'], $h)
            ->assertCreated()
            ->assertJsonPath('data.goal.current_amount', '3000000.00')
            ->assertJsonPath('data.goal.progress.percent', 25)
            ->assertJsonPath('data.transaction.type', 'transfer')
            ->assertJsonPath('data.transaction.goal_id', $goal['id']);

        // Money moved through the ledger.
        $this->assertSame(17_000_000_00, $this->balance($card));
        $this->assertSame(3_000_000_00, $this->balance($savings));
        $this->assertLedgerConsistent();

        // 162 days left → 6 months; 9 000 000 remaining → 1 500 000 / month; 25 % done after 20 of 182 days: on track.
        $this->getJson("/api/v1/goals/{$goal['id']}/progress", $h)
            ->assertOk()
            ->assertJsonPath('data.pace.days_left', 162)
            ->assertJsonPath('data.pace.required_per_month', '1500000.00')
            ->assertJsonPath('data.pace.on_track', true)
            ->assertJsonPath('data.pace.overdue', false)
            ->assertJsonPath('data.target_reached', false);

        // Deleting the transfer takes the money back out of the goal.
        $transfer = Transaction::query()->where('goal_id', $goal['id'])->firstOrFail();
        $this->deleteJson("/api/v1/transactions/{$transfer->id}", [], $h)->assertOk();
        $this->getJson("/api/v1/goals/{$goal['id']}", $h)->assertJsonPath('data.current_amount', '0.00');
    }

    public function test_contribute_rules(): void
    {
        $h = $this->as($this->user);
        $card = $this->wallet($this->user, 1_000_000_00);
        $usd = $this->wallet($this->user, 1_000_00, 'USD');
        $noWallet = Goal::factory()->for($this->user)->financial()->create();
        $manual = Goal::factory()->for($this->user)->create();
        $savings = $this->wallet($this->user);
        $goal = Goal::factory()->for($this->user)->financial()->create(['wallet_id' => $savings->id]);

        $this->postJson("/api/v1/goals/{$noWallet->id}/contribute", ['from_wallet_id' => $card->id, 'amount' => '10'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['wallet_id'], 'error.fields');
        $this->postJson("/api/v1/goals/{$manual->id}/contribute", ['from_wallet_id' => $card->id, 'amount' => '10'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['goal'], 'error.fields');
        $this->postJson("/api/v1/goals/{$goal->id}/contribute", ['from_wallet_id' => $usd->id, 'amount' => '10'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['from_wallet_id'], 'error.fields');
        $this->postJson("/api/v1/goals/{$goal->id}/contribute", ['from_wallet_id' => $card->id, 'amount' => 10], $h)->assertStatus(422);

        $this->assertSame(0, Transaction::query()->count());
    }

    public function test_free_plan_allows_three_active_goals(): void
    {
        $h = $this->as($this->user);
        foreach (range(1, 3) as $i) {
            $this->postJson('/api/v1/goals', ['title' => "Goal {$i}"], $h)->assertCreated();
        }

        $this->postJson('/api/v1/goals', ['title' => 'Fourth'], $h)
            ->assertForbidden()
            ->assertJsonPath('error.code', 'PLAN_LIMIT_REACHED')
            ->assertJsonPath('error.details', ['limit' => 'active_goals', 'allowed' => 3]);

        // Archiving frees a slot; re-activating is checked as well.
        $first = Goal::query()->where('title', 'Goal 1')->firstOrFail();
        $this->patchJson("/api/v1/goals/{$first->id}", ['status' => 'archived'], $h)->assertOk();
        $this->postJson('/api/v1/goals', ['title' => 'Fourth'], $h)->assertCreated();
        $this->patchJson("/api/v1/goals/{$first->id}", ['status' => 'active'], $h)->assertForbidden();

        Subscription::query()->forceCreate(['user_id' => $this->user->id, 'plan_code' => 'plus', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        $this->patchJson("/api/v1/goals/{$first->id}", ['status' => 'active'], $h)->assertOk();
        $this->assertSame(4, Goal::query()->where('status', 'active')->count());
    }

    public function test_milestones_progress_and_reorder(): void
    {
        $h = $this->as($this->user);
        $goal = $this->postJson('/api/v1/goals', ['title' => 'IELTS 7', 'type' => 'learning', 'progress_mode' => 'milestones'], $h)->json('data.id');

        $ids = [];
        foreach (['Grammar', 'Listening', 'Mock test', 'Exam'] as $title) {
            $ids[] = $this->postJson("/api/v1/goals/{$goal}/milestones", ['title' => $title], $h)->assertCreated()->json('data.id');
        }
        $this->patchJson("/api/v1/goals/{$goal}/milestones/{$ids[0]}", ['is_completed' => true], $h)
            ->assertOk()->assertJsonPath('data.is_completed', true)->assertJsonPath('data.completed_at', '2026-12-21T10:00:00Z');

        $this->getJson("/api/v1/goals/{$goal}", $h)
            ->assertJsonPath('data.progress.percent', 25)
            ->assertJsonPath('data.progress.milestones', ['total' => 4, 'completed' => 1])
            ->assertJsonPath('data.milestones.0.title', 'Grammar');

        $new = [$ids[3], $ids[2], $ids[1], $ids[0]];
        $this->putJson("/api/v1/goals/{$goal}/milestones/reorder", ['ids' => $new], $h)->assertOk()->assertJsonPath('data.0.title', 'Exam');
        $this->putJson("/api/v1/goals/{$goal}/milestones/reorder", ['ids' => [$ids[0], $ids[1]]], $h)->assertStatus(422);
        $this->putJson("/api/v1/goals/{$goal}/milestones/reorder", ['ids' => [$ids[0], $ids[0], $ids[1], $ids[2]]], $h)->assertStatus(422);

        $this->deleteJson("/api/v1/goals/{$goal}/milestones/{$ids[1]}", [], $h)->assertOk();
        $this->getJson("/api/v1/goals/{$goal}/progress", $h)->assertJsonPath('data.percent', 33);
    }

    public function test_linked_tasks_counts_manual_progress_and_delete_unlinks(): void
    {
        $h = $this->as($this->user);
        $goal = $this->postJson('/api/v1/goals', ['title' => 'Marafon', 'manual_progress' => 40, 'target_date' => '2027-01-31', 'starts_on' => '2026-11-01'], $h)
            ->assertJsonPath('data.progress.percent', 40)->json('data.id');
        $this->postJson('/api/v1/tasks', ['title' => 'Run 5k', 'goal_id' => $goal], $h);
        $done = $this->postJson('/api/v1/tasks', ['title' => 'Buy shoes', 'goal_id' => $goal], $h)->json('data.id');
        $this->postJson("/api/v1/tasks/{$done}/complete", [], $h);

        // 50 of 91 days elapsed (55 %), 40 % done → behind.
        $this->getJson("/api/v1/goals/{$goal}/progress", $h)
            ->assertJsonPath('data.tasks', ['total' => 2, 'completed' => 1])
            ->assertJsonPath('data.pace.on_track', false)
            ->assertJsonPath('data.pace.required_per_month', null);

        $this->patchJson("/api/v1/goals/{$goal}", ['manual_progress' => 101], $h)->assertStatus(422);
        $this->patchJson("/api/v1/goals/{$goal}", ['target_date' => '2026-10-01'], $h)->assertStatus(422);
        $this->patchJson("/api/v1/goals/{$goal}", ['status' => 'completed'], $h)
            ->assertJsonPath('data.progress.percent', 100)->assertJsonPath('data.progress.pace', null);

        $this->deleteJson("/api/v1/goals/{$goal}", [], $h)->assertOk();
        $this->assertSame(0, Task::query()->whereNotNull('goal_id')->count());
        $this->assertSame(2, Task::query()->count());
    }

    public function test_goal_validation_and_filters(): void
    {
        $h = $this->as($this->user);
        $usdWallet = $this->wallet($this->user, 0, 'USD');
        $this->postJson('/api/v1/goals', ['title' => 'x', 'progress_mode' => 'amount'], $h)->assertStatus(422)->assertJsonValidationErrors(['target_amount'], 'error.fields');
        $this->postJson('/api/v1/goals', ['title' => 'x', 'type' => 'financial', 'target_amount' => '100', 'wallet_id' => $usdWallet->id], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['wallet_id'], 'error.fields');
        $this->postJson('/api/v1/goals', ['title' => 'x', 'status' => 'completed'], $h)->assertStatus(422);
        $this->postJson('/api/v1/goals', ['title' => 'USD', 'type' => 'financial', 'target_amount' => '1500.50', 'currency' => 'USD', 'wallet_id' => $usdWallet->id], $h)
            ->assertCreated()->assertJsonPath('data.target_amount', '1500.50');
        $this->postJson('/api/v1/goals', ['title' => 'Learn', 'type' => 'learning'], $h)->assertCreated();

        $this->getJson('/api/v1/goals?filter[type]=financial', $h)->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/goals?filter[status]=active', $h)->assertJsonCount(2, 'data');
    }

    public function test_isolation_on_every_goal_endpoint(): void
    {
        $owner = User::factory()->create();
        $goal = Goal::factory()->for($owner)->financial()->create();
        $milestone = GoalMilestone::factory()->for($owner)->create(['goal_id' => $goal->id]);
        $mine = Goal::factory()->for($this->user)->create();
        $card = $this->wallet($this->user, 1_000_00);
        $h = $this->as($this->user);

        foreach ([['GET', "goals/{$goal->id}"], ['PATCH', "goals/{$goal->id}"], ['DELETE', "goals/{$goal->id}"],
            ['GET', "goals/{$goal->id}/progress"], ['POST', "goals/{$goal->id}/contribute"],
            ['GET', "goals/{$goal->id}/milestones"], ['POST', "goals/{$goal->id}/milestones"],
            ['PUT', "goals/{$goal->id}/milestones/reorder"],
            ['PATCH', "goals/{$goal->id}/milestones/{$milestone->id}"], ['DELETE', "goals/{$goal->id}/milestones/{$milestone->id}"],
            // Foreign milestone under my own goal.
            ['PATCH', "goals/{$mine->id}/milestones/{$milestone->id}"], ['DELETE', "goals/{$mine->id}/milestones/{$milestone->id}"]] as [$method, $uri]) {
            $this->json($method, "/api/v1/{$uri}", ['title' => 'x', 'amount' => '1', 'from_wallet_id' => $card->id, 'ids' => []], $h)
                ->assertNotFound()->assertJsonPath('error.code', 'NOT_FOUND');
        }

        $this->getJson('/api/v1/goals', $h)->assertJsonCount(1, 'data');
        $this->postJson('/api/v1/goals', ['id' => $goal->id, 'title' => 'steal'], $h)->assertStatus(409);
        $this->assertSame(1_000_00, $this->balance($card));
        $this->assertNotSoftDeleted('goal_milestones', ['id' => $milestone->id]);
    }
}
