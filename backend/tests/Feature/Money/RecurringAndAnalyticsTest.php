<?php

declare(strict_types=1);

namespace Tests\Feature\Money;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Transaction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class RecurringAndAnalyticsTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00'); // 15:00 in Tashkent
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent', 'base_currency' => 'UZS']);
    }

    public function test_recurring_rule_creates_each_occurrence_exactly_once_and_catches_up(): void
    {
        $wallet = $this->wallet($this->user, 10_000_000_00);
        $internet = $this->category($this->user);

        $rule = $this->postJson('/api/v1/recurring-transactions', [
            'type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $internet->id, 'amount' => '150000',
            'frequency' => 'daily', 'starts_on' => '2026-12-19', 'note' => 'Internet',
        ], $this->as($this->user))->assertCreated()->assertJsonPath('data.next_run_on', '2026-12-19')->json('data');

        $this->artisan('nova:recurring:run')->assertSuccessful();
        $this->artisan('nova:recurring:run')->assertSuccessful(); // second run: nothing new

        // 19, 20, 21 December (missed days are caught up, today included, tomorrow not).
        $this->assertSame(['2026-12-19', '2026-12-20', '2026-12-21'], Transaction::query()->orderBy('recurring_occurrence')
            ->pluck('recurring_occurrence')->map(fn ($d) => $d->toDateString())->all());
        $this->assertSame(10_000_000_00 - 3 * 150_000_00, $this->balance($wallet));
        $this->assertSame('recurring', Transaction::query()->value('source'));
        $this->assertSame('2026-12-22', RecurringTransaction::query()->find($rule['id'])?->next_run_on->toDateString());
        $this->assertDatabaseHas('audit_logs', ['action' => 'transaction.created', 'actor' => 'system']);
        $this->assertLedgerConsistent();
    }

    public function test_rule_stops_after_end_date_and_pauses_on_archived_wallet(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $this->postJson('/api/v1/recurring-transactions', [
            'type' => 'income', 'wallet_id' => $wallet->id, 'amount' => '1000', 'frequency' => 'daily',
            'starts_on' => '2026-12-18', 'ends_on' => '2026-12-19',
        ], $this->as($this->user))->assertCreated();
        $other = $this->wallet($this->user, 0);
        $paused = $this->postJson('/api/v1/recurring-transactions', [
            'type' => 'expense', 'wallet_id' => $other->id, 'amount' => '1', 'frequency' => 'daily', 'starts_on' => '2026-12-21',
        ], $this->as($this->user))->json('data.id');
        $other->forceFill(['is_archived' => true])->save();

        $this->artisan('nova:recurring:run')->assertSuccessful();

        $this->assertSame(2, Transaction::query()->count());
        $this->assertSame(0, RecurringTransaction::query()->where('is_active', true)->count());
        $this->assertFalse(RecurringTransaction::query()->find($paused)?->is_active);
    }

    public function test_editing_a_rule_does_not_backfill_the_past(): void
    {
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $id = $this->postJson('/api/v1/recurring-transactions', [
            'type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '1000', 'frequency' => 'monthly', 'day_of_month' => 25, 'starts_on' => '2026-12-01',
        ], $this->as($this->user))->assertJsonPath('data.next_run_on', '2026-12-25')->json('data.id');

        $this->patchJson("/api/v1/recurring-transactions/{$id}", ['day_of_month' => 5], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.next_run_on', '2027-01-05');
        $this->patchJson("/api/v1/recurring-transactions/{$id}", ['amount' => '2000'], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.amount', '2000.00')->assertJsonPath('data.next_run_on', '2027-01-05');
        $this->deleteJson("/api/v1/recurring-transactions/{$id}", [], $this->as($this->user))->assertOk();
        $this->getJson('/api/v1/recurring-transactions', $this->as($this->user))->assertJsonCount(0, 'data');
    }

    public function test_analytics_summary_by_category_and_trend(): void
    {
        $wallet = $this->wallet($this->user, 100_000_000_00);
        $food = $this->category($this->user, 'expense', ['name' => 'Ovqat']);
        $taxi = $this->category($this->user, 'expense', ['name' => 'Taksi']);
        $salary = $this->category($this->user, 'income');
        $usd = $this->wallet($this->user, 0, 'USD');
        $h = $this->as($this->user);

        foreach ([
            ['income', $wallet, $salary, '9000000', '2026-12-01T09:00:00+05:00'],
            ['expense', $wallet, $food, '300000', '2026-12-02T09:00:00+05:00'],
            ['expense', $wallet, $taxi, '100000', '2026-12-03T09:00:00+05:00'],
            ['expense', $wallet, $food, '400000', '2026-11-15T09:00:00+05:00'],
            ['expense', $usd, null, '50', '2026-12-04T09:00:00+05:00'], // other currency: excluded
        ] as [$type, $w, $c, $amount, $at]) {
            $this->postJson('/api/v1/transactions', ['type' => $type, 'wallet_id' => $w->id, 'category_id' => $c?->id, 'amount' => $amount, 'occurred_at' => $at], $h)->assertCreated();
        }

        $this->getJson('/api/v1/analytics/summary', $h)
            ->assertOk()
            ->assertJsonPath('data.from', '2026-12-01')
            ->assertJsonPath('data.to', '2026-12-31')
            ->assertJsonPath('data.income', '9000000.00')
            ->assertJsonPath('data.expense', '400000.00')
            ->assertJsonPath('data.net', '8600000.00')
            ->assertJsonPath('data.average_daily_expense', '12903.22')
            ->assertJsonPath('data.transactions_count', 3);

        $this->getJson('/api/v1/analytics/by-category?type=expense', $h)
            ->assertOk()
            ->assertJsonPath('data.0.name', 'Ovqat')
            ->assertJsonPath('data.0.total', '300000.00')
            ->assertJsonPath('data.0.share_bp', 7500)
            ->assertJsonPath('data.1.share_bp', 2500);

        $this->getJson('/api/v1/analytics/summary?from=2026-11-01&to=2026-12-31', $h)->assertJsonPath('data.expense', '800000.00');
        $this->getJson('/api/v1/analytics/summary?from=2026-12-31&to=2026-12-01', $h)->assertStatus(422);

        // Free plan: 3 months of trend; the default trims to the limit.
        $this->getJson('/api/v1/analytics/trend', $h)
            ->assertOk()->assertJsonCount(3, 'data')
            ->assertJsonPath('data.1', ['month' => '2026-11', 'income' => '0.00', 'expense' => '400000.00'])
            ->assertJsonPath('data.2.income', '9000000.00');
        $this->getJson('/api/v1/analytics/trend?months=12', $h)
            ->assertStatus(426)->assertJsonPath('error.code', 'UPGRADE_REQUIRED')->assertJsonPath('error.details.allowed', 3);

        Subscription::query()->forceCreate(['user_id' => $this->user->id, 'plan_code' => 'plus', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);
        $this->getJson('/api/v1/analytics/trend?months=12', $h)->assertOk()->assertJsonCount(12, 'data');
    }
}
