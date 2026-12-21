<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use App\Modules\Identity\Models\DataExport;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\URL;

/**
 * @mixin DataExport
 */
final class DataExportResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $downloadable = $this->status === 'ready' && $this->expires_at?->isFuture();

        return [
            'id' => $this->id,
            'status' => $downloadable || $this->status !== 'ready' ? $this->status : 'expired',
            'size_bytes' => $this->size_bytes,
            'expires_at' => $this->expires_at?->toIso8601ZuluString(),
            'created_at' => $this->created_at->toIso8601ZuluString(),
            // Short-lived capability URL: usable by a download manager without the bearer token.
            'download_url' => $downloadable
                ? URL::temporarySignedRoute('account.exports.download', now()->addMinutes(15), ['export' => $this->id])
                : null,
        ];
    }
}
