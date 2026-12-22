<?php

declare(strict_types=1);

namespace App\Modules\Sync;

use App\Modules\Sync\Console\PruneSyncMutationsCommand;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Offline sync: change feed and mutation push (stage 17, DEVELOPMENT.md §8).
 */
final class SyncServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        RateLimiter::for('sync', fn (Request $request) => Limit::perMinute(30)->by('sync:'.$request->user()?->getAuthIdentifier()));

        if ($this->app->runningInConsole()) {
            $this->commands([PruneSyncMutationsCommand::class]);
        }
    }
}
