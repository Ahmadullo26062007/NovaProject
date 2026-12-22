<?php

declare(strict_types=1);

namespace App\Support\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Base of every user-owned, offline-synchronised model (docs/DATABASE.md §1.1).
 *
 * - UUID v7 key (a client-generated id is accepted as-is).
 * - Soft deletes act as sync tombstones.
 * - "revision" is assigned by a Postgres trigger; it is re-read after each save so
 *   API responses always carry the current value. It is never mass-assignable.
 *
 * @property string $id
 * @property int $revision
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property Carbon|null $deleted_at
 */
abstract class SyncableModel extends Model
{
    use BelongsToUser, HasUuids, SoftDeletes;

    /** @use HasFactory<Factory<static>> */
    use HasFactory;

    /**
     * @var list<string>
     */
    protected $guarded = ['revision', 'revision_xid', 'user_id', 'created_at', 'updated_at', 'deleted_at'];

    protected static function booted(): void
    {
        $refresh = static function (self $model): void {
            $revision = DB::table($model->getTable())->where($model->getKeyName(), $model->getKey())->value('revision');
            $model->setAttribute('revision', (int) $revision);
            $model->syncOriginalAttribute('revision');
        };

        static::saved($refresh);
        static::deleted(static fn (self $model) => $model->isForceDeleting() ? null : $refresh($model));
        static::restored($refresh);
    }

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'revision' => 'integer',
        ];
    }
}
