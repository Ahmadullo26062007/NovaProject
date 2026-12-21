<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Http\Resources;

use App\Modules\Assistant\Models\AiPendingAction;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin AiPendingAction
 */
final class PendingActionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'conversation_id' => $this->conversation_id,
            'message_id' => $this->message_id,
            'tool_name' => $this->tool_name,
            'status' => $this->effectiveStatus(),
            'summary' => $this->summary,
            'payload' => $this->payload,
            'result' => $this->result,
            'expires_at' => $this->expires_at->toIso8601ZuluString(),
            'decided_at' => $this->decided_at?->toIso8601ZuluString(),
            'executed_at' => $this->executed_at?->toIso8601ZuluString(),
            'created_at' => $this->created_at->toIso8601ZuluString(),
        ];
    }
}
