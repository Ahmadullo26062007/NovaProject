<?php

declare(strict_types=1);

namespace App\Modules\Planner\Models;

use App\Modules\Goals\Models\Goal;
use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property string $title
 * @property string $status pending|in_progress|completed|cancelled
 * @property string $priority low|medium|high|urgent
 * @property Carbon|null $scheduled_for
 * @property Carbon|null $due_at
 * @property string|null $goal_id
 * @property Carbon|null $completed_at
 * @property string|null $description
 * @property bool $all_day
 * @property string|null $recurrence_rule
 * @property string|null $recurrence_parent_id
 * @property int $sort_order
 * @property string $source manual|ai|recurring
 */
class Task extends SyncableModel
{
    protected $table = 'tasks';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'scheduled_for' => 'date',
            'due_at' => 'datetime',
            'all_day' => 'boolean',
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

    /**
     * @return BelongsTo<Task, $this>
     */
    public function recurrenceParent(): BelongsTo
    {
        return $this->belongsTo(Task::class, 'recurrence_parent_id');
    }
}
