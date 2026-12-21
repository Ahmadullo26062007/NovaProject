<?php

declare(strict_types=1);

namespace App\Modules\Planner\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use Illuminate\Support\Carbon;

/**
 * @property string $title
 * @property Carbon $remind_at
 * @property string $status scheduled|sent|cancelled|failed
 * @property Carbon|null $sent_at
 * @property string|null $body
 * @property string|null $remindable_type
 * @property string|null $remindable_id
 */
class Reminder extends SyncableModel
{
    protected $table = 'reminders';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'remind_at' => 'datetime',
            'sent_at' => 'datetime',
        ]);
    }

    /**
     * @return MorphTo<Model, $this>
     */
    public function remindable(): MorphTo
    {
        return $this->morphTo();
    }
}
