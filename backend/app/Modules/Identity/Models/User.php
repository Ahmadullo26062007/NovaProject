<?php

declare(strict_types=1);

namespace App\Modules\Identity\Models;

use App\Modules\Identity\Enums\IdentifierType;
use App\Modules\Identity\Enums\UserStatus;
use App\Modules\Identity\Support\Identifier;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Carbon;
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
 * @property Carbon|null $email_verified_at
 * @property Carbon|null $phone_verified_at
 * @property Carbon|null $last_login_at
 * @property string $password
 * @property string|null $avatar_path
 * @property Carbon|null $deletion_requested_at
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

    /**
     * @return HasMany<Device, $this>
     */
    public function devices(): HasMany
    {
        return $this->hasMany(Device::class);
    }

    /**
     * A user is verified once they proved control of at least one identifier.
     */
    public function isVerified(): bool
    {
        return $this->email_verified_at !== null || $this->phone_verified_at !== null;
    }

    public function markIdentifierVerified(Identifier $identifier): void
    {
        match ($identifier->type) {
            IdentifierType::Email => $this->email_verified_at ??= now(),
            IdentifierType::Phone => $this->phone_verified_at ??= now(),
        };
    }
}
