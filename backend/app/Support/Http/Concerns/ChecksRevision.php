<?php

declare(strict_types=1);

namespace App\Support\Http\Concerns;

use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Models\SyncableModel;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Optimistic concurrency for offline clients: when the request carries base_revision and the
 * server copy has moved on, the change is refused with 409 and the current server record.
 */
trait ChecksRevision
{
    /**
     * @param  class-string<JsonResource>  $resource
     */
    protected function assertRevision(SyncableModel $model, mixed $baseRevision, string $resource): void
    {
        if ($baseRevision === null || $baseRevision === '') {
            return;
        }

        if ((int) $baseRevision !== $model->revision) {
            throw new ApiException(ErrorCode::Conflict, details: [
                'server_revision' => $model->revision,
                'server_record' => (new $resource($model))->resolve(request()),
            ]);
        }
    }
}
