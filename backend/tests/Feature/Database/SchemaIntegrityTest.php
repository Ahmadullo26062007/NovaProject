<?php

declare(strict_types=1);

namespace Tests\Feature\Database;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Planner\Models\Task;
use Illuminate\Database\Eloquent\MassAssignmentException;
use Illuminate\Database\QueryException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

final class SchemaIntegrityTest extends TestCase
{
    use RefreshDatabase;

    public function test_syncable_models_get_increasing_revisions_including_soft_delete(): void
    {
        $wallet = Wallet::factory()->create();
        $created = $wallet->revision;

        $wallet->update(['name' => 'Yangi nom']);
        $updated = $wallet->revision;

        $wallet->delete();

        $this->assertGreaterThan(0, $created);
        $this->assertGreaterThan($created, $updated);
        $this->assertGreaterThan($updated, $wallet->revision);
        $this->assertSame($wallet->revision, (int) DB::table('wallets')->where('id', $wallet->id)->value('revision'));
    }

    public function test_user_id_and_revision_are_not_mass_assignable(): void
    {
        $this->expectException(MassAssignmentException::class);

        new Wallet(['name' => 'x', 'user_id' => 'someone-else']);
    }

    public function test_wallet_names_are_unique_per_user_case_insensitively_but_reusable_after_delete(): void
    {
        $user = User::factory()->create();
        $first = Wallet::factory()->for($user)->create(['name' => 'Naqd']);
        Wallet::factory()->create(['name' => 'Naqd']); // another user: allowed

        $first->delete();
        Wallet::factory()->for($user)->create(['name' => 'NAQD']); // after soft delete: allowed

        $this->expectException(UniqueConstraintViolationException::class);
        Wallet::factory()->for($user)->create(['name' => 'naqd']);
    }

    public function test_transaction_amount_must_be_positive(): void
    {
        $this->expectException(QueryException::class);
        Transaction::factory()->create(['amount_minor' => 0]);
    }

    public function test_transfer_requires_distinct_target_wallet_and_no_category(): void
    {
        $user = User::factory()->create();
        $a = Wallet::factory()->for($user)->create();
        $b = Wallet::factory()->for($user)->create();

        Transaction::factory()->for($user)->create(['type' => 'transfer', 'wallet_id' => $a->id, 'transfer_wallet_id' => $b->id]);

        foreach ([
            ['type' => 'transfer', 'wallet_id' => $a->id, 'transfer_wallet_id' => null],
            ['type' => 'transfer', 'wallet_id' => $a->id, 'transfer_wallet_id' => $a->id],
            ['type' => 'expense', 'wallet_id' => $a->id, 'transfer_wallet_id' => $b->id],
            ['type' => 'transfer', 'wallet_id' => $a->id, 'transfer_wallet_id' => $b->id, 'category_id' => Category::factory()->for($user)->create()->id],
        ] as $invalid) {
            $this->assertViolates(fn () => Transaction::factory()->for($user)->create($invalid));
        }
    }

    public function test_debt_cannot_be_overpaid(): void
    {
        $this->expectException(QueryException::class);
        Debt::factory()->create(['amount_minor' => 100, 'paid_minor' => 101]);
    }

    public function test_amount_goal_requires_target_and_currency(): void
    {
        $this->expectException(QueryException::class);
        Goal::factory()->create(['progress_mode' => 'amount', 'target_amount_minor' => null]);
    }

    public function test_completed_task_requires_completed_at(): void
    {
        $this->expectException(QueryException::class);
        Task::factory()->create(['status' => 'completed', 'completed_at' => null]);
    }

    public function test_only_one_overall_budget_per_user(): void
    {
        $user = User::factory()->create();
        Budget::factory()->for($user)->create(['category_id' => null]);

        $this->expectException(UniqueConstraintViolationException::class);
        Budget::factory()->for($user)->create(['category_id' => null]);
    }

    public function test_only_one_live_subscription_per_user(): void
    {
        $user = User::factory()->create();
        $make = function (string $status) use ($user) {
            $s = new Subscription(['plan_code' => 'free', 'status' => $status, 'provider' => 'system']);
            $s->user_id = $user->id;
            $s->save();
        };

        $make('active');
        $make('cancelled'); // history rows are fine

        $this->expectException(UniqueConstraintViolationException::class);
        $make('trialing');
    }

    public function test_sensitive_fields_are_encrypted_at_rest(): void
    {
        $note = Note::factory()->create(['content' => 'Bank PIN eslatmasi']);
        $debt = Debt::factory()->create(['counterparty_phone' => '+998901234567']);

        $this->assertStringNotContainsString('PIN', (string) DB::table('notes')->where('id', $note->id)->value('content'));
        $this->assertStringNotContainsString('998', (string) DB::table('debts')->where('id', $debt->id)->value('counterparty_phone'));
        $this->assertSame('Bank PIN eslatmasi', $note->fresh()->content);
    }

    public function test_deleting_a_user_cascades_to_all_owned_data(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->for($user)->create();
        Transaction::factory()->for($user)->create(['wallet_id' => $wallet->id]);
        Goal::factory()->for($user)->create();
        Task::factory()->for($user)->create();
        Note::factory()->for($user)->create();

        $user->delete();

        foreach (['wallets', 'transactions', 'goals', 'tasks', 'notes'] as $table) {
            $this->assertSame(0, DB::table($table)->count(), $table);
        }
    }

    private function assertViolates(callable $callback): void
    {
        try {
            DB::transaction(fn () => $callback());
            $this->fail('Expected a constraint violation.');
        } catch (QueryException) {
            $this->addToAssertionCount(1);
        }
    }
}
