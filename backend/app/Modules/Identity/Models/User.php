<?php

declare(strict_types=1);

namespace App\Modules\Identity\Models;

use App\Modules\Identity\Enums\UserStatus;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

/**
 * @property string $id UUID v7
 * @property string $name
 * @property string|null $email
 * @property string|null $phone
 * @property string $locale
 * @property string $timezone
 * @property string $base_currency
 * @property UserStatus $status
 */
#[UseFactory(UserFactory::class)]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, HasUuids, Notifiable;

    /**
     * Status, verification and security fields are never mass-assignable:
     * they change only through dedicated Actions.
     *
     * @var list<string>
     */
    protected $fillable = [
        'name',
        'email',
        'phone',
        'password',
        'locale',
        'timezone',
        'base_currency',
    ];

    /** @var list<string> */
    protected $hidden = [
        'password',
    ];

    protected $attributes = [
        'locale' => 'uz',
        'timezone' => 'Asia/Tashkent',
        'base_currency' => 'UZS',
        'status' => 'active',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'phone_verified_at' => 'datetime',
            'deletion_requested_at' => 'datetime',
            'last_login_at' => 'datetime',
            'password' => 'hashed',
            'status' => UserStatus::class,
        ];
    }

    /**
     * The users table has no remember_token column (token-based API).
     */
    public function getRememberTokenName(): string
    {
        return '';
    }
}
