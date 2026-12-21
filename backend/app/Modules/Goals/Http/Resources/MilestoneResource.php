<?php

declare(strict_types=1);

namespace App\Modules\Goals\Http\Resources;

use App\Modules\Goals\Models\GoalMilestone;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin GoalMilestone
 */
final class MilestoneResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'goal_id' => $this->goal_id,
            'title' => $this->title,
            'target_date' => $this->target_date?->toDateString(),
            'is_completed' => $this->is_completed,
            'completed_at' => $this->completed_at?->toIso8601ZuluString(),
            'sort_order' => $this->sort_order,
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
