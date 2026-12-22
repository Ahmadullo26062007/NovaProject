<?php

declare(strict_types=1);

namespace App\Modules\Habits\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * @property string $name
 * @property string $frequency daily|weekly
 * @property int $current_streak
 * @property int $longest_streak
 * @property string|null $description
 * @property string|null $icon
 * @property string|null $color
 * @property list<int>|null $weekdays ISO weekdays (1 = Monday), weekly habits only
 * @property int $target_per_day
 * @property string|null $reminder_time HH:MM:SS, the user's local time
 * @property bool $is_archived
 */
class Habit extends SyncableModel
{
    protected $table = 'habits';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'weekdays' => 'array',
            'target_per_day' => 'integer',
            'current_streak' => 'integer',
            'longest_streak' => 'integer',
            'is_archived' => 'boolean',
        ]);
    }

    /**
     * @return HasMany<HabitLog, $this>
     */
    public function logs(): HasMany
    {
        return $this->hasMany(HabitLog::class);
    }
}
