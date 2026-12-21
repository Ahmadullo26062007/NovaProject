<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Resources;

use App\Modules\Planner\Models\Task;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Task
 */
final class TaskResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'status' => $this->status,
            'priority' => $this->priority,
            'scheduled_for' => $this->scheduled_for?->toDateString(),
            'due_at' => $this->due_at?->toIso8601ZuluString(),
            'all_day' => $this->all_day,
            'completed_at' => $this->completed_at?->toIso8601ZuluString(),
            'goal_id' => $this->goal_id,
            'recurrence_rule' => $this->recurrence_rule,
            'recurrence_parent_id' => $this->recurrence_parent_id,
            'is_recurring' => $this->recurrence_rule !== null || $this->recurrence_parent_id !== null,
            'sort_order' => $this->sort_order,
            'source' => $this->source,
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
