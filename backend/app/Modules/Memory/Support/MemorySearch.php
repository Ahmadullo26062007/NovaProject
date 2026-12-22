<?php

declare(strict_types=1);

namespace App\Modules\Memory\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Memory\Embeddings\EmbeddingProvider;
use App\Modules\Memory\Embeddings\EmbeddingsUnavailable;
use App\Modules\Memory\Models\Note;
use Illuminate\Support\Facades\Log;

/**
 * Finds a user's notes. Text is encrypted at rest, so keyword matching runs in PHP over the
 * user's own notes (bounded); with pgvector + a provider, semantic matches are merged in.
 * Only this user's notes are ever read.
 */
final class MemorySearch
{
    public function __construct(
        private readonly VectorStore $vectors,
        private readonly EmbeddingProvider $provider,
    ) {}

    /**
     * @return list<array{note: Note, score: float, match: string, snippet: string}>
     */
    public function search(User $user, string $query, int $limit = 20, ?string $tag = null): array
    {
        $query = trim($query);
        if ($query === '') {
            return [];
        }

        $hits = $this->keyword($user, $query, $tag);
        $mode = 'keyword';

        if ($this->vectors->enabled()) {
            try {
                $vector = $this->provider->embed([$query], 'query')[0];
                $semantic = $this->vectors->nearest($user->id, $vector, $limit, (float) config('nova.memory.min_similarity'));
                $notes = Note::query()->ownedBy($user)->whereKey(array_keys($semantic))
                    ->when($tag !== null, fn ($q) => $q->whereJsonContains('tags', $tag))->get()->keyBy('id');
                foreach ($semantic as $id => $similarity) {
                    if (! isset($notes[$id])) {
                        continue;
                    }
                    // Exact keyword hits stay on top; meaning-only matches follow by similarity.
                    $hits[$id] ??= ['note' => $notes[$id], 'score' => 0.0, 'match' => 'semantic'];
                    $hits[$id]['score'] += $similarity;
                }
                $mode = 'semantic';
            } catch (EmbeddingsUnavailable $e) {
                Log::warning('memory: semantic search unavailable, keyword only', ['reason' => $e->getMessage()]);
            }
        }

        uasort($hits, fn ($a, $b) => [$b['score'], $b['note']->updated_at] <=> [$a['score'], $a['note']->updated_at]);

        return array_values(array_map(fn (array $hit) => $hit + [
            'snippet' => NoteText::snippet($hit['note']->content ?? $hit['note']->url, $query),
            'mode' => $mode,
        ], array_slice($hits, 0, $limit, true)));
    }

    /**
     * Every word must appear somewhere; title counts most, then tags, then text.
     *
     * @return array<string, array{note: Note, score: float, match: string}>
     */
    private function keyword(User $user, string $query, ?string $tag): array
    {
        $words = array_values(array_filter(explode(' ', NoteText::normalize($query)), fn ($w) => mb_strlen($w) >= 2));
        if ($words === []) {
            return [];
        }

        $notes = Note::query()->ownedBy($user)
            ->when($tag !== null, fn ($q) => $q->whereJsonContains('tags', $tag))
            ->orderByDesc('updated_at')->limit((int) config('nova.memory.keyword_scan_limit'))->get();

        $hits = [];
        foreach ($notes as $note) {
            $title = NoteText::normalize((string) $note->title);
            $tags = NoteText::normalize(implode(' ', $note->tags));
            $body = NoteText::normalize((string) $note->content.' '.(string) $note->url);
            $score = 0.0;
            foreach ($words as $word) {
                $points = (str_contains($title, $word) ? 3 : 0) + (str_contains($tags, $word) ? 2 : 0) + (str_contains($body, $word) ? 1 : 0);
                if ($points === 0) {
                    continue 2;
                }
                $score += $points;
            }
            $hits[$note->id] = ['note' => $note, 'score' => $score, 'match' => 'keyword'];
        }

        return $hits;
    }
}
