<?php

declare(strict_types=1);

namespace Tests\Feature\Money;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class BudgetsAndDebtsTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00');
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent', 'base_currency' => 'UZS']);
    }

    public function test_budget_reports_spent_remaining_and_percent_for_current_month(): void
    {
        $wallet = $this->wallet($this->user, 10_000_000_00);
        $food = $this->category($this->user);
        $taxi = $this->category($this->user);
        $h = $this->as($this->user);

        $budget = $this->postJson('/api/v1/budgets', ['category_id' => $food->id, 'amount' => '1000000'], $h)->assertCreated()->json('data.id');
        $this->postJson('/api/v1/budgets', ['amount' => '3000000'], $h)->assertCreated();
        $this->postJson('/api/v1/budgets', ['category_id' => $food->id, 'amount' => '5'], $h)->assertStatus(422);
        $this->postJson('/api/v1/budgets', ['amount' => '5'], $h)->assertStatus(422);

        foreach ([[$food, '600000', '2026-12-05T10:00:00+05:00'], [$food, '250000', '2026-12-20T10:00:00+05:00'], [$taxi, '100000', '2026-12-10T10:00:00+05:00'],
            // Last month (Tashkent time) — 30 Nov 23:30 local — must not count.
            [$food, '999999', '2026-11-30T23:30:00+05:00']] as [$cat, $amount, $at]) {
            $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $cat->id, 'amount' => $amount, 'occurred_at' => $at], $h)->assertCreated();
        }

        $this->getJson('/api/v1/budgets', $h)
            ->assertOk()
            ->assertJsonPath('data.0.category_id', null)
            ->assertJsonPath('data.0.spent', '950000.00')
            ->assertJsonPath('data.1.id', $budget)
            ->assertJsonPath('data.1.spent', '850000.00')
            ->assertJsonPath('data.1.remaining', '150000.00')
            ->assertJsonPath('data.1.percent', 85);

        $this->patchJson("/api/v1/budgets/{$budget}", ['amount' => '500000'], $h)
            ->assertOk()->assertJsonPath('data.percent', 170)->assertJsonPath('data.overspent', '350000.00')->assertJsonPath('data.remaining', '0.00');
    }

    public function test_lent_debt_moves_money_out_and_repayments_bring_it_back(): void
    {
        $wallet = $this->wallet($this->user, 5_000_000_00);
        $h = $this->as($this->user);

        $debt = $this->postJson('/api/v1/debts', [
            'direction' => 'lent', 'counterparty_name' => 'Jasur', 'counterparty_phone' => '+998901234567',
            'amount' => '2000000', 'wallet_id' => $wallet->id, 'due_date' => '2027-01-15',
        ], $h)->assertCreated()->assertJsonPath('data.status', 'open')->assertJsonPath('data.remaining', '2000000.00')->json('data');

        $this->assertSame(3_000_000_00, $this->balance($wallet));
        $this->assertNotSame('+998901234567', \DB::table('debts')->value('counterparty_phone'), 'Phone must be encrypted at rest.');

        $this->postJson("/api/v1/debts/{$debt['id']}/payments", ['amount' => '2500000', 'wallet_id' => $wallet->id], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['amount'], 'error.fields');

        $p1 = $this->postJson("/api/v1/debts/{$debt['id']}/payments", ['amount' => '500000', 'wallet_id' => $wallet->id], $h)->assertCreated()->json('data');
        $this->postJson("/api/v1/debts/{$debt['id']}/payments", ['amount' => '1500000', 'wallet_id' => $wallet->id], $h)->assertCreated();

        $this->getJson("/api/v1/debts/{$debt['id']}", $h)
            ->assertJsonPath('data.status', 'paid')->assertJsonPath('data.remaining', '0.00')->assertJsonCount(2, 'data.payments');
        $this->assertSame(5_000_000_00, $this->balance($wallet));

        // Debt-generated transactions are managed by the debt, not editable directly.
        $this->patchJson("/api/v1/transactions/{$p1['transaction_id']}", ['amount' => '1'], $h)->assertStatus(409);
        $this->deleteJson("/api/v1/transactions/{$p1['transaction_id']}", [], $h)->assertStatus(409);

        // Removing a payment reopens the debt and reverts the wallet.
        $this->deleteJson("/api/v1/debts/{$debt['id']}/payments/{$p1['id']}", [], $h)->assertOk();
        $this->getJson("/api/v1/debts/{$debt['id']}", $h)->assertJsonPath('data.status', 'open')->assertJsonPath('data.paid', '1500000.00');
        $this->assertSame(4_500_000_00, $this->balance($wallet));

        // Amount can't go below what was paid; raising it moves the issuing transaction too.
        $this->patchJson("/api/v1/debts/{$debt['id']}", ['amount' => '1000000'], $h)->assertStatus(422);
        $this->patchJson("/api/v1/debts/{$debt['id']}", ['amount' => '2500000'], $h)->assertOk()->assertJsonPath('data.remaining', '1000000.00');
        $this->assertSame(4_000_000_00, $this->balance($wallet));

        // Deleting the debt reverts every movement it caused.
        $this->deleteJson("/api/v1/debts/{$debt['id']}", [], $h)->assertOk();
        $this->assertSame(5_000_000_00, $this->balance($wallet));
        $this->assertSame(0, Transaction::query()->count());
        $this->assertLedgerConsistent();
    }

    public function test_borrowed_debt_without_wallet_and_filters(): void
    {
        $h = $this->as($this->user);
        $this->postJson('/api/v1/debts', ['direction' => 'borrowed', 'counterparty_name' => 'Bank', 'amount' => '1000'], $h)->assertCreated();
        $this->postJson('/api/v1/debts', ['direction' => 'lent', 'counterparty_name' => 'Ali', 'amount' => '500', 'status' => 'paid'], $h)->assertStatus(422);
        $lent = $this->postJson('/api/v1/debts', ['direction' => 'lent', 'counterparty_name' => 'Ali', 'amount' => '500'], $h)->json('data.id');
        $this->patchJson("/api/v1/debts/{$lent}", ['status' => 'cancelled'], $h)->assertOk()->assertJsonPath('data.status', 'cancelled');
        $this->postJson("/api/v1/debts/{$lent}/payments", ['amount' => '1'], $h)->assertStatus(422);

        $this->getJson('/api/v1/debts?filter[direction]=lent', $h)->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/debts?filter[status]=open', $h)->assertJsonCount(1, 'data')->assertJsonPath('data.0.direction', 'borrowed');
        $this->assertSame(0, Transaction::query()->count());
    }

    public function test_transactions_linked_to_a_goal_update_its_amount(): void
    {
        $wallet = $this->wallet($this->user, 10_000_000_00);
        $savings = $this->wallet($this->user);
        $goal = Goal::factory()->for($this->user)->financial(5_000_000_00)->create();
        $h = $this->as($this->user);

        $t1 = $this->postJson('/api/v1/transactions', ['type' => 'transfer', 'wallet_id' => $wallet->id, 'transfer_wallet_id' => $savings->id, 'amount' => '1000000', 'goal_id' => $goal->id], $h)->json('data.id');
        $this->postJson('/api/v1/transactions', ['type' => 'transfer', 'wallet_id' => $wallet->id, 'transfer_wallet_id' => $savings->id, 'amount' => '500000', 'goal_id' => $goal->id], $h);
        $this->assertSame(1_500_000_00, $goal->fresh()?->current_amount_minor);

        $this->patchJson("/api/v1/transactions/{$t1}", ['goal_id' => null], $h)->assertOk();
        $this->assertSame(500_000_00, $goal->fresh()?->current_amount_minor);

        $other = Goal::factory()->for(User::factory()->create())->financial()->create();
        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '1', 'goal_id' => $other->id], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['goal_id'], 'error.fields');
    }
}
