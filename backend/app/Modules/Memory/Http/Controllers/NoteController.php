<?php

declare(strict_types=1);

namespace App\Modules\Memory\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Actions\DeleteNote;
use App\Modules\Memory\Actions\SaveNote;
use App\Modules\Memory\Http\Requests\NoteRequest;
use App\Modules\Memory\Http\Resources\NoteResource;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\MemoryAccess;
use App\Modules\Memory\Support\MemorySearch;
use App\Modules\Memory\Support\VectorStore;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\ChecksRevision;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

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
