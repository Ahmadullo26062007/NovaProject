<?php

declare(strict_types=1);

namespace Tests\Feature\Planner;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Money\Models\Debt;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class PlannerViewsTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        // 21 Dec 2026, 20:30 UTC = 22 Dec 01:30 in Tashkent: "today" for the user is the 22nd.
        Carbon::setTestNow('2026-12-21 20:30:00');
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent', 'base_currency' => 'UZS']);
    }

    public function test_day_view_uses_the_user_time_zone(): void
    {
        $h = $this->as($this->user);
        Task::factory()->for($this->user)->create(['title' => 'Bugun', 'scheduled_for' => '2026-12-22', 'priority' => 'low']);
        Task::factory()->for($this->user)->create(['title' => 'Urgent', 'scheduled_for' => '2026-12-22', 'priority' => 'urgent']);
        Task::factory()->for($this->user)->completed()->create(['title' => 'Done', 'scheduled_for' => '2026-12-22']);
        Task::factory()->for($this->user)->create(['title' => 'Cancelled', 'scheduled_for' => '2026-12-22', 'status' => 'cancelled']);
        Task::factory()->for($this->user)->create(['title' => 'Kecha', 'scheduled_for' => '2026-12-21']);
        Task::factory()->for($this->user)->create(['title' => 'Deadline', 'scheduled_for' => null, 'due_at' => '2026-12-22 15:00:00']);

        $this->getJson('/api/v1/planner/day', $h)
            ->assertOk()
            ->assertJsonPath('data.date', '2026-12-22')
            ->assertJsonCount(4, 'data.tasks')
            ->assertJsonPath('data.tasks.0.title', 'Urgent')
            ->assertJsonPath('data.summary', ['total' => 4, 'completed' => 1])
            ->assertJsonCount(1, 'data.overdue')
            ->assertJsonPath('data.overdue.0.title', 'Kecha');

        // Other days don't repeat the overdue list.
        $this->getJson('/api/v1/planner/day?date=2026-12-21', $h)->assertJsonCount(1, 'data.tasks')->assertJsonCount(0, 'data.overdue');
        $this->getJson('/api/v1/planner/day?date=22-12-2026', $h)->assertStatus(422);
    }

    public function test_upcoming_payments_appear_on_their_days(): void
    {
        $h = $this->as($this->user);
        $wallet = $this->wallet($this->user, 1_000_000_00);
        $this->postJson('/api/v1/recurring-transactions', [
            'type' => 'expense', 'wallet_id' => $wallet->id, 'amount' => '150000', 'note' => 'Internet',
            'frequency' => 'weekly', 'weekdays' => [2], 'starts_on' => '2026-12-22',
        ], $h)->assertCreated();
        Debt::factory()->for($this->user)->create(['direction' => 'borrowed', 'counterparty_name' => 'Aka', 'amount_minor' => 500_000_00, 'paid_minor' => 100_000_00, 'due_date' => '2026-12-24']);
        Debt::factory()->for($this->user)->create(['status' => 'paid', 'due_date' => '2026-12-24', 'paid_minor' => 0]);

        $this->getJson('/api/v1/planner/day', $h)
            ->assertJsonCount(1, 'data.payments')
            ->assertJsonPath('data.payments.0', [
                'kind' => 'recurring', 'id' => $this->getJson('/api/v1/recurring-transactions', $h)->json('data.0.id'),
                'type' => 'expense', 'title' => 'Internet', 'amount' => '150000.00', 'currency' => 'UZS',
            ]);

        $week = $this->getJson('/api/v1/planner/week?start=2026-12-23', $h)->assertOk()
            ->assertJsonPath('data.start', '2026-12-21')
            ->assertJsonPath('data.end', '2026-12-27')
            ->assertJsonCount(7, 'data.days');
        $this->assertSame('debt', $week->json('data.days.3.payments.0.kind'));
        $this->assertSame('400000.00', $week->json('data.days.3.payments.0.amount'));

        $calendar = $this->getJson('/api/v1/calendar?month=2026-12', $h)->assertOk()->json('data.days');
        // Tuesdays 22 and 29 (recurring) + 24 (debt).
        $this->assertSame(['2026-12-22', '2026-12-24', '2026-12-29'], array_column($calendar, 'date'));
        $this->getJson('/api/v1/calendar?month=2027-1', $h)->assertStatus(422);
    }

    public function test_week_respects_sunday_start_setting_and_calendar_counts(): void
    {
        $h = $this->as($this->user);
        UserSettings::for($this->user)->forceFill(['week_starts_on' => 7])->save();
        Task::factory()->for($this->user)->create(['scheduled_for' => '2026-12-20']);
        Task::factory()->for($this->user)->completed()->create(['scheduled_for' => '2026-12-20']);
        Task::factory()->for($this->user)->create(['scheduled_for' => '2027-01-02']);

        $this->getJson('/api/v1/planner/week?start=2026-12-22', $h)
            ->assertJsonPath('data.start', '2026-12-20')
            ->assertJsonCount(2, 'data.days.0.tasks');

        $this->getJson('/api/v1/calendar?month=2026-12', $h)
            ->assertJsonPath('data.days', [['date' => '2026-12-20', 'tasks' => 2, 'completed' => 1, 'payments' => 0]]);
    }
}
