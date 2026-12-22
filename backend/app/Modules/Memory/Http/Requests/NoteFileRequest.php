<?php

declare(strict_types=1);

namespace App\Modules\Memory\Http\Requests;

use App\Modules\Memory\Support\NoteFiles;
use Illuminate\Foundation\Http\FormRequest;

/**
 * multipart/form-data: a voice recording or a document, with optional note fields.
 */
final class NoteFileRequest extends FormRequest
{
    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        // In-app recordings on Android come in an MP4 container that is detected as video/mp4;
        // that is accepted only for kind=voice and stored as audio/mp4.
        $mimes = NoteFiles::allowedMimes();
        if ($this->input('kind') === 'voice') {
            $mimes[] = NoteFiles::MP4_RECORDING;
        }

        return [
            'id' => ['sometimes', 'uuid'],
            'kind' => ['sometimes', 'in:voice,document'],
            // `mimetypes` checks the detected content type, so a renamed file is caught.
            'file' => ['required', 'file', 'max:'.(int) config('nova.memory.files.max_kb'), 'mimetypes:'.implode(',', $mimes)],
            'title' => ['sometimes', 'nullable', 'string', 'max:200'],
            'content' => ['sometimes', 'nullable', 'string', 'max:'.(int) config('nova.memory.max_content')],
            'tags' => ['sometimes', 'array', 'max:10'],
            'tags.*' => ['string', 'max:30'],
            'is_pinned' => ['sometimes', 'boolean'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function noteAttributes(): array
    {
        return collect($this->validated())->except(['id', 'file', 'kind'])->all();
    }
}
