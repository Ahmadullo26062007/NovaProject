<?php

declare(strict_types=1);

namespace App\Modules\Memory\Http\Resources;

use App\Modules\Memory\Models\Note;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Note
 */
final class NoteResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'title' => $this->title,
            'content' => $this->content,
            'url' => $this->url,
            // Voice/document notes: what the file is; the bytes come from GET /notes/{id}/file.
            'file' => $this->file_path === null ? null : ['mime_type' => $this->mime_type, 'size_bytes' => $this->size_bytes],
            'tags' => $this->tags,
            'is_pinned' => $this->is_pinned,
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
            'deleted_at' => $this->deleted_at?->toIso8601String(),
        ];
    }
}
