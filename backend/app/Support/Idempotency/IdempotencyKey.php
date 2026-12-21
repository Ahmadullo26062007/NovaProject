<?php

declare(strict_types=1);

namespace App\Support\Idempotency;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\MassPrunable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Stored result of a request sent with an Idempotency-Key (composite PK: user_id + key).
 *
 * @property string $user_id
 * @property string $key
 * @property string $request_hash
 * @property int $status_code
 * @property string $response Raw JSON body
 * @property Carbon $expires_at
 */
final class IdempotencyKey extends Model
{
    use MassPrunable;

    public $incrementing = false;

    protected $primaryKey = null;

    public const UPDATED_AT = null;

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status_code' => 'integer',
            'expires_at' => 'datetime',
        ];
    }

    /**
     * @return Builder<self>
     */
    public function prunable(): Builder
    {
        return self::query()->where('expires_at', '<', now());
    }
}
