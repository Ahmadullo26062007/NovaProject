<?php

declare(strict_types=1);

namespace App\Modules\Memory\Embeddings;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Factory as Http;

/**
 * Voyage AI embeddings (POST /v1/embeddings). Never logs the texts or the key.
 */
final class VoyageEmbeddings implements EmbeddingProvider
{
    public function __construct(
        private readonly Http $http,
        private readonly string $apiKey,
        private readonly string $model,
        private readonly string $url,
        private readonly int $dimensions,
        private readonly int $timeout = 10,
    ) {}

    public function enabled(): bool
    {
        return $this->apiKey !== '';
    }

    public function embed(array $texts, string $inputType = 'document'): array
    {
        if ($texts === []) {
            return [];
        }
        try {
            $response = $this->http->withToken($this->apiKey)->acceptJson()->timeout($this->timeout)->post($this->url, [
                'input' => $texts,
                'model' => $this->model,
                'input_type' => $inputType,
                'output_dimension' => $this->dimensions,
            ]);
        } catch (ConnectionException) {
            throw new EmbeddingsUnavailable('Embeddings provider unreachable.');
        }
        if (! $response->successful()) {
            throw new EmbeddingsUnavailable("Embeddings provider answered {$response->status()}.");
        }

        $vectors = [];
        foreach ((array) $response->json('data') as $item) {
            $embedding = array_map(floatval(...), (array) ($item['embedding'] ?? []));
            if (count($embedding) !== $this->dimensions) {
                throw new EmbeddingsUnavailable('Unexpected embedding size.');
            }
            $vectors[(int) ($item['index'] ?? count($vectors))] = $embedding;
        }
        ksort($vectors);
        if (count($vectors) !== count($texts)) {
            throw new EmbeddingsUnavailable('Embedding count mismatch.');
        }

        return array_values($vectors);
    }
}
