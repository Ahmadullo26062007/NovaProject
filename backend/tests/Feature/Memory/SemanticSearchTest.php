<?php

declare(strict_types=1);

namespace Tests\Feature\Memory;

use App\Modules\Billing\Models\Subscription;
use App\Modules\Identity\Models\User;
use App\Modules\Memory\Embeddings\EmbeddingProvider;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\VectorStore;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

/**
 * The pgvector path. Runs where the notes.embedding column exists (CI: pgvector/pgvector:pg17);
 * skipped on a plain postgres image. The provider is a deterministic fake: one axis per topic.
 */
final class SemanticSearchTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        VectorStore::forget();
        if (! VectorStore::hasColumn()) {
            $this->markTestSkipped('pgvector is not installed in this database.');
        }
        $this->app->instance(EmbeddingProvider::class, new class implements EmbeddingProvider
        {
            /** @var list<string> */
            public array $calls = [];

            public function enabled(): bool
            {
                return true;
            }

            public function embed(array $texts, string $inputType = 'document'): array
            {
                return array_map(function (string $text) use ($inputType) {
                    $this->calls[] = $inputType;
                    $v = array_fill(0, 1024, 0.0);
                    $t = mb_strtolower($text);
                    $v[match (true) {
                        str_contains($t, 'mashina') || str_contains($t, 'avtomobil') || str_contains($t, 'moy') => 0,
                        str_contains($t, 'ovqat') || str_contains($t, 'retsept') => 1,
                        default => 2,
                    }] = 1.0;
                    $v[3] = 0.1;

                    return $v;
                }, $texts);
            }
        });
    }

    protected function tearDown(): void
    {
        VectorStore::forget();
        parent::tearDown();
    }

    private function pro(): User
    {
        $user = User::factory()->create();
        Subscription::query()->forceCreate(['user_id' => $user->id, 'plan_code' => 'pro', 'status' => 'active', 'provider' => 'system', 'current_period_start' => now()]);

        return $user;
    }

    public function test_meaning_matches_are_found_only_in_own_notes(): void
    {
        $me = $this->pro();
        $other = $this->pro();
        $car = $this->postJson('/api/v1/notes', ['title' => 'Mashina', 'content' => 'Moy 15 000 km da'], $this->as($me))->json('data.id');
        $this->postJson('/api/v1/notes', ['content' => 'Palov retsepti'], $this->as($me))->assertCreated();
        $this->postJson('/api/v1/notes', ['content' => 'Begona mashina'], $this->as($other))->assertCreated();

        $this->assertSame(3, Note::query()->whereNotNull('embedded_at')->count(), 'embedded after commit');
        $this->assertSame(64, strlen((string) DB::table('notes')->where('id', $car)->value('content_hash')));

        // "avtomobil" is not in the text: only the vector finds it, and only the user's own note.
        $this->getJson('/api/v1/notes/search?q=avtomobil', $this->as($me))->assertOk()
            ->assertJsonPath('meta.mode', 'semantic')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.note.id', $car)
            ->assertJsonPath('data.0.match', 'semantic');

        // Exact words stay first and are not duplicated.
        $this->getJson('/api/v1/notes/search?q=moy', $this->as($me))
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.match', 'keyword');
    }

    public function test_unchanged_text_is_not_embedded_again(): void
    {
        $me = $this->pro();
        $id = $this->postJson('/api/v1/notes', ['content' => 'Ovqat rejasi'], $this->as($me))->json('data.id');
        /** @var object{calls: list<string>} $provider */
        $provider = $this->app->make(EmbeddingProvider::class);
        $before = count($provider->calls);

        $this->patchJson("/api/v1/notes/{$id}", ['is_pinned' => true], $this->as($me))->assertOk();
        $this->assertCount($before, $provider->calls, 'pinning does not change the text');

        $this->patchJson("/api/v1/notes/{$id}", ['content' => 'Ovqat rejasi: dushanba'], $this->as($me))->assertOk();
        $this->assertCount($before + 1, $provider->calls);
    }
}
