<?php

declare(strict_types=1);

namespace Tests\Feature\Money;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Transaction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

/**
 * Every Money endpoint: another user's resource is invisible (404) and cannot be referenced (422).
 */
final class MoneyIsolationTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    public function test_foreign_resources_are_not_found_on_every_endpoint(): void
    {
        $owner = User::factory()->create();
        $intruder = User::factory()->create();

        $wallet = $this->wallet($owner, 1_000_00);
        $category = $this->category($owner);
        $transaction = Transaction::factory()->for($owner)->create(['wallet_id' => $wallet->id]);
        $budget = Budget::factory()->for($owner)->create();
        $debt = Debt::factory()->for($owner)->create();
        $rule = RecurringTransaction::query()->forceCreate([
            'user_id' => $owner->id, 'type' => 'expense', 'wallet_id' => $wallet->id, 'amount_minor' => 100,
            'currency' => 'UZS', 'frequency' => 'monthly', 'starts_on' => '2026-12-01', 'next_run_on' => '2027-01-01',
        ]);

        $h = $this->as($intruder);
        $requests = [
            ['GET', "/api/v1/wallets/{$wallet->id}"], ['PATCH', "/api/v1/wallets/{$wallet->id}"], ['DELETE', "/api/v1/wallets/{$wallet->id}"],
            ['PATCH', "/api/v1/categories/{$category->id}"], ['DELETE', "/api/v1/categories/{$category->id}"],
            ['GET', "/api/v1/transactions/{$transaction->id}"], ['PATCH', "/api/v1/transactions/{$transaction->id}"], ['DELETE', "/api/v1/transactions/{$transaction->id}"],
            ['PATCH', "/api/v1/budgets/{$budget->id}"], ['DELETE', "/api/v1/budgets/{$budget->id}"],
            ['GET', "/api/v1/debts/{$debt->id}"], ['PATCH', "/api/v1/debts/{$debt->id}"], ['DELETE', "/api/v1/debts/{$debt->id}"],
            ['GET', "/api/v1/debts/{$debt->id}/payments"], ['POST', "/api/v1/debts/{$debt->id}/payments"],
            ['PATCH', "/api/v1/recurring-transactions/{$rule->id}"], ['DELETE', "/api/v1/recurring-transactions/{$rule->id}"],
            ['GET', '/api/v1/wallets/not-a-uuid'],
        ];

        foreach ($requests as [$method, $uri]) {
            $this->json($method, $uri, ['name' => 'x', 'amount' => '1'], $h)
                ->assertNotFound()
                ->assertJsonPath('error.code', 'NOT_FOUND');
        }

        // Nothing changed for the owner.
        $this->assertSame(1_000_00, $this->balance($wallet));
        $this->assertNotSoftDeleted('transactions', ['id' => $transaction->id]);
        $this->assertNotSoftDeleted('debts', ['id' => $debt->id]);
    }

    public function test_lists_only_show_own_data(): void
    {
        $owner = User::factory()->create();
        $intruder = User::factory()->create();
        $wallet = $this->wallet($owner);
        Transaction::factory()->for($owner)->count(3)->create(['wallet_id' => $wallet->id]);
        $this->category($owner);
        Debt::factory()->for($owner)->create();

        $h = $this->as($intruder);
        foreach (['wallets', 'categories', 'transactions', 'budgets', 'debts', 'recurring-transactions'] as $list) {
            $this->getJson("/api/v1/{$list}", $h)->assertOk()->assertJsonCount(0, 'data');
        }
        $this->getJson('/api/v1/analytics/summary', $h)->assertOk()->assertJsonPath('data.transactions_count', 0);
    }

    public function test_foreign_ids_cannot_be_referenced_in_payloads(): void
    {
        $owner = User::factory()->create();
        $intruder = User::factory()->create();
        $foreignWallet = $this->wallet($owner, 1_000_00);
        $foreignCategory = $this->category($owner);
        $myWallet = $this->wallet($intruder, 1_000_00);
        $h = $this->as($intruder);

        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $foreignWallet->id, 'amount' => '1'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['wallet_id'], 'error.fields');
        $this->postJson('/api/v1/transactions', ['type' => 'transfer', 'wallet_id' => $myWallet->id, 'transfer_wallet_id' => $foreignWallet->id, 'amount' => '1'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['transfer_wallet_id'], 'error.fields');
        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $myWallet->id, 'category_id' => $foreignCategory->id, 'amount' => '1'], $h)
            ->assertStatus(422)->assertJsonValidationErrors(['category_id'], 'error.fields');
        $this->postJson('/api/v1/budgets', ['category_id' => $foreignCategory->id, 'amount' => '100'], $h)
            ->assertStatus(422);
        $this->postJson('/api/v1/debts', ['direction' => 'lent', 'counterparty_name' => 'Ali', 'amount' => '1', 'wallet_id' => $foreignWallet->id], $h)
            ->assertStatus(422);
        $this->postJson('/api/v1/recurring-transactions', ['type' => 'expense', 'wallet_id' => $foreignWallet->id, 'amount' => '1', 'frequency' => 'daily', 'starts_on' => '2026-12-21'], $h)
            ->assertStatus(422);

        $this->assertSame(1_000_00, $this->balance($foreignWallet));
        $this->assertSame(1_000_00, $this->balance($myWallet));
    }
}
