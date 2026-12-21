<?php

declare(strict_types=1);

namespace App\Modules\Goals\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * @property string $goal_id
 * @property string $title
 * @property bool $is_completed
 */
class GoalMilestone extends SyncableModel
{
    protected $table = 'goal_milestones';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'target_date' => 'date',
            'is_completed' => 'boolean',
            'completed_at' => 'datetime',
            'sort_order' => 'integer',
        ]);
    }

    /**
     * @return BelongsTo<Goal, $this>
     */
    public function goal(): BelongsTo
    {
        return $this->belongsTo(Goal::class);
    }
}
