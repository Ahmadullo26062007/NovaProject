<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Category;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Category>
 */
class CategoryFactory extends Factory
{
    protected $model = Category::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'type' => 'expense',
            'name' => fake()->unique()->words(2, true),
            'icon' => 'dots',
            'color' => '#64748B',
        ];
    }

    public function income(): static
    {
        return $this->state(fn () => ['type' => 'income']);
    }
}
