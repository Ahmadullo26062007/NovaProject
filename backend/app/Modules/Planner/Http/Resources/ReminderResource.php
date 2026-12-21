<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Resources;

use App\Modules\Planner\Models\Reminder;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Reminder
 */
final class ReminderResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'body' => $this->body,
            'remind_at' => $this->remind_at->toIso8601ZuluString(),
            'status' => $this->status,
            'sent_at' => $this->sent_at?->toIso8601ZuluString(),
            'remindable_type' => $this->remindable_type,
            'remindable_id' => $this->remindable_id,
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
