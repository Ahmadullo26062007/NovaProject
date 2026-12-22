<?php

declare(strict_types=1);

namespace App\Modules\Memory\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\NoteFiles;
use App\Support\Audit\AuditLogger;

/**
 * Soft-deletes the note (the change feed needs the tombstone) and removes its file right away:
 * a deleted recording or document is not kept around.
 */
final class DeleteNote
{
    public function __construct(private readonly AuditLogger $audit, private readonly NoteFiles $files) {}

    public function __invoke(User $user, Note $note, string $actor = AuditLogger::ACTOR_USER): void
    {
        $path = $note->file_path;
        $note->forceFill(['file_path' => null]);
        $note->delete();
        $this->files->delete($path);
        $this->audit->record('note.deleted', userId: $user->id, subject: $note, actor: $actor);
    }
}
