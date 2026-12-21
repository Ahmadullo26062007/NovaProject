<?php

declare(strict_types=1);

namespace App\Support\Modules;

use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Base provider of a NOVA module (app/Modules/<Module>). Registers the module's
 * routes.php under the versioned API prefix with the "api" middleware group.
 */
abstract class ModuleServiceProvider extends ServiceProvider
{
    public const API_PREFIX = 'api/v1';

    /**
     * Absolute path to the module directory.
     */
    abstract protected function modulePath(): string;

    public function boot(): void
    {
        $routes = $this->modulePath().'/routes.php';

        if (is_file($routes) && ! $this->app->routesAreCached()) {
            Route::prefix(self::API_PREFIX)
                ->middleware('api')
                ->group($routes);
        }
    }
}
