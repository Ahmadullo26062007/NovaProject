<?php

declare(strict_types=1);

namespace App\Modules\Memory\Embeddings;

/**
 * No provider configured: semantic search is off, keyword search is used.
 */
final class NullEmbeddings implements EmbeddingProvider
{
    public function enabled(): bool
    {
        return false;
    }

    public function embed(array $texts, string $inputType = 'document'): array
    {
        throw new EmbeddingsUnavailable('No embeddings provider configured.');
    }
}
