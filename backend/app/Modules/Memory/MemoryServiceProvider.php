<?php

declare(strict_types=1);

namespace App\Modules\Memory;

use App\Modules\Memory\Console\EmbedNotesCommand;
use App\Modules\Memory\Embeddings\EmbeddingProvider;
use App\Modules\Memory\Embeddings\NullEmbeddings;
use App\Modules\Memory\Embeddings\VoyageEmbeddings;
use App\Modules\Memory\Models\Note;
use App\Support\Http\Routing\OwnedBinding;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Client\Factory as Http;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Personal notes, files and links (stage 19).
 */
final class MemoryServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function register(): void
    {
        parent::register();

        $this->app->singleton(EmbeddingProvider::class, function ($app) {
            $config = (array) config('nova.memory.embeddings');

            return match ($config['driver'] ?? 'none') {
                'voyage' => new VoyageEmbeddings(
                    $app->make(Http::class),
                    (string) ($config['voyage']['api_key'] ?? ''),
                    (string) $config['voyage']['model'],
                    (string) $config['voyage']['url'],
                    (int) $config['dimensions'],
                    (int) $config['voyage']['timeout'],
                ),
                default => new NullEmbeddings,
            };
        });
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'note' => Note::class,
        ]);

        OwnedBinding::register('note', Note::class);

        // Each semantic query may call the embeddings provider: keep it modest.
        RateLimiter::for('memory-search', fn (Request $request) => Limit::perMinute(30)->by((string) $request->user()?->getAuthIdentifier()));
        RateLimiter::for('memory-upload', fn (Request $request) => Limit::perMinute(10)->by((string) $request->user()?->getAuthIdentifier()));

        if ($this->app->runningInConsole()) {
            $this->commands([EmbedNotesCommand::class]);
        }
    }
}
