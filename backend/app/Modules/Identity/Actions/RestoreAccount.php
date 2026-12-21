<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\UserStatus;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;

final class RestoreAccount
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user): void
    {
        if ($user->status !== UserStatus::PendingDeletion) {
            return;
        }

        $user->forceFill(['status' => UserStatus::Active, 'deletion_requested_at' => null])->save();
        $this->audit->record('account.restored', userId: $user->id, subject: $user);
    }
}
