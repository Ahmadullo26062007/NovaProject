<?php

declare(strict_types=1);

namespace App\Support\Models;

use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;

/**
 * Offline clients create records with their own UUIDs and may retry. A known id of the same
 * user means "already done" (return the existing record); an id owned by someone else is a
 * conflict that reveals nothing about the other record.
 */
final class ClientId
{
    /**
     * @template T of SyncableModel
     *
     * @param  class-string<T>  $model
     * @return T|null
     */
    public static function existing(string $model, User $user, ?string $id): ?SyncableModel
    {
        if ($id === null) {
            return null;
        }

        $existing = $model::query()->withTrashed()->find($id);

        if ($existing !== null && $existing->user_id !== $user->id) {
            throw new ApiException(ErrorCode::Conflict);
        }

        return $existing;
    }
}
