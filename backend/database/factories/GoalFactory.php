<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Goal>
 */
class GoalFactory extends Factory
{
    protected $model = Goal::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'title' => fake()->sentence(3),
            'type' => 'general',
            'status' => 'active',
            'progress_mode' => 'manual',
            'starts_on' => now()->toDateString(),
            'target_date' => now()->addMonths(3)->toDateString(),
        ];
    }

    public function financial(int $targetMinor = 10_000_000_00): static
    {
        return $this->state(fn () => ['type' => 'financial', 'progress_mode' => 'amount', 'target_amount_minor' => $targetMinor, 'currency' => 'UZS']);
    }
}
