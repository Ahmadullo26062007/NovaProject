<?php

declare(strict_types=1);

namespace App\Modules\Identity\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $status queued|processing|ready|failed|expired
 * @property string|null $file_path
 * @property int|null $size_bytes
 * @property Carbon|null $expires_at
 * @property Carbon $created_at
 */
class DataExport extends Model
{
    use BelongsToUser, HasUuids;

    protected $guarded = ['id', 'user_id'];

    protected function casts(): array
    {
        return [
            'size_bytes' => 'integer',
            'expires_at' => 'datetime',
        ];
    }
}
