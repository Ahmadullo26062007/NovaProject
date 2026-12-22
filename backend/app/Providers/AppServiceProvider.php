<?php

declare(strict_types=1);

namespace App\Providers;

use App\Modules\Sync\Support\InternalDispatcher;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Illuminate\Validation\Rules\Password;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Lazy loading, silently discarded attributes and missing attributes become errors outside production.
        Model::shouldBeStrict(! $this->app->isProduction());

        // ApiResponse builds the envelope itself.
        JsonResource::withoutWrapping();

        DB::prohibitDestructiveCommands($this->app->isProduction());

        Password::defaults(fn () => $this->app->isProduction()
            ? Password::min(8)->letters()->numbers()->uncompromised()
            : Password::min(8)->letters()->numbers());

        $this->configureRateLimiting();

        // App\Modules\Money\Models\Wallet → Database\Factories\WalletFactory
        Factory::guessFactoryNamesUsing(
            static fn (string $model) => 'Database\\Factories\\'.class_basename($model).'Factory',
        );
    }

    private function configureRateLimiting(): void
    {
        // Mutations replayed by /sync/push are already counted by the `sync` limiter.
        RateLimiter::for('api', fn (Request $request) => $request->attributes->get(InternalDispatcher::ATTRIBUTE) === true
            ? Limit::none()
            : Limit::perMinute((int) config('nova.rate_limits.api'))->by($request->user()?->getAuthIdentifier() ?? $request->ip()));

        RateLimiter::for('health', fn (Request $request) => Limit::perMinute(60)->by($request->ip()));
    }
}
