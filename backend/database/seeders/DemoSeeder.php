<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Wallet;
use App\Modules\Planner\Models\Task;
use Illuminate\Database\Seeder;

/**
 * Local demo account: demo@nova.local / password.
 * Transactions are seeded in stage 5 through the money ledger (never inserted directly,
 * so wallet balances stay consistent).
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        $user = User::factory()->create(['name' => 'Demo', 'email' => 'demo@nova.local']);
        UserRegistered::dispatch($user); // settings, default categories, free plan

        foreach ([['Naqd', 'cash', 1_500_000], ['Uzcard', 'card', 8_200_000], ['Jamg‘arma', 'savings', 3_000_000]] as $i => [$name, $type, $sum]) {
            Wallet::factory()->for($user)->withBalance($sum * 100)->create(['name' => $name, 'type' => $type, 'sort_order' => $i + 1]);
        }

        $laptop = Goal::factory()->for($user)->financial(15_000_000 * 100)->create([
            'title' => 'Yangi noutbuk',
            'current_amount_minor' => 3_000_000 * 100,
            'target_date' => now()->addMonths(3)->toDateString(),
        ]);

        $english = Goal::factory()->for($user)->create(['title' => 'Ingliz tili B2', 'type' => 'learning', 'progress_mode' => 'milestones']);
        foreach (['A2 kursini tugatish', 'B1 testini topshirish', 'B2 sertifikati'] as $i => $title) {
            GoalMilestone::factory()->for($user)->create(['goal_id' => $english->id, 'title' => $title, 'sort_order' => $i + 1]);
        }

        Task::factory()->for($user)->create(['title' => 'Internet to‘lovi', 'priority' => 'high', 'scheduled_for' => now()->addDay()->toDateString()]);
        Task::factory()->for($user)->create(['title' => 'Noutbuk narxlarini solishtirish', 'goal_id' => $laptop->id]);
        Task::factory()->for($user)->completed()->create(['title' => 'Oylik byudjetni ko‘rib chiqish']);
        Task::factory()->for($user)->count(5)->create();
    }
}
