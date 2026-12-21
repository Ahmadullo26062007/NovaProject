<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Wallet;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Wallet>
 */
class WalletFactory extends Factory
{
    protected $model = Wallet::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'name' => fake()->unique()->randomElement(['Naqd', 'Uzcard', 'Humo', 'Visa', 'Jamg‘arma', 'Kapitalbank', 'Payme', 'Click']).' '.fake()->unique()->numberBetween(1, 99999),
            'type' => fake()->randomElement(['cash', 'card', 'bank', 'savings']),
            'currency' => 'UZS',
            'initial_balance_minor' => 0,
            'balance_minor' => 0,
        ];
    }

    public function withBalance(int $minor): static
    {
        return $this->state(fn () => ['initial_balance_minor' => $minor, 'balance_minor' => $minor]);
    }
}
