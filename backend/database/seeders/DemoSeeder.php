<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\CreateTransaction;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Wallet;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Planner\Actions\SaveTask;
use App\Modules\Planner\Models\Task;
use App\Support\Audit\AuditLogger;
use Illuminate\Database\Seeder;

/**
 * Local demo account: demo@nova.local / password.
 * Transactions go through the money Actions (never inserted directly), so wallet balances
 * stay consistent with the ledger.
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        $user = User::factory()->create(['name' => 'Demo', 'email' => 'demo@nova.local']);
        UserRegistered::dispatch($user); // settings, default categories, free plan

        $wallets = [];
        foreach ([['Naqd', 'cash', 1_500_000], ['Uzcard', 'card', 8_200_000], ['Jamg‘arma', 'savings', 3_000_000]] as $i => [$name, $type, $sum]) {
            $wallets[$type] = Wallet::factory()->for($user)->withBalance($sum * 100)->create(['name' => $name, 'type' => $type, 'sort_order' => $i + 1]);
        }

        $laptop = Goal::factory()->for($user)->financial(15_000_000 * 100)->create([
            'title' => 'Yangi noutbuk',
            'target_date' => now()->addMonths(3)->toDateString(),
        ]);

        $english = Goal::factory()->for($user)->create(['title' => 'Ingliz tili B2', 'type' => 'learning', 'progress_mode' => 'milestones']);
        foreach (['A2 kursini tugatish', 'B1 testini topshirish', 'B2 sertifikati'] as $i => $title) {
            GoalMilestone::factory()->for($user)->create(['goal_id' => $english->id, 'title' => $title, 'sort_order' => $i + 1]);
        }

        $this->transactions($user, $wallets, $laptop->id);

        Task::factory()->for($user)->create(['title' => 'Internet to‘lovi', 'priority' => 'high', 'scheduled_for' => now()->addDay()->toDateString()]);
        Task::factory()->for($user)->create(['title' => 'Noutbuk narxlarini solishtirish', 'goal_id' => $laptop->id]);
        Task::factory()->for($user)->completed()->create(['title' => 'Oylik byudjetni ko‘rib chiqish']);
        Task::factory()->for($user)->count(5)->create();

        app(SaveTask::class)->create($user, [
            'title' => 'Sport zali',
            'scheduled_for' => now($user->timezone)->toDateString(),
            'recurrence_rule' => 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
            'priority' => 'medium',
        ]);
    }

    /**
     * @param  array<string, Wallet>  $wallets
     */
    private function transactions(User $user, array $wallets, string $goalId): void
    {
        $create = app(CreateTransaction::class);
        $category = fn (string $key) => Category::query()->ownedBy($user)->where('system_key', $key)->value('id');
        $tz = $user->timezone;

        $rows = [
            ['income', 'card', 'salary', 9_000_000, 25, 'Oylik'],
            ['expense', 'cash', 'cafe', 85_000, 1, 'Tushlik'],
            ['expense', 'card', 'food', 420_000, 2, 'Korzinka'],
            ['expense', 'cash', 'transport', 32_000, 3, 'Yandex Go'],
            ['expense', 'card', 'utilities', 310_000, 5, 'Kommunal'],
            ['expense', 'card', 'internet', 150_000, 7, 'Internet'],
            ['expense', 'cash', 'cafe', 64_000, 9, 'Kafe'],
            ['expense', 'card', 'entertainment', 120_000, 12, 'Kino'],
            ['expense', 'card', 'food', 380_000, 30, 'Bozor'],
            ['expense', 'cash', 'transport', 28_000, 40, 'Taksi'],
        ];

        foreach ($rows as [$type, $wallet, $key, $sum, $daysAgo, $note]) {
            $create($user, new TransactionData(
                type: $type,
                walletId: $wallets[$wallet]->id,
                amountMinor: $sum * 100,
                occurredAt: now($tz)->subDays($daysAgo)->setTime(13, 0)->utc(),
                categoryId: $category($key),
                note: $note,
            ), AuditLogger::ACTOR_SYSTEM);
        }

        $create($user, new TransactionData(
            type: 'transfer',
            walletId: $wallets['card']->id,
            amountMinor: 1_000_000_00,
            occurredAt: now($tz)->subDays(20)->utc(),
            transferWalletId: $wallets['savings']->id,
            note: 'Noutbuk uchun',
            goalId: $goalId,
        ), AuditLogger::ACTOR_SYSTEM);
    }
}
