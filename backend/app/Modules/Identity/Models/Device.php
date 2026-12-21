<?php

declare(strict_types=1);

namespace App\Modules\Identity\Models;

use App\Modules\Identity\Enums\DevicePlatform;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * A client installation. Each device holds at most one active API token.
 *
 * @property string $id
 * @property string $user_id
 * @property DevicePlatform $platform
 * @property string|null $fcm_token
 * @property string|null $name
 * @property int|null $token_id
 * @property Carbon|null $last_seen_at
 */
final class Device extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $fillable = [
        'id', 'platform', 'name', 'app_version', 'os_version', 'locale', 'fcm_token',
    ];

    protected $hidden = ['fcm_token'];

    protected function casts(): array
    {
        return [
            'platform' => DevicePlatform::class,
            'last_seen_at' => 'datetime',
        ];
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
