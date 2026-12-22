<?php

declare(strict_types=1);

namespace App\Modules\Sync\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Prunable;
use Illuminate\Support\Carbon;

/**
 * Outcome of one pushed offline mutation, keyed by (user, mutation id): a replay returns it.
 *
 * @property string $id
 * @property string $user_id
 * @property string $status
 * @property array<string, mixed> $result
 * @property Carbon $created_at
 */
final class SyncMutation extends Model
{
    use Prunable;

    public const UPDATED_AT = null;

    public $incrementing = false;

    protected $table = 'sync_mutations';

    protected $primaryKey = 'id';

    protected $keyType = 'string';

    /** Written with insertOrIgnore (query builder); nothing is mass-assigned through the model. */
    protected $guarded = ['*'];

    protected function casts(): array
    {
        return ['result' => 'array', 'created_at' => 'datetime'];
    }

    /**
     * @return Builder<self>
     */
    public function prunable(): Builder
    {
        return self::query()->where('created_at', '<', now()->subDays(30));
    }
}
