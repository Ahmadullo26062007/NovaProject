<?php

declare(strict_types=1);

namespace Tests\Feature\Dashboard;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class DashboardTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        // 15:00 in Tashkent.
        Carbon::setTestNow('2026-12-21 10:00:00');
        $this->user = User::factory()->create(['name' => 'Aziz Rahimov', 'timezone' => 'Asia/Tashkent', 'base_currency' => 'UZS']);
    }

    private function expense(User $user, Wallet $wallet, int $minor, string $at, ?string $categoryId = null, string $type = 'expense'): void
    {
        Transaction::factory()->create([
            'user_id' => $user->id, 'wallet_id' => $wallet->id, 'type' => $type, 'category_id' => $categoryId,
            'amount_minor' => $minor, 'currency' => $wallet->currency, 'occurred_at' => Carbon::parse($at, 'Asia/Tashkent')->utc(),
        ]);
    }

    /**
     * @return array{Wallet}
     */
    private function seedFullDay(User $user): array
    {
        $card = $this->wallet($user, 10_000_000_00);
        $this->wallet($user, 500_00, 'USD');
        $this->wallet($user, 1_000_00, 'UZS', ['include_in_total' => false]);
        $this->wallet($user, 7_000_000_00, 'UZS', ['is_archived' => true]);
        $food = $this->category($user, 'expense', ['name' => 'Oziq-ovqat']);

        // This month so far: expense 1 500 000, income 9 000 000; one future-dated expense is not "so far".
        $this->expense($user, $card, 1_000_000_00, '2026-12-05 12:00', $food->id);
        $this->expense($user, $card, 500_000_00, '2026-12-20 12:00');
        $this->expense($user, $card, 9_000_000_00, '2026-12-03 09:00', type: 'income');
        $this->expense($user, $card, 100, '2026-12-28 09:00');
        // Last month: 2 000 000 by the 21st (compared), 9 000 000 later (not compared).
        $this->expense($user, $card, 2_000_000_00, '2026-11-10 12:00');
        $this->expense($user, $card, 9_000_000_00, '2026-11-25 12:00');

        Budget::factory()->create(['user_id' => $user->id, 'category_id' => $food->id, 'amount_minor' => 1_000_000_00]);
        Budget::factory()->create(['user_id' => $user->id, 'category_id' => null, 'amount_minor' => 1_800_000_00]);

        Task::factory()->create(['user_id' => $user->id, 'title' => 'Hisobot', 'priority' => 'high', 'scheduled_for' => '2026-12-21']);
        Task::factory()->create(['user_id' => $user->id, 'title' => 'Sport', 'priority' => 'urgent', 'scheduled_for' => '2026-12-21', 'status' => 'completed', 'completed_at' => now()]);
        Task::factory()->create(['user_id' => $user->id, 'title' => 'Kitob', 'priority' => 'low', 'scheduled_for' => '2026-12-21']);
        Task::factory()->create(['user_id' => $user->id, 'title' => 'Bekor', 'scheduled_for' => '2026-12-21', 'status' => 'cancelled']);
        Task::factory()->create(['user_id' => $user->id, 'title' => 'Eski', 'scheduled_for' => '2026-12-19']);

        Debt::factory()->create(['user_id' => $user->id, 'direction' => 'borrowed', 'counterparty_name' => 'Bobur', 'amount_minor' => 1_000_000_00, 'due_date' => '2026-12-25']);
        Debt::factory()->create(['user_id' => $user->id, 'direction' => 'lent', 'counterparty_name' => 'Keyin', 'due_date' => '2027-01-10']);

        foreach (['2027-03-01', '2027-01-15', null, '2027-02-01'] as $i => $date) {
            Goal::factory()->create(['user_id' => $user->id, 'title' => "Maqsad {$i}", 'target_date' => $date]);
        }
        Goal::factory()->create(['user_id' => $user->id, 'title' => 'Tugagan', 'status' => 'completed', 'target_date' => '2026-12-22']);

        return [$card];
    }

    public function test_full_dashboard(): void
    {
        [$card] = $this->seedFullDay($this->user);
        $h = $this->as($this->user) + ['Accept-Language' => 'uz'];

        $this->postJson('/api/v1/recurring-transactions', [
            'type' => 'expense', 'wallet_id' => $card->id, 'amount' => '250000', 'note' => 'Internet',
            'frequency' => 'monthly', 'starts_on' => '2026-12-23',
        ], $h)->assertCreated();

        // Another user's data must not leak into any widget.
        $other = User::factory()->create(['timezone' => 'Asia/Tashkent']);
        $this->seedFullDay($other);

        $data = $this->getJson('/api/v1/dashboard', $h)->assertOk()->json('data');

        $this->assertSame('2026-12-21', $data['date']);
        $this->assertSame(['part_of_day' => 'afternoon', 'name' => 'Aziz'], $data['greeting']);
        $this->assertSame('balance', $data['widgets'][0]['key']);

        $this->assertSame([
            'total' => '10000000.00',
            'currency' => 'UZS',
            'other_currencies' => [['currency' => 'USD', 'total' => '500.00']],
            'wallets_count' => 3,
        ], $data['balance']);

        $month = $data['month_summary'];
        $this->assertSame('1500000.00', $month['expense']);
        $this->assertSame('9000000.00', $month['income']);
        $this->assertSame('7500000.00', $month['net']);
        $this->assertSame('2000000.00', $month['previous_expense']);
        $this->assertSame(-2500, $month['expense_change_bp']);

        $tasks = $data['today_tasks'];
        $this->assertSame([3, 1, 1], [$tasks['total'], $tasks['completed'], $tasks['overdue_count']]);
        $this->assertSame(['Hisobot', 'Kitob', 'Sport'], array_column($tasks['items'], 'title'));

        $payments = $data['upcoming_payments'];
        $this->assertSame(['2026-12-23', '2026-12-25'], array_column($payments, 'date'));
        $this->assertSame(['recurring', 'debt'], array_column($payments, 'kind'));
        $this->assertSame('Internet', $payments[0]['title']);
        $this->assertSame('1000000.00', $payments[1]['amount']);

        $this->assertSame(['Maqsad 1', 'Maqsad 3', 'Maqsad 0'], array_column($data['goals'], 'title'));
        $this->assertArrayHasKey('percent', $data['goals'][0]['progress']);

        $this->assertSame(['budget_exceeded', 'budget_warning', 'overdue_tasks'], array_column($data['insights'], 'type'));
        $this->assertSame('«Oziq-ovqat» byudjeti oshib ketdi (100%).', $data['insights'][0]['text']);
        $this->assertSame(83, $data['insights'][1]['data']['percent']);
        $this->assertSame('1 ta vazifa muddati o‘tgan.', $data['insights'][2]['text']);
        $this->assertNull($data['habits']);
    }

    public function test_insight_text_follows_accept_language(): void
    {
        Task::factory()->count(3)->create(['user_id' => $this->user->id, 'scheduled_for' => '2026-12-18']);

        $this->getJson('/api/v1/dashboard', $this->as($this->user) + ['Accept-Language' => 'ru'])
            ->assertOk()
            ->assertJsonPath('data.insights.0.text', '3 задачи просрочены.');
    }

    public function test_hidden_widgets_are_not_computed(): void
    {
        $h = $this->as($this->user);
        $this->patchJson('/api/v1/settings', ['dashboard_widgets' => [
            ['key' => 'balance', 'visible' => false, 'order' => 7],
            ['key' => 'goals', 'visible' => true, 'order' => 1],
            ['key' => 'insights', 'visible' => false, 'order' => 2],
        ]], $h)->assertOk();

        $data = $this->getJson('/api/v1/dashboard', $h)->assertOk()->json('data');

        $this->assertNull($data['balance']);
        $this->assertNull($data['insights']);
        $this->assertSame([], $data['goals']);
        $this->assertSame('goals', $data['widgets'][0]['key']);
        $this->assertSame('balance', end($data['widgets'])['key']);
        // Widgets not mentioned keep their defaults (visible).
        $this->assertNotNull($data['month_summary']);
    }

    public function test_empty_account_and_no_previous_month(): void
    {
        $data = $this->getJson('/api/v1/dashboard', $this->as($this->user))->assertOk()->json('data');

        $this->assertSame('0.00', $data['balance']['total']);
        $this->assertSame(0, $data['balance']['wallets_count']);
        $this->assertNull($data['month_summary']['expense_change_bp']);
        $this->assertSame([], $data['today_tasks']['items']);
        $this->assertSame([], $data['upcoming_payments']);
        $this->assertSame([], $data['insights']);
    }

    public function test_requires_authentication(): void
    {
        $this->getJson('/api/v1/dashboard')->assertUnauthorized();
    }
}
