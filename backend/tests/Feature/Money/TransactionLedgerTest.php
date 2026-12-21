<?php

declare(strict_types=1);

namespace Tests\Feature\Money;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class TransactionLedgerTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent']);
    }

    public function test_expense_and_income_move_the_balance(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $food = $this->category($this->user);
        $salary = $this->category($this->user, 'income');

        $this->postJson('/api/v1/transactions', [
            'type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $food->id,
            'amount' => '150000.50', 'occurred_at' => '2026-12-21T12:30:00+05:00', 'note' => 'Tushlik',
        ], $this->as($this->user))
            ->assertCreated()
            ->assertJsonPath('data.amount', '150000.50')
            ->assertJsonPath('data.currency', 'UZS')
            ->assertJsonPath('data.occurred_at', '2026-12-21T07:30:00Z')
            ->assertJsonPath('data.category.id', $food->id)
            ->assertJsonPath('data.source', 'manual');

        $this->postJson('/api/v1/transactions', [
            'type' => 'income', 'wallet_id' => $wallet->id, 'category_id' => $salary->id, 'amount' => '5000000',
        ], $this->as($this->user))->assertCreated();

        $this->assertSame(1_000_000_00 - 150_000_50 + 5_000_000_00, $this->balance($wallet));
        $this->assertLedgerConsistent();
        $this->assertDatabaseHas('audit_logs', ['user_id' => $this->user->id, 'action' => 'transaction.created']);
    }

    public function test_transfer_between_wallets_in_same_and_different_currency(): void
    {
        $uzs = $this->wallet($this->user, 10_000_000_00);
        $cash = $this->wallet($this->user);
        $usd = $this->wallet($this->user, 0, 'USD');

        $this->postJson('/api/v1/transactions', [
            'type' => 'transfer', 'wallet_id' => $uzs->id, 'transfer_wallet_id' => $cash->id, 'amount' => '200000',
        ], $this->as($this->user))->assertCreated()->assertJsonPath('data.category_id', null);

        // Different currency: the received amount is required…
        $this->postJson('/api/v1/transactions', [
            'type' => 'transfer', 'wallet_id' => $uzs->id, 'transfer_wallet_id' => $usd->id, 'amount' => '1280000',
        ], $this->as($this->user))->assertStatus(422)->assertJsonValidationErrors(['transfer_amount'], 'error.fields');

        // …and parsed in the target wallet's currency.
        $this->postJson('/api/v1/transactions', [
            'type' => 'transfer', 'wallet_id' => $uzs->id, 'transfer_wallet_id' => $usd->id, 'amount' => '1280000', 'transfer_amount' => '100.25',
        ], $this->as($this->user))->assertCreated()->assertJsonPath('data.transfer_amount', '100.25');

        $this->assertSame(10_000_000_00 - 200_000_00 - 1_280_000_00, $this->balance($uzs));
        $this->assertSame(200_000_00, $this->balance($cash));
        $this->assertSame(100_25, $this->balance($usd));
        $this->assertLedgerConsistent();
    }

    public function test_update_reverts_old_effect_and_applies_new_one(): void
    {
        $a = $this->wallet($this->user, 1_000_000_00);
        $b = $this->wallet($this->user, 1_000_000_00);
        $expense = $this->category($this->user);
        $income = $this->category($this->user, 'income');

        $id = $this->postJson('/api/v1/transactions', [
            'type' => 'expense', 'wallet_id' => $a->id, 'category_id' => $expense->id, 'amount' => '100000',
        ], $this->as($this->user))->json('data.id');

        // Amount change.
        $this->patchJson("/api/v1/transactions/{$id}", ['amount' => '250000'], $this->as($this->user))->assertOk();
        $this->assertSame(750_000_00, $this->balance($a));

        // Move to another wallet.
        $this->patchJson("/api/v1/transactions/{$id}", ['wallet_id' => $b->id], $this->as($this->user))->assertOk();
        $this->assertSame(1_000_000_00, $this->balance($a));
        $this->assertSame(750_000_00, $this->balance($b));

        // Expense → income flips the sign.
        $this->patchJson("/api/v1/transactions/{$id}", ['type' => 'income', 'category_id' => $income->id], $this->as($this->user))->assertOk();
        $this->assertSame(1_250_000_00, $this->balance($b));

        // Income → transfer to wallet a.
        $this->patchJson("/api/v1/transactions/{$id}", ['type' => 'transfer', 'transfer_wallet_id' => $a->id], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.category_id', null);
        $this->assertSame(750_000_00, $this->balance($b));
        $this->assertSame(1_250_000_00, $this->balance($a));

        $this->assertLedgerConsistent();
    }

    public function test_delete_reverts_balance_and_leaves_a_tombstone(): void
    {
        $wallet = $this->wallet($this->user, 500_000_00);
        $id = $this->postJson('/api/v1/transactions', [
            'type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '120000',
        ], $this->as($this->user))->json('data.id');

        $this->deleteJson("/api/v1/transactions/{$id}", [], $this->as($this->user))->assertOk()->assertJsonPath('data', null);
        $this->deleteJson("/api/v1/transactions/{$id}", [], $this->as($this->user))->assertNotFound();

        $this->assertSame(500_000_00, $this->balance($wallet));
        $this->assertSoftDeleted('transactions', ['id' => $id]);
        $this->assertLedgerConsistent();
    }

    public function test_create_with_client_id_is_idempotent(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $payload = ['id' => (string) Str::uuid7(), 'type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '50000'];

        $this->postJson('/api/v1/transactions', $payload, $this->as($this->user))->assertCreated();
        $this->postJson('/api/v1/transactions', $payload, $this->as($this->user))->assertOk()->assertJsonPath('data.id', $payload['id']);

        $this->assertSame(1, Transaction::query()->count());
        $this->assertSame(950_000_00, $this->balance($wallet));
    }

    public function test_client_id_of_another_user_is_rejected_without_leaking(): void
    {
        $other = User::factory()->create();
        $foreign = Transaction::factory()->for($other)->create();
        $wallet = $this->wallet($this->user, 1_000_00);

        $this->postJson('/api/v1/transactions', ['id' => $foreign->id, 'type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '10'], $this->as($this->user))
            ->assertStatus(409)
            ->assertJsonPath('error.code', 'CONFLICT')
            ->assertJsonMissingPath('data');
        $this->assertSame(1_000_00, $this->balance($wallet));
    }

    public function test_money_validation(): void
    {
        $wallet = $this->wallet($this->user);
        $usd = $this->wallet($this->user, 0, 'USD');
        $income = $this->category($this->user, 'income');
        $archived = $this->wallet($this->user, 0, 'UZS', ['is_archived' => true]);
        $base = ['type' => 'expense', 'wallet_id' => $wallet->id];

        // JSON numbers are refused: money is always a decimal string.
        $this->postJson('/api/v1/transactions', $base + ['amount' => 150000], $this->as($this->user))->assertStatus(422)->assertJsonValidationErrors(['amount'], 'error.fields');
        foreach (['-5', '0', '1e5', '12,5', '1.123456', ''] as $bad) {
            $this->postJson('/api/v1/transactions', $base + ['amount' => $bad], $this->as($this->user))->assertStatus(422);
        }
        // USD has 2 decimals → 3 decimals is rejected (UZS too: tiyin = 2).
        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $usd->id, 'amount' => '1.005'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['amount'], 'error.fields');

        $this->postJson('/api/v1/transactions', $base + ['amount' => '10', 'category_id' => $income->id], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['category_id'], 'error.fields');
        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $archived->id, 'amount' => '10'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['wallet_id'], 'error.fields');
        $this->postJson('/api/v1/transactions', ['type' => 'transfer', 'wallet_id' => $wallet->id, 'transfer_wallet_id' => $wallet->id, 'amount' => '10'], $this->as($this->user))
            ->assertStatus(422)->assertJsonValidationErrors(['transfer_wallet_id'], 'error.fields');

        $this->assertSame(0, Transaction::query()->count());
    }

    public function test_stale_base_revision_returns_conflict_with_server_record(): void
    {
        $wallet = $this->wallet($this->user, 100_000_00);
        $created = $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '1000'], $this->as($this->user))->json('data');

        $this->patchJson("/api/v1/transactions/{$created['id']}", ['amount' => '2000', 'base_revision' => $created['revision']], $this->as($this->user))->assertOk();

        $this->patchJson("/api/v1/transactions/{$created['id']}", ['amount' => '3000', 'base_revision' => $created['revision']], $this->as($this->user))
            ->assertStatus(409)
            ->assertJsonPath('error.code', 'CONFLICT')
            ->assertJsonPath('error.details.server_record.amount', '2000.00');

        $this->deleteJson("/api/v1/transactions/{$created['id']}?base_revision={$created['revision']}", [], $this->as($this->user))->assertStatus(409);
        $this->assertSame(98_000_00, $this->balance($wallet));
    }

    public function test_list_filters_and_cursor_pagination(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $food = $this->category($this->user);
        foreach (range(1, 5) as $i) {
            $this->postJson('/api/v1/transactions', [
                'type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => (string) ($i * 1000),
                'category_id' => $i <= 2 ? $food->id : null, 'note' => $i === 3 ? 'Kino 100%' : null,
                'occurred_at' => "2026-12-0{$i}T10:00:00+05:00",
            ], $this->as($this->user))->assertCreated();
        }

        $first = $this->getJson('/api/v1/transactions?per_page=2', $this->as($this->user))
            ->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('meta.pagination.has_more', true)
            ->assertJsonPath('data.0.amount', '5000.00');
        $this->getJson('/api/v1/transactions?per_page=2&cursor='.$first->json('meta.pagination.next_cursor'), $this->as($this->user))
            ->assertJsonPath('data.0.amount', '3000.00');

        $this->getJson("/api/v1/transactions?filter[category_id]={$food->id}", $this->as($this->user))->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/transactions?filter[from]=2026-12-02&filter[to]=2026-12-03', $this->as($this->user))->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/transactions?filter[q]=100%25', $this->as($this->user))->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/transactions?filter[wallet_id]=not-a-uuid', $this->as($this->user))->assertOk()->assertJsonCount(5, 'data');
    }

    public function test_reconcile_command_detects_and_fixes_drift(): void
    {
        $wallet = $this->wallet($this->user, 100_00);
        $this->postJson('/api/v1/transactions', ['type' => 'income', 'wallet_id' => $wallet->id, 'amount' => '50'], $this->as($this->user));

        $this->artisan('nova:wallets:reconcile')->assertSuccessful();

        \DB::table('wallets')->where('id', $wallet->id)->update(['balance_minor' => 1]);
        $this->artisan('nova:wallets:reconcile')->assertFailed();
        $this->artisan('nova:wallets:reconcile --fix')->assertSuccessful();
        $this->assertSame(150_00, $this->balance($wallet));
    }
}
