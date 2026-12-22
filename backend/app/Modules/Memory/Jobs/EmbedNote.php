<?php

declare(strict_types=1);

namespace App\Modules\Memory\Jobs;

use App\Modules\Memory\Embeddings\EmbeddingProvider;
use App\Modules\Memory\Embeddings\EmbeddingsUnavailable;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\NoteText;
use App\Modules\Memory\Support\VectorStore;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;

/**
 * Embeds one note (queued after commit). Skips unchanged text (keyed hash) and deleted notes.
 */
final class EmbedNote implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    public int $tries = 4;

    /** @var list<int> */
    public array $backoff = [30, 120, 600];

    public function __construct(public readonly string $noteId) {}

    public function handle(EmbeddingProvider $provider, VectorStore $vectors): void
    {
        if (! $vectors->enabled()) {
            return;
        }
        $note = Note::query()->find($this->noteId);
        if ($note === null) {
            return;
        }
        $text = NoteText::forEmbedding($note);
        $hash = NoteText::hash($text);
        if ($text === '' || $note->content_hash === $hash) {
            return;
        }
        try {
            $vectors->store($note->id, $provider->embed([mb_substr($text, 0, 16000)])[0], $hash);
        } catch (EmbeddingsUnavailable) {
            $this->release($this->backoff[$this->attempts() - 1] ?? 600);
        }
    }
}
