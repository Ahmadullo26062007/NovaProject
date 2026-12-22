<?php

declare(strict_types=1);

namespace App\Modules\Memory\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;

/**
 * @property string $type text|voice|document|link
 * @property string|null $title
 * @property string|null $content Encrypted at rest.
 * @property string|null $url
 * @property list<string> $tags
 * @property bool $is_pinned
 * @property string|null $content_hash HMAC of the embedded text (never the text).
 * @property Carbon|null $embedded_at
 */
class Note extends SyncableModel
{
    /**
     * Everything except the pgvector column: a 1024-dim vector is not loaded with every note.
     */
    public const COLUMNS = [
        'id', 'user_id', 'type', 'title', 'content', 'url', 'file_path', 'mime_type', 'size_bytes', 'tags', 'is_pinned',
        'revision', 'revision_xid', 'created_at', 'updated_at', 'deleted_at', 'content_hash', 'embedded_at',
    ];

    protected $table = 'notes';

    protected $guarded = ['revision', 'revision_xid', 'user_id', 'created_at', 'updated_at', 'deleted_at', 'content_hash', 'embedded_at', 'embedding'];

    protected $hidden = ['content_hash'];

    protected static function booted(): void
    {
        parent::booted();
        static::addGlobalScope('without_embedding', function (Builder $query) {
            if ($query->getQuery()->columns === null) {
                $query->select(array_map(fn (string $c) => 'notes.'.$c, self::COLUMNS));
            }
        });
    }

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'content' => 'encrypted',
            'tags' => 'array',
            'is_pinned' => 'boolean',
            'size_bytes' => 'integer',
            'embedded_at' => 'datetime',
        ]);
    }
}
