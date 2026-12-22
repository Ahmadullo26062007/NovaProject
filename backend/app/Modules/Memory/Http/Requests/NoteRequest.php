<?php

declare(strict_types=1);

namespace App\Modules\Memory\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Text and link notes, and edits of any note. Voice and document notes are created with a file
 * (NoteFileRequest); their type and file cannot change afterwards.
 */
final class NoteRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $creating = $this->isMethod('POST');

        return [
            'id' => ['sometimes', 'uuid'],
            'type' => [$creating ? 'sometimes' : 'prohibited', Rule::in(['text', 'link'])],
            'title' => ['sometimes', 'nullable', 'string', 'max:200'],
            'content' => ['sometimes', 'nullable', 'string', 'max:'.(int) config('nova.memory.max_content')],
            'url' => ['sometimes', 'nullable', 'url:http,https', 'max:2048'],
            'tags' => ['sometimes', 'array', 'max:10'],
            'tags.*' => ['string', 'max:30'],
            'is_pinned' => ['sometimes', 'boolean'],
            'base_revision' => ['sometimes', 'nullable', 'integer'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function noteAttributes(): array
    {
        return collect($this->validated())->except(['id', 'base_revision'])->all();
    }
}
