<?php

declare(strict_types=1);

namespace App\Modules\Habits\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property string $habit_id
 * @property Carbon $logged_on
 * @property int $count
 * @property string|null $note
 */
class HabitLog extends SyncableModel
{
    protected $table = 'habit_logs';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'logged_on' => 'date',
            'count' => 'integer',
        ]);
    }

    /**
     * @return BelongsTo<Habit, $this>
     */
    public function habit(): BelongsTo
    {
        return $this->belongsTo(Habit::class);
    }
}
