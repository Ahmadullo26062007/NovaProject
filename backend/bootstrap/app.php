<?php

use App\Modules\Identity\Models\OtpCode;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ApiExceptionRenderer;
use App\Support\Http\Middleware\AssignRequestId;
use App\Support\Http\Middleware\EnsureIdempotency;
use App\Support\Http\Middleware\ForceJsonResponse;
use App\Support\Http\Middleware\SecurityHeaders;
use App\Support\Http\Middleware\SetLocale;
use App\Support\Http\RequestId;
use App\Support\Idempotency\IdempotencyKey;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Sentry\Laravel\Integration;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        commands: __DIR__.'/../routes/console.php',
        // API-only: no web/session routes. Module providers register app/Modules/*/routes.php under /api/v1.
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Global: these must also wrap 404/405 responses produced before a route matches.
        $middleware->prepend([
            AssignRequestId::class,
            ForceJsonResponse::class,
        ]);
        $middleware->append([
            SetLocale::class,
            SecurityHeaders::class,
        ]);

        $middleware->throttleApi('api');

        $middleware->alias([
            'idempotent' => EnsureIdempotency::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->dontReport([ApiException::class]);

        // Sentry (off without SENTRY_LARAVEL_DSN). Payloads are scrubbed: App\Support\Observability\SentryScrubber.
        Integration::handles($exceptions);

        $exceptions->context(fn () => ['request_id' => RequestId::current()]);

        $exceptions->render(
            fn (Throwable $e, Request $request) => app(ApiExceptionRenderer::class)->render($e, $request),
        );
    })
    ->withSchedule(function (Schedule $schedule): void {
        $schedule->command('model:prune', ['--model' => [IdempotencyKey::class, OtpCode::class]])->hourly();
        $schedule->command('nova:exports:prune')->hourly();
        $schedule->command('nova:recurring:run')->everyFifteenMinutes()->withoutOverlapping()->onOneServer();
        $schedule->command('nova:tasks:materialize')->dailyAt('00:30')->onOneServer();
        $schedule->command('nova:wallets:reconcile')->dailyAt('04:00')->onOneServer();
        $schedule->command('nova:accounts:purge')->dailyAt('03:00')->onOneServer();
        $schedule->command('nova:ai:expire-actions')->hourly()->onOneServer();
        $schedule->command('nova:reminders:dispatch')->everyMinute()->withoutOverlapping()->onOneServer();
        $schedule->command('nova:habits:remind')->everyMinute()->withoutOverlapping()->onOneServer();
        $schedule->command('nova:sync:prune')->dailyAt('03:30')->onOneServer();
        $schedule->command('nova:notifications:upcoming')->hourlyAt(5)->withoutOverlapping()->onOneServer();
    })
    ->create();
