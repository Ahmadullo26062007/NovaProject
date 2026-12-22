<?php

declare(strict_types=1);

namespace App\Modules\Memory\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Models\Note;
use App\Support\Audit\AuditLogger;

final class DeleteNote
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user, Note $note, string $actor = AuditLogger::ACTOR_USER): void
    {
        $note->delete();
        $this->audit->record('note.deleted', userId: $user->id, subject: $note, actor: $actor);
    }
}
