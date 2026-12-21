<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * Changes the password and signs out every other device (the current one stays signed in).
 */
final class ChangePassword
{
    public function __construct(private readonly AuditLogger $audit) {}

    /**
     * @param  int|null  $keepTokenId  Token that stays valid (the caller's device).
     */
    public function __invoke(User $user, string $current, string $new, ?int $keepTokenId = null): void
    {
        if (! Hash::check($current, $user->password)) {
            throw ValidationException::withMessages(['current_password' => __('auth.password')]);
        }

        DB::transaction(function () use ($user, $new, $keepTokenId) {
            $user->password = $new;
            $user->save();

            $user->tokens()->when($keepTokenId !== null, fn ($q) => $q->whereKeyNot($keepTokenId))->delete();

            $this->audit->record('auth.password_changed', userId: $user->id, subject: $user);
        });
    }
}
