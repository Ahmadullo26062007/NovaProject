<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<GoalMilestone>
 */
class GoalMilestoneFactory extends Factory
{
    protected $model = GoalMilestone::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'goal_id' => fn (array $a) => Goal::factory()->create(['user_id' => $a['user_id']])->id,
            'title' => fake()->sentence(3),
            'sort_order' => 1,
        ];
    }
}
