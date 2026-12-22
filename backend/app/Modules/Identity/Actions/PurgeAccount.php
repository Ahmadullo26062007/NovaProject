<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\Storage;

/**
 * Irreversibly deletes a user: every owned row goes via ON DELETE CASCADE, files are removed.
 * Audit rows keep the event with user_id set to NULL (no personal data left).
 */
final class PurgeAccount
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user): void
    {
        $id = $user->id;

        Storage::disk(config('nova.account.avatar_disk'))->deleteDirectory("avatars/{$id}");
        Storage::disk(config('nova.account.export_disk'))->deleteDirectory("exports/{$id}");
        Storage::disk(config('nova.memory.files.disk'))->deleteDirectory("notes/{$id}"); // voice/document notes

        $user->delete();

        $this->audit->record('account.purged', actor: AuditLogger::ACTOR_SYSTEM);
    }
}
