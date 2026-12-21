<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Identity\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    protected $model = User::class;

    protected static ?string $password = null;

    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'phone' => null,
            'email_verified_at' => now(),
            'password' => static::$password ??= Hash::make('password'),
            'locale' => 'uz',
            'timezone' => 'Asia/Tashkent',
            'base_currency' => 'UZS',
        ];
    }

    public function withPhone(): static
    {
        return $this->state(fn () => [
            'email' => null,
            'email_verified_at' => null,
            'phone' => '+99890'.fake()->unique()->numerify('#######'),
            'phone_verified_at' => now(),
        ]);
    }

    public function unverified(): static
    {
        return $this->state(fn () => ['email_verified_at' => null, 'phone_verified_at' => null]);
    }
}
