<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Habits\Models\Habit;
use App\Modules\Identity\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Habit>
 */
class HabitFactory extends Factory
{
    protected $model = Habit::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'name' => fake()->randomElement(['Kitob o‘qish', 'Sport', 'Suv ichish', 'Ingliz tili']),
            'frequency' => 'daily',
        ];
    }
}
