<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\UserStatus;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * Starts the grace period; nova:accounts:purge hard-deletes everything afterwards.
 * Other devices are signed out; the current one stays so the user can still restore.
 */
final class RequestAccountDeletion
{
    public function __construct(private readonly AuditLogger $audit) {}

    /**
     * @param  int|null  $keepTokenId  Token that stays valid (the caller's device).
     */
    public function __invoke(User $user, string $password, ?int $keepTokenId = null): void
    {
        if (! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['password' => __('auth.password')]);
        }

        DB::transaction(function () use ($user, $keepTokenId) {
            $user->forceFill([
                'status' => UserStatus::PendingDeletion,
                'deletion_requested_at' => now(),
            ])->save();

            $user->tokens()->when($keepTokenId !== null, fn ($q) => $q->whereKeyNot($keepTokenId))->delete();

            $this->audit->record('account.deletion_requested', userId: $user->id, subject: $user);
        });
    }
}
