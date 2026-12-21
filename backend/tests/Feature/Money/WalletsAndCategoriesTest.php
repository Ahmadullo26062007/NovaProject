<?php

declare(strict_types=1);

namespace Tests\Feature\Money;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class WalletsAndCategoriesTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create(['base_currency' => 'UZS']);
    }

    public function test_create_wallet_and_list_totals(): void
    {
        $this->postJson('/api/v1/wallets', ['name' => 'Naqd', 'type' => 'cash', 'initial_balance' => '1500000'], $this->as($this->user))
            ->assertCreated()
            ->assertJsonPath('data.balance', '1500000.00')
            ->assertJsonPath('data.currency', 'UZS');
        $this->postJson('/api/v1/wallets', ['name' => 'Visa', 'type' => 'card', 'currency' => 'USD', 'initial_balance' => '120.5'], $this->as($this->user))
            ->assertCreated()->assertJsonPath('data.balance', '120.50');
        $this->postJson('/api/v1/wallets', ['name' => 'naqd', 'type' => 'cash'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['name'], 'error.fields');
        $this->postJson('/api/v1/wallets', ['name' => 'Hidden', 'type' => 'cash', 'initial_balance' => '1000', 'include_in_total' => false], $this->as($this->user));

        $this->getJson('/api/v1/wallets', $this->as($this->user))
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonFragment(['currency' => 'UZS', 'total' => '1500000.00'])
            ->assertJsonFragment(['currency' => 'USD', 'total' => '120.50']);
    }

    public function test_balance_cannot_be_written_directly_but_initial_balance_can_be_corrected(): void
    {
        $wallet = $this->wallet($this->user, 100_000_00);
        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '30000'], $this->as($this->user));

        $this->patchJson("/api/v1/wallets/{$wallet->id}", ['balance' => '999', 'balance_minor' => 999], $this->as($this->user))->assertOk();
        $this->assertSame(70_000_00, $this->balance($wallet));

        $this->patchJson("/api/v1/wallets/{$wallet->id}", ['initial_balance' => '150000'], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.balance', '120000.00');
        $this->assertLedgerConsistent();

        $this->patchJson("/api/v1/wallets/{$wallet->id}", ['currency' => 'USD'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['currency'], 'error.fields');
    }

    public function test_used_wallet_must_be_archived_instead_of_deleted(): void
    {
        $used = $this->wallet($this->user, 1_000_00);
        $empty = $this->wallet($this->user);
        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $used->id, 'amount' => '1'], $this->as($this->user));

        $this->deleteJson("/api/v1/wallets/{$used->id}", [], $this->as($this->user))
            ->assertStatus(409)->assertJsonPath('error.details.suggestion', 'archive');
        $this->deleteJson("/api/v1/wallets/{$empty->id}", [], $this->as($this->user))->assertOk();

        $this->patchJson("/api/v1/wallets/{$used->id}", ['is_archived' => true], $this->as($this->user))->assertOk();
        $this->getJson('/api/v1/wallets', $this->as($this->user))->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/wallets?include_archived=1', $this->as($this->user))->assertJsonCount(1, 'data');
    }

    public function test_category_crud_and_delete_requires_reassignment(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $food = $this->postJson('/api/v1/categories', ['type' => 'expense', 'name' => 'Ovqat'], $this->as($this->user))->assertCreated()->json('data.id');
        $cafe = $this->postJson('/api/v1/categories', ['type' => 'expense', 'name' => 'Kafe', 'parent_id' => $food], $this->as($this->user))->assertCreated()->json('data.id');
        $other = $this->postJson('/api/v1/categories', ['type' => 'expense', 'name' => 'Boshqa'], $this->as($this->user))->json('data.id');
        $salary = $this->postJson('/api/v1/categories', ['type' => 'income', 'name' => 'Maosh'], $this->as($this->user))->json('data.id');

        $this->postJson('/api/v1/categories', ['type' => 'expense', 'name' => 'ovqat'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['name'], 'error.fields');

        // No grandchildren.
        $this->postJson('/api/v1/categories', ['type' => 'expense', 'name' => 'X', 'parent_id' => $cafe], $this->as($this->user))->assertStatus(422);
        $this->getJson('/api/v1/categories?filter[type]=income', $this->as($this->user))->assertJsonCount(1, 'data');

        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $food, 'amount' => '100'], $this->as($this->user));

        $this->deleteJson("/api/v1/categories/{$food}", [], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['reassign_to'], 'error.fields');
        $this->deleteJson("/api/v1/categories/{$food}?reassign_to={$salary}", [], $this->as($this->user))->assertStatus(422);
        $this->deleteJson("/api/v1/categories/{$food}?reassign_to={$other}", [], $this->as($this->user))->assertOk();

        $this->assertSame($other, Transaction::query()->first()?->category_id);
        $this->assertDatabaseHas('categories', ['id' => $cafe, 'parent_id' => null]);
        $this->assertSoftDeleted('categories', ['id' => $food]);
    }
}
