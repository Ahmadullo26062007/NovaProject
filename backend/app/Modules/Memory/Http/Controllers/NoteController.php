<?php

declare(strict_types=1);

namespace App\Modules\Memory\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Actions\DeleteNote;
use App\Modules\Memory\Actions\SaveNote;
use App\Modules\Memory\Actions\StoreNoteFile;
use App\Modules\Memory\Http\Requests\NoteFileRequest;
use App\Modules\Memory\Http\Requests\NoteRequest;
use App\Modules\Memory\Http\Resources\NoteResource;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\MemoryAccess;
use App\Modules\Memory\Support\MemorySearch;
use App\Modules\Memory\Support\NoteFiles;
use App\Modules\Memory\Support\VectorStore;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\ChecksRevision;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class NoteController
{
    use ChecksRevision, PaginatesCursor;

    public function index(Request $request, MemoryAccess $access): JsonResponse
    {
        $f = $request->validate([
            'filter.tag' => ['sometimes', 'string', 'max:30'],
            'filter.pinned' => ['sometimes', 'boolean'],
            'filter.type' => ['sometimes', 'in:text,link,voice,document'],
        ])['filter'] ?? [];
        /** @var User $user */
        $user = $request->user();

        $notes = Note::query()->ownedBy($user)
            ->when(isset($f['tag']), fn ($q) => $q->whereJsonContains('tags', SaveNote::tags([$f['tag']])[0] ?? ''))
            ->when(isset($f['pinned']), fn ($q) => $q->where('is_pinned', (bool) $f['pinned']))
            ->when(isset($f['type']), fn ($q) => $q->where('type', $f['type']))
            ->orderByDesc('is_pinned')->orderByDesc('updated_at')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(NoteResource::collection($notes->items()), $notes, [
            'plan_allows' => $access->allowed($user),
        ]);
    }

    public function store(NoteRequest $request, SaveNote $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        [$note, $created] = $save->create($user, $request->noteAttributes(), $request->input('id'));

        return $created ? ApiResponse::created(new NoteResource($note)) : ApiResponse::success(new NoteResource($note));
    }

    public function storeFile(NoteFileRequest $request, StoreNoteFile $store): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        /** @var UploadedFile $file */
        $file = $request->file('file');
        [$note, $created] = $store($user, $file, $request->noteAttributes(), $request->input('id'), $request->input('kind'));

        return $created ? ApiResponse::created(new NoteResource($note)) : ApiResponse::success(new NoteResource($note));
    }

    /**
     * A short-lived link to the file (players and viewers open it directly).
     */
    public function file(Note $note, NoteFiles $files): JsonResponse
    {
        if ($note->file_path === null) {
            throw new ApiException(ErrorCode::NotFound);
        }

        return ApiResponse::success([
            'url' => $files->signedUrl($note),
            'mime_type' => $note->mime_type,
            'size_bytes' => $note->size_bytes,
            'expires_at' => now()->addMinutes((int) config('nova.memory.files.url_minutes'))->toIso8601String(),
        ]);
    }

    public function download(string $noteId, NoteFiles $files): StreamedResponse
    {
        // No user here (signed URL): the signature covers the id; deleted notes have no file.
        $model = Note::query()->withoutGlobalScopes()->select(['id', 'file_path', 'mime_type', 'type'])->whereNull('deleted_at')->find($noteId);
        if ($model === null || $model->file_path === null || ! $files->disk()->exists($model->file_path)) {
            throw new ApiException(ErrorCode::NotFound);
        }

        // Audio, images and PDF open in place; anything else downloads. Never sniffed as HTML.
        $inline = $model->type === 'voice' || str_starts_with((string) $model->mime_type, 'image/') || $model->mime_type === 'application/pdf';
        $name = 'nova-'.$model->type.'.'.pathinfo($model->file_path, PATHINFO_EXTENSION);

        return $files->disk()->response($model->file_path, $name, [
            'Content-Type' => (string) $model->mime_type,
            'X-Content-Type-Options' => 'nosniff',
            'Content-Security-Policy' => "default-src 'none'; sandbox",
            'Cache-Control' => 'private, max-age=600',
        ], $inline ? 'inline' : 'attachment');
    }

    public function show(Note $note): JsonResponse
    {
        return ApiResponse::success(new NoteResource($note));
    }

    public function update(NoteRequest $request, Note $note, SaveNote $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($note, $request->input('base_revision'), NoteResource::class);

        return ApiResponse::success(new NoteResource($save->update($user, $note, $request->noteAttributes())));
    }

    public function destroy(Request $request, Note $note, DeleteNote $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($note, $request->query('base_revision'), NoteResource::class);
        $delete($user, $note);

        return ApiResponse::noContent();
    }

    public function search(Request $request, MemorySearch $search, VectorStore $vectors): JsonResponse
    {
        $input = $request->validate([
            'q' => ['required', 'string', 'min:2', 'max:200'],
            'tag' => ['sometimes', 'string', 'max:30'],
            'limit' => ['sometimes', 'integer', 'between:1,50'],
        ]);
        /** @var User $user */
        $user = $request->user();
        $tag = isset($input['tag']) ? (SaveNote::tags([$input['tag']])[0] ?? null) : null;
        $hits = $search->search($user, $input['q'], (int) ($input['limit'] ?? 20), $tag);

        return ApiResponse::success(
            array_map(fn (array $hit) => [
                'note' => (new NoteResource($hit['note']))->resolve($request),
                'match' => $hit['match'],
                'snippet' => $hit['snippet'],
            ], $hits),
            meta: ['mode' => $vectors->enabled() ? 'semantic' : 'keyword'],
        );
    }

    /**
     * The user's tags with counts, most used first.
     */
    public function tags(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $rows = DB::select(
            'SELECT tag, count(*) AS count FROM notes, jsonb_array_elements_text(tags) AS tag
             WHERE user_id = ? AND deleted_at IS NULL GROUP BY tag ORDER BY count DESC, tag LIMIT 100',
            [$user->id],
        );

        return ApiResponse::success(array_map(fn ($r) => ['tag' => (string) $r->tag, 'count' => (int) $r->count], $rows));
    }
}
