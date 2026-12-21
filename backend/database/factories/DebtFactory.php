<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Debt;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Debt>
 */
class DebtFactory extends Factory
{
    protected $model = Debt::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'direction' => fake()->randomElement(['lent', 'borrowed']),
            'counterparty_name' => fake()->firstName(),
            'amount_minor' => fake()->numberBetween(100, 5_000) * 1_000_00,
            'paid_minor' => 0,
            'currency' => 'UZS',
            'issued_at' => now()->toDateString(),
            'status' => 'open',
        ];
    }
}
