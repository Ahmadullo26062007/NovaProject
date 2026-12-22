<?php

declare(strict_types=1);

namespace App\Modules\System;

use App\Modules\System\Console\SecurityCheckCommand;
use App\Modules\System\Health\DatabaseCheck;
use App\Modules\System\Health\HealthReporter;
use App\Modules\System\Health\QueueCheck;
use App\Modules\System\Health\RedisCheck;
use App\Support\Http\ApiResponse;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Support\Facades\Route;

final class SystemServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function register(): void
    {
        $this->app->bind(HealthReporter::class, fn ($app) => new HealthReporter([
            $app->make(DatabaseCheck::class),
            $app->make(RedisCheck::class),
            $app->make(QueueCheck::class),
        ]));
    }

    public function boot(): void
    {
        parent::boot();

        if ($this->app->runningInConsole()) {
            $this->commands([SecurityCheckCommand::class]);
        }

        // Service identification at "/" (no session/cookie middleware: the API is stateless).
        if (! $this->app->routesAreCached()) {
            Route::get('/', fn () => ApiResponse::success([
                'name' => 'Kunim API',
                'version' => config('nova.version'),
                'api' => url(self::API_PREFIX),
            ]))->name('system.root');
        }
    }
}
