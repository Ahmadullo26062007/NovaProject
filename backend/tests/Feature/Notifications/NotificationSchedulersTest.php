<?php

declare(strict_types=1);

namespace Tests\Feature\Notifications;

use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Notifications\Models\Notification;
use App\Modules\Notifications\Push\PushSender;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class NotificationSchedulersTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private RecordingPushSender $push;

    protected function setUp(): void
    {
        parent::setUp();
        // 10:00 in Tashkent (UTC+5): after the 09:00 digest hour.
        Carbon::setTestNow('2026-12-22 05:00:00');
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent', 'locale' => 'uz']);
        $this->push = new RecordingPushSender;
        $this->app->instance(PushSender::class, $this->push);
        $device = new Device(['id' => (string) Str::uuid7(), 'platform' => 'android', 'fcm_token' => 'token-'.str_repeat('x', 30)]);
        $device->user_id = $this->user->id;
        $device->save();
    }

    /**
     * @return list<string>
     */
    private function titles(?User $user = null): array
    {
        return Notification::query()->where('user_id', ($user ?? $this->user)->id)->orderBy('created_at')->pluck('title')->all();
    }

    // ---- reminders

    public function test_due_reminder_is_sent_once_and_marked_sent(): void
    {
        $task = Task::factory()->for($this->user)->create(['title' => 'Shifokor']);
        $due = Reminder::factory()->for($this->user)->create([
            'title' => 'Shifokor', 'remind_at' => now()->subMinute(), 'remindable_type' => 'task', 'remindable_id' => $task->id,
        ]);
        Reminder::factory()->for($this->user)->create(['title' => 'Keyinroq', 'remind_at' => now()->addHour()]);

        $this->artisan('nova:reminders:dispatch')->assertSuccessful();
        $this->artisan('nova:reminders:dispatch')->assertSuccessful();

        $this->assertSame(['Shifokor'], $this->titles());
        $this->assertSame(['Shifokor'], $this->push->titles());
        $this->assertSame('sent', $due->fresh()?->status);
        $this->assertSame($task->id, $this->push->sent[0]['message']->data['remindable_id']);
    }

    public function test_reminder_for_a_finished_or_deleted_task_is_cancelled_silently(): void
    {
        $done = Task::factory()->for($this->user)->create(['status' => 'completed', 'completed_at' => now()]);
        $deleted = Task::factory()->for($this->user)->create();
        $deleted->delete();
        foreach ([$done, $deleted] as $task) {
            Reminder::factory()->for($this->user)->create(['remind_at' => now()->subMinute(), 'remindable_type' => 'task', 'remindable_id' => $task->id]);
        }

        $this->artisan('nova:reminders:dispatch')->assertSuccessful();

        $this->assertSame([], $this->titles());
        $this->assertSame(2, Reminder::query()->where('status', 'cancelled')->count());
    }

    public function test_a_reminder_many_hours_late_goes_to_history_without_push(): void
    {
        Reminder::factory()->for($this->user)->create(['title' => 'Kechikkan', 'remind_at' => now()->subHours(8)]);

        $this->artisan('nova:reminders:dispatch')->assertSuccessful();

        $this->assertSame(['Kechikkan'], $this->titles());
        $this->assertSame([], $this->push->sent);
    }

    public function test_cancelled_and_deleted_reminders_are_not_sent_and_a_moved_one_fires_again(): void
    {
        Reminder::factory()->for($this->user)->create(['remind_at' => now()->subMinute(), 'status' => 'cancelled']);
        Reminder::factory()->for($this->user)->create(['remind_at' => now()->subMinute()])->delete();
        $moved = Reminder::factory()->for($this->user)->create(['title' => 'Qayta', 'remind_at' => now()->subMinute()]);

        $this->artisan('nova:reminders:dispatch');
        $this->assertSame(['Qayta'], $this->titles());

        // User moves it later through the API → it is scheduled again and fires at the new time.
        $this->patchJson("/api/v1/reminders/{$moved->id}", ['remind_at' => now()->addMinutes(5)->toIso8601String()], $this->as($this->user))->assertOk();
        $this->travel(6)->minutes();
        $this->artisan('nova:reminders:dispatch');

        $this->assertSame(['Qayta', 'Qayta'], $this->titles());
    }

    // ---- budgets

    public function test_budget_thresholds_alert_once_per_month_each(): void
    {
        $wallet = $this->wallet($this->user, 100_000_000_00);
        $food = $this->category($this->user, 'expense', ['name' => 'Oziq-ovqat']);
        Budget::factory()->for($this->user)->create(['category_id' => $food->id, 'amount_minor' => 1_000_000_00, 'alert_thresholds' => [80, 100]]);
        $spend = fn (string $amount) => $this->postJson('/api/v1/transactions', [
            'type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $food->id, 'amount' => $amount,
        ], $this->as($this->user))->assertCreated();

        $spend('500000');   // 50 %: nothing
        $this->assertSame([], $this->titles());

        $spend('350000');   // 85 %
        $spend('10000');    // still 86 %: no repeat
        $this->assertSame(['“Oziq-ovqat” byudjetining 80% ishlatildi'], $this->titles());
        $this->assertSame('850 000 UZS / 1 000 000 UZS', Notification::query()->value('body'));

        $spend('200000');   // 106 %
        $this->assertSame(['“Oziq-ovqat” byudjetining 80% ishlatildi', '“Oziq-ovqat” byudjeti oshib ketdi'], $this->titles());
    }

    public function test_other_categories_and_other_users_do_not_trigger_a_budget(): void
    {
        $wallet = $this->wallet($this->user, 100_000_000_00);
        $food = $this->category($this->user);
        $taxi = $this->category($this->user);
        Budget::factory()->for($this->user)->create(['category_id' => $food->id, 'amount_minor' => 100_000_00]);
        $other = User::factory()->create();
        Budget::factory()->for($other)->create(['amount_minor' => 1_00]);

        $this->postJson('/api/v1/transactions', ['type' => 'expense', 'wallet_id' => $wallet->id, 'category_id' => $taxi->id, 'amount' => '500000'], $this->as($this->user))
            ->assertCreated();

        $this->assertSame(0, Notification::query()->count());
    }

    // ---- debts and recurring payments

    public function test_debts_due_today_and_tomorrow_are_announced_once(): void
    {
        Debt::factory()->for($this->user)->create([
            'direction' => 'lent', 'counterparty_name' => 'Ali', 'amount_minor' => 500_000_00, 'paid_minor' => 100_000_00, 'due_date' => '2026-12-22',
        ]);
        Debt::factory()->for($this->user)->create(['direction' => 'borrowed', 'counterparty_name' => 'Vali', 'amount_minor' => 200_000_00, 'due_date' => '2026-12-23']);
        Debt::factory()->for($this->user)->create(['due_date' => '2026-12-25']);
        Debt::factory()->for($this->user)->create(['due_date' => '2026-12-22', 'status' => 'paid', 'paid_minor' => 0]);

        $this->artisan('nova:notifications:upcoming')->assertSuccessful();
        $this->artisan('nova:notifications:upcoming')->assertSuccessful();

        $notes = Notification::query()->orderBy('title')->get(['title', 'body']);
        $this->assertSame([
            ['title' => 'Qarz muddati bugun', 'body' => 'Ali sizga 400 000 UZS qaytarishi kerak'],
            ['title' => 'Qarz muddati ertaga', 'body' => 'Vali ga 200 000 UZS qaytarishingiz kerak'],
        ], $notes->map(fn ($n) => ['title' => $n->title, 'body' => $n->body])->all());
    }

    public function test_nothing_before_the_local_digest_hour(): void
    {
        Carbon::setTestNow('2026-12-22 02:00:00'); // 07:00 in Tashkent
        Debt::factory()->for($this->user)->create(['due_date' => '2026-12-22']);

        $this->artisan('nova:notifications:upcoming')->assertSuccessful();

        $this->assertSame(0, Notification::query()->count());
    }

    public function test_recurring_payments_due_tomorrow(): void
    {
        $wallet = $this->wallet($this->user);
        $make = fn (array $attrs) => RecurringTransaction::query()->forceCreate($attrs + [
            'user_id' => $this->user->id, 'type' => 'expense', 'wallet_id' => $wallet->id, 'amount_minor' => 120_000_00, 'currency' => 'UZS',
            'frequency' => 'monthly', 'interval' => 1, 'starts_on' => '2026-01-23', 'is_active' => true,
        ]);
        $make(['note' => 'Internet', 'next_run_on' => '2026-12-23', 'auto_create' => true]);
        $make(['note' => 'Ijara', 'next_run_on' => '2026-12-22', 'auto_create' => false]);
        $make(['note' => 'O‘chiq', 'next_run_on' => '2026-12-23', 'is_active' => false]);

        $this->artisan('nova:notifications:upcoming')->assertSuccessful();

        $this->assertEqualsCanonicalizing(['Ertaga: Internet', 'Bugun: Ijara'], $this->titles());
        $this->assertSame('120 000 UZS avtomatik yoziladi', Notification::query()->where('title', 'Ertaga: Internet')->value('body'));
    }
}
