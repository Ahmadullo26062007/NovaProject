<?php

declare(strict_types=1);

namespace App\Modules\Memory\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\MemoryAccess;
use App\Modules\Memory\Support\NoteFiles;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Models\ClientId;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;

/**
 * Voice and document notes: the file goes to the private memory disk under a random name; the
 * type (voice|document) and MIME type come from the detected content. Title, caption and tags
 * are ordinary note fields (searchable, editable later).
 */
final class StoreNoteFile
{
    public function __construct(
        private readonly MemoryAccess $access,
        private readonly NoteFiles $files,
        private readonly SaveNote $save,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated title/content/tags/is_pinned
     * @return array{0: Note, 1: bool}
     */
    public function __invoke(User $user, UploadedFile $file, array $attributes, ?string $id = null, ?string $kind = null): array
    {
        if (($existing = ClientId::existing(Note::class, $user, $id)) !== null) {
            return [$existing, false];
        }
        $this->access->assertAllowed($user);

        [$type, $mime] = $this->files->classify((string) $file->getMimeType(), $kind);
        $size = (int) $file->getSize();
        if ($this->files->usedBytes($user) + $size > $this->files->quotaBytes()) {
            throw new ApiException(ErrorCode::PlanLimitReached, __('memory.storage_full'), ['limit' => 'memory_storage_mb', 'allowed' => (int) config('nova.memory.files.quota_mb')]);
        }

        $path = $this->files->store($user, $file);

        try {
            $note = DB::transaction(function () use ($user, $attributes, $id, $type, $mime, $size, $path) {
                $note = new Note;
                if ($id !== null) {
                    $note->id = $id;
                }
                $note->user_id = $user->id;
                $note->type = $type;
                $note->tags = SaveNote::tags((array) ($attributes['tags'] ?? []));
                $note->is_pinned = (bool) ($attributes['is_pinned'] ?? false);
                $note->title = $attributes['title'] ?? null;
                $note->content = $attributes['content'] ?? null;
                $note->forceFill(['file_path' => $path, 'mime_type' => $mime, 'size_bytes' => $size]);
                $note->save();
                // Type and size only: the file name and content never reach the audit log.
                $this->audit->record('note.created', userId: $user->id, subject: $note, changes: ['new' => ['type' => $type, 'size_bytes' => $size]]);

                return $note;
            });
        } catch (\Throwable $e) {
            $this->files->delete($path); // no orphan file when the row could not be written
            throw $e;
        }

        $this->save->queueEmbedding($note);

        return [$note, true];
    }
}
