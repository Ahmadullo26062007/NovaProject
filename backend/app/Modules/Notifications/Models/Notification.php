<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Notification history (push + in-app).
 *
 * @property string $id
 * @property string $type
 * @property string $title
 * @property string|null $body
 * @property array<string, mixed>|null $data
 * @property Carbon|null $read_at
 */
class Notification extends Model
{
    use BelongsToUser, HasUuids;

    public const UPDATED_AT = null;

    protected $table = 'notifications';

    protected $guarded = ['id', 'user_id'];

    protected function casts(): array
    {
        return [
            'data' => 'array',
            'read_at' => 'datetime',
            'sent_at' => 'datetime',
        ];
    }
}
