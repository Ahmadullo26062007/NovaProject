<?php

declare(strict_types=1);

namespace App\Modules\Memory\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Jobs\EmbedNote;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\MemoryAccess;
use App\Modules\Memory\Support\NoteText;
use App\Modules\Memory\Support\VectorStore;
use App\Support\Audit\AuditLogger;
use App\Support\Models\ClientId;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Creates and edits notes (text and links; voice/document notes are created by StoreNoteFile and
 * edited here). The text is never written to logs or audit.
 */
final class SaveNote
{
    public const FIELDS = ['type', 'title', 'content', 'url', 'tags', 'is_pinned'];

    public function __construct(
        private readonly MemoryAccess $access,
        private readonly VectorStore $vectors,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated
     * @return array{0: Note, 1: bool}
     */
    public function create(User $user, array $attributes, ?string $id = null, string $actor = AuditLogger::ACTOR_USER): array
    {
        if (($existing = ClientId::existing(Note::class, $user, $id)) !== null) {
            return [$existing, false];
        }
        $this->access->assertAllowed($user);

        $note = DB::transaction(function () use ($user, $attributes, $id, $actor) {
            $note = new Note;
            if ($id !== null) {
                $note->id = $id;
            }
            $note->user_id = $user->id;
            $note->type = 'text';
            $note->tags = [];
            $note->is_pinned = false;
            $this->apply($note, $attributes);
            $note->save();
            $this->audit->record('note.created', userId: $user->id, subject: $note, actor: $actor);
            $this->queueEmbedding($note);

            return $note;
        });

        return [$note, true];
    }

    /**
     * @param  array<string, mixed>  $attributes  validated
     */
    public function update(User $user, Note $note, array $attributes, string $actor = AuditLogger::ACTOR_USER): Note
    {
        $this->access->assertAllowed($user);

        return DB::transaction(function () use ($user, $note, $attributes, $actor) {
            $this->apply($note, $attributes);
            $fields = array_keys($note->getDirty());
            $note->save();
            // Only which fields changed — never their (encrypted) values.
            $this->audit->record('note.updated', userId: $user->id, subject: $note, changes: ['fields' => $fields], actor: $actor);
            $this->queueEmbedding($note);

            return $note;
        });
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function apply(Note $note, array $attributes): void
    {
        $note->fill(array_intersect_key($attributes, array_flip(self::FIELDS)));
        if (array_key_exists('tags', $attributes)) {
            $note->tags = self::tags((array) $attributes['tags']);
        }
        if ($note->type === 'link' && ($note->url === null || $note->url === '')) {
            throw ValidationException::withMessages(['url' => __('validation.required', ['attribute' => 'url'])]);
        }
        if ($note->type === 'text' && trim((string) $note->content) === '' && trim((string) $note->title) === '') {
            throw ValidationException::withMessages(['content' => __('validation.required', ['attribute' => 'content'])]);
        }
    }

    /**
     * @param  array<int, mixed>  $tags
     * @return list<string>
     */
    public static function tags(array $tags): array
    {
        $clean = [];
        foreach ($tags as $tag) {
            $tag = str_replace(' ', '-', NoteText::normalize(ltrim(trim((string) $tag), '#')));
            if ($tag !== '' && ! in_array($tag, $clean, true)) {
                $clean[] = mb_substr($tag, 0, 30);
            }
        }

        return array_slice($clean, 0, 10);
    }

    public function queueEmbedding(Note $note): void
    {
        if ($this->vectors->enabled()) {
            EmbedNote::dispatch($note->id)->afterCommit();
        }
    }
}
