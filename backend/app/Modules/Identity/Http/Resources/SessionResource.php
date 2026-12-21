<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use App\Modules\Identity\Models\Device;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Device
 */
final class SessionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $currentTokenId = $request->user()?->currentAccessToken()?->getKey();

        return [
            'id' => $this->id,
            'platform' => $this->platform->value,
            'name' => $this->name,
            'app_version' => $this->app_version,
            'last_seen_at' => $this->last_seen_at?->toIso8601ZuluString(),
            'current' => $this->token_id !== null && $this->token_id === $currentTokenId,
        ];
    }
}
