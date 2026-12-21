<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Http\Resources;

use App\Modules\Assistant\Models\AiMessage;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Only what the chat shows: tool traffic, provider blocks and token counts stay on the server.
 *
 * @mixin AiMessage
 */
final class MessageResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'conversation_id' => $this->conversation_id,
            'role' => $this->role,
            'content' => $this->content,
            'pending_actions' => PendingActionResource::collection($this->whenLoaded('pendingActions')),
            'created_at' => $this->created_at->toIso8601ZuluString(),
        ];
    }
}
