<?php

declare(strict_types=1);

namespace App\Modules\System\Console;

use Illuminate\Console\Command;

/**
 * Deploy gate: refuses a production configuration that would leak secrets or weaken security.
 * Run in CI/CD before switching traffic: `php artisan nova:security:check` (exit 1 on any error).
 */
final class SecurityCheckCommand extends Command
{
    protected $signature = 'nova:security:check {--env-only : Skip checks that need the database}';

    protected $description = 'Verify the production security configuration';

    /** Development defaults from .env.example that must never reach production. */
    private const KNOWN_DEV_SECRETS = ['nova_local_secret', 'nova_redis_secret', 'secret', 'password', ''];

    public function handle(): int
    {
        $errors = [];
        $warnings = [];
        $production = app()->isProduction();

        $check = function (bool $ok, string $message, bool $fatal = true) use (&$errors, &$warnings): void {
            if (! $ok) {
                $fatal ? $errors[] = $message : $warnings[] = $message;
            }
        };

        $check($production, 'APP_ENV must be "production".');
        $check(! config('app.debug'), 'APP_DEBUG must be false (stack traces and env would be exposed).');
        $check(strlen((string) config('app.key')) > 20, 'APP_KEY is missing (encryption of notes, tokens and OTP hashes).');
        $check(str_starts_with((string) config('app.url'), 'https://'), 'APP_URL must use https://.');
        $check(! in_array(config('logging.channels.'.config('logging.default').'.level', 'debug'), ['debug'], true), 'LOG_LEVEL=debug in production writes too much detail.');

        $check(config('nova.sms.driver') !== 'log', 'NOVA_SMS_DRIVER=log: SMS codes are not delivered (phone sign-up disabled).', fatal: false);
        $check(! in_array(config('mail.default'), ['log', 'array'], true), 'MAIL_MAILER=log/array would write OTP e-mails (codes) to logs.');
        $check(config('queue.default') !== 'sync', 'QUEUE_CONNECTION=sync blocks requests on pushes, exports and embeddings.');
        $check((int) config('sanctum.expiration') > 0, 'SANCTUM_EXPIRATION must be set (tokens would never expire).');

        $check(! in_array((string) config('database.connections.pgsql.password'), self::KNOWN_DEV_SECRETS, true), 'DB_PASSWORD is a development default.');
        $check(! in_array((string) config('database.redis.default.password'), self::KNOWN_DEV_SECRETS, true), 'REDIS_PASSWORD is a development default or empty.');

        $origins = (array) config('cors.allowed_origins', []);
        $check(! (in_array('*', $origins, true) && config('cors.supports_credentials')), 'CORS: "*" together with credentials.');
        $check(! in_array('*', $origins, true), 'CORS: any website may call the API (NOVA_CORS_ORIGINS=*); list the web app origins instead.', fatal: false);

        $check(config('nova.push.driver') === 'fcm', 'Push is off (NOVA_PUSH_DRIVER=none): reminders stay in-app only.', fatal: false);
        $check(config('nova.memory.embeddings.driver') !== 'none', 'Memory semantic search is off (keyword search only).', fatal: false);

        foreach ($warnings as $w) {
            $this->warn('WARN  '.$w);
        }
        foreach ($errors as $e) {
            $this->error('FAIL  '.$e);
        }
        if ($errors === []) {
            $this->info('Security configuration OK'.($warnings === [] ? '.' : ' (with warnings).'));

            return self::SUCCESS;
        }

        return self::FAILURE;
    }
}
