<?php

declare(strict_types=1);

namespace App\Modules\Memory\Embeddings;

interface EmbeddingProvider
{
    public function enabled(): bool;

    /**
     * @param  list<string>  $texts
     * @return list<list<float>> one vector per text, same order
     *
     * @throws EmbeddingsUnavailable
     */
    public function embed(array $texts, string $inputType = 'document'): array;
}
