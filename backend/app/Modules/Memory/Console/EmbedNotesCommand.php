<?php

declare(strict_types=1);

namespace App\Modules\Memory\Console;

use App\Modules\Memory\Jobs\EmbedNote;
use App\Modules\Memory\Models\Note;
use App\Modules\Memory\Support\VectorStore;
use Illuminate\Console\Command;

/**
 * Queues embeddings for notes that have none yet (after enabling pgvector or a provider).
 */
final class EmbedNotesCommand extends Command
{
    protected $signature = 'nova:memory:embed {--limit=1000}';

    protected $description = 'Queue embeddings for notes without one';

    public function handle(VectorStore $vectors): int
    {
        if (! $vectors->enabled()) {
            $this->warn('Semantic search is off (needs pgvector + NOVA_EMBEDDINGS_DRIVER).');

            return self::SUCCESS;
        }
        $count = 0;
        Note::query()->whereNull('embedded_at')->orderBy('id')->limit((int) $this->option('limit'))
            ->pluck('id')->each(function (string $id) use (&$count) {
                EmbedNote::dispatch($id);
                $count++;
            });
        $this->info("Queued {$count} notes.");

        return self::SUCCESS;
    }
}
