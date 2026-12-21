<?php

declare(strict_types=1);

namespace App\Modules\Identity;

use App\Modules\Identity\Console\PruneDataExports;
use App\Modules\Identity\Console\PurgeDeletedAccounts;
use App\Modules\Identity\Contracts\SmsGateway;
use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Identity\Listeners\CreateUserSettings;
use App\Modules\Identity\Models\DataExport;
use App\Modules\Identity\Models\Device;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserSettings;
use App\Modules\Identity\Sms\LogSmsGateway;
use App\Modules\Identity\Support\Identifier;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use InvalidArgumentException;

/**
 * Users, authentication, OTP, devices.
 */
final class IdentityServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function register(): void
    {
        $this->app->bind(SmsGateway::class, fn () => match (config('nova.sms.driver')) {
            'log' => new LogSmsGateway,
            default => throw new InvalidArgumentException('Unsupported SMS driver ['.config('nova.sms.driver').'].'),
        });
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'user' => User::class,
            'device' => Device::class,
            'user_settings' => UserSettings::class,
            'data_export' => DataExport::class,
        ]);

        Event::listen(UserRegistered::class, CreateUserSettings::class);

        if ($this->app->runningInConsole()) {
            $this->commands([PurgeDeletedAccounts::class, PruneDataExports::class]);
        }

        $this->configureRateLimiting();
    }

    private function configureRateLimiting(): void
    {
        $identifierKey = static function (Request $request): string {
            $raw = $request->input('identifier') ?? $request->input('email') ?? $request->input('phone');

            return Identifier::tryParse(is_string($raw) ? $raw : null)?->hash() ?? 'none';
        };

        RateLimiter::for('auth', fn (Request $request) => [
            Limit::perMinute(20)->by('auth-ip:'.$request->ip()),
            Limit::perMinute(5)->by('auth-id:'.$request->ip().'|'.$identifierKey($request)),
        ]);

        RateLimiter::for('export', fn (Request $request) => Limit::perDay(3)->by('export:'.$request->user()?->getAuthIdentifier()));

        RateLimiter::for('otp', fn (Request $request) => [
            Limit::perHour(20)->by('otp-ip:'.$request->ip()),
            Limit::perMinute(3)->by('otp-id:'.$identifierKey($request)),
        ]);
    }
}
