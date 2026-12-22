<?php

declare(strict_types=1);

namespace App\Modules\Habits\Http\Resources;

use App\Modules\Habits\Models\Habit;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Habit
 */
final class HabitResource extends JsonResource
{
    /**
     * Live stats (HabitStats); absent in the sync feed.
     *
     * @var array<string, mixed>|null
     */
    private ?array $stats = null;

    /**
     * @param  array<string, mixed>  $stats
     */
    public static function withStats(Habit $habit, array $stats): self
    {
        $resource = new self($habit);
        $resource->stats = $stats;

        return $resource;
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'description' => $this->description,
            'icon' => $this->icon,
            'color' => $this->color,
            'frequency' => $this->frequency,
            'weekdays' => $this->weekdays,
            'target_per_day' => $this->target_per_day,
            'reminder_time' => $this->reminder_time === null ? null : substr((string) $this->reminder_time, 0, 5),
            'is_archived' => $this->is_archived,
            // Live values when stats are attached; otherwise the last stored ones.
            'current_streak' => $this->stats['current_streak'] ?? $this->current_streak,
            'longest_streak' => $this->stats['longest_streak'] ?? $this->longest_streak,
            'today' => $this->when($this->stats !== null, fn () => $this->stats['today'] ?? null),
            'completion_rate_30d' => $this->when($this->stats !== null, fn () => $this->stats['completion_rate_30d'] ?? null),
            'days' => $this->when($this->stats !== null, fn () => $this->stats['days'] ?? []),
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
