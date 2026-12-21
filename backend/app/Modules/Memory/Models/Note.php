<?php

declare(strict_types=1);

namespace App\Modules\Memory\Models;

use App\Support\Models\SyncableModel;

/**
 * @property string $type text|voice|document|link
 * @property string|null $title
 * @property string|null $content Encrypted at rest.
 * @property list<string> $tags
 */
class Note extends SyncableModel
{
    protected $table = 'notes';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'content' => 'encrypted',
            'tags' => 'array',
            'is_pinned' => 'boolean',
            'size_bytes' => 'integer',
        ]);
    }
}
