<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Transaction>
 */
class TransactionFactory extends Factory
{
    protected $model = Transaction::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'type' => 'expense',
            'wallet_id' => fn (array $a) => Wallet::factory()->create(['user_id' => $a['user_id']])->id,
            'category_id' => null,
            'amount_minor' => fake()->numberBetween(1_000, 500_000) * 100,
            'currency' => 'UZS',
            'occurred_at' => fake()->dateTimeBetween('-60 days'),
            'source' => 'manual',
        ];
    }
}
