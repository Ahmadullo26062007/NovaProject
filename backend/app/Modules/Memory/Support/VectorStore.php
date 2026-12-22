<?php

declare(strict_types=1);

namespace App\Modules\Memory\Support;

use App\Modules\Memory\Embeddings\EmbeddingProvider;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * pgvector access for notes.embedding. Vectors are sent as text literals ('[0.1,0.2,…]') with
 * bindings, never interpolated.
 */
final class VectorStore
{
    private static ?bool $column = null;

    public function __construct(private readonly EmbeddingProvider $provider) {}

    /**
     * Semantic search is on when pgvector holds the column and a provider is configured.
     */
    public function enabled(): bool
    {
        return $this->provider->enabled() && self::hasColumn();
    }

    public static function hasColumn(): bool
    {
        return self::$column ??= Schema::hasColumn('notes', 'embedding');
    }

    /**
     * Test hook: the column check is cached per process.
     */
    public static function forget(): void
    {
        self::$column = null;
    }

    /**
     * @param  list<float>  $vector
     */
    public function store(string $noteId, array $vector, string $hash): void
    {
        DB::update(
            'UPDATE notes SET embedding = ?::vector, content_hash = ?, embedded_at = now() WHERE id = ?',
            [self::literal($vector), $hash, $noteId],
        );
    }

    /**
     * @param  list<float>  $query
     * @return array<string, float> note id => cosine similarity, best first
     */
    public function nearest(string $userId, array $query, int $limit, float $minSimilarity): array
    {
        $literal = self::literal($query);
        $rows = DB::select(
            'SELECT id, 1 - (embedding <=> ?::vector) AS similarity FROM notes
             WHERE user_id = ? AND deleted_at IS NULL AND embedding IS NOT NULL
             ORDER BY embedding <=> ?::vector LIMIT ?',
            [$literal, $userId, $literal, $limit],
        );
        $out = [];
        foreach ($rows as $row) {
            if ((float) $row->similarity >= $minSimilarity) {
                $out[(string) $row->id] = (float) $row->similarity;
            }
        }

        return $out;
    }

    /**
     * @param  list<float>  $vector
     */
    private static function literal(array $vector): string
    {
        return '['.implode(',', array_map(fn (float $v) => sprintf('%.7F', $v), $vector)).']';
    }
}
