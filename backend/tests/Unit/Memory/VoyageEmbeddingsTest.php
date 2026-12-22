<?php

declare(strict_types=1);

namespace Tests\Unit\Memory;

use App\Modules\Memory\Embeddings\EmbeddingProvider;
use App\Modules\Memory\Embeddings\EmbeddingsUnavailable;
use App\Modules\Memory\Embeddings\NullEmbeddings;
use App\Modules\Memory\Embeddings\VoyageEmbeddings;
use App\Modules\Memory\Support\NoteText;
use Illuminate\Http\Client\Factory;
use Illuminate\Http\Client\Request;
use Tests\TestCase;

final class VoyageEmbeddingsTest extends TestCase
{
    private function voyage(Factory $http, int $dims = 3): VoyageEmbeddings
    {
        return new VoyageEmbeddings($http, 'test-key', 'voyage-3.5', 'https://voyage.test/v1/embeddings', $dims);
    }

    public function test_sends_documented_request_and_orders_by_index(): void
    {
        $http = new Factory;
        $http->fake(['voyage.test/*' => $http->response(['data' => [
            ['index' => 1, 'embedding' => [0.4, 0.5, 0.6]],
            ['index' => 0, 'embedding' => [0.1, 0.2, 0.3]],
        ]])]);

        $this->assertSame([[0.1, 0.2, 0.3], [0.4, 0.5, 0.6]], $this->voyage($http)->embed(['a', 'b'], 'query'));
        $http->assertSent(fn (Request $r) => $r->hasHeader('Authorization', 'Bearer test-key')
            && $r['input'] === ['a', 'b'] && $r['input_type'] === 'query' && $r['model'] === 'voyage-3.5' && $r['output_dimension'] === 3);
    }

    public function test_errors_become_unavailable(): void
    {
        $http = new Factory;
        $http->fake(['voyage.test/*' => $http->response(['detail' => 'nope'], 429)]);
        $this->expectException(EmbeddingsUnavailable::class);
        $this->voyage($http)->embed(['a']);
    }

    public function test_wrong_dimension_is_rejected(): void
    {
        $http = new Factory;
        $http->fake(['voyage.test/*' => $http->response(['data' => [['index' => 0, 'embedding' => [0.1]]]])]);
        $this->expectException(EmbeddingsUnavailable::class);
        $this->voyage($http)->embed(['a']);
    }

    public function test_default_binding_is_off(): void
    {
        $this->assertInstanceOf(NullEmbeddings::class, $this->app->make(EmbeddingProvider::class));
        $this->assertFalse($this->app->make(EmbeddingProvider::class)->enabled());
        $this->assertFalse((new VoyageEmbeddings(new Factory, '', 'm', 'u', 3))->enabled());
    }

    public function test_text_helpers(): void
    {
        $this->assertSame("o'rik bog'i", NoteText::normalize('  O‘RIK   Bogʻi '));
        $this->assertSame(NoteText::hash('abc'), NoteText::hash('abc'));
        $this->assertNotSame(NoteText::hash('abc'), NoteText::hash('abd'));
        $this->assertSame(64, strlen(NoteText::hash('abc')));
        $this->assertSame('qisqa', NoteText::snippet('qisqa', 'x'));
    }
}
