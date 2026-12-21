<?php

declare(strict_types=1);

namespace App\Modules\Goals\Http\Resources;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Support\GoalProgress;
use App\Modules\Identity\Models\User;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Goal
 */
final class GoalResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        /** @var User $user */
        $user = $request->user();

        return [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'type' => $this->type,
            'status' => $this->status,
            'progress_mode' => $this->progress_mode,
            'target_amount' => $this->target_amount_minor !== null && $this->currency !== null ? Amount::toDecimal($this->target_amount_minor, $this->currency) : null,
            'current_amount' => $this->currency !== null ? Amount::toDecimal($this->current_amount_minor, $this->currency) : null,
            'currency' => $this->currency,
            'wallet_id' => $this->wallet_id,
            'manual_progress' => $this->manual_progress,
            'starts_on' => $this->starts_on->toDateString(),
            'target_date' => $this->target_date?->toDateString(),
            'completed_at' => $this->completed_at?->toIso8601ZuluString(),
            'icon' => $this->icon,
            'color' => $this->color,
            'progress' => app(GoalProgress::class)->of($this->resource, $user),
            'milestones' => MilestoneResource::collection($this->whenLoaded('milestones')),
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
