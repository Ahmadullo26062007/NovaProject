<?php

declare(strict_types=1);

namespace Tests\Feature\Security;

use Tests\TestCase;

final class SecurityCheckCommandTest extends TestCase
{
    public function test_development_configuration_fails_the_gate(): void
    {
        $this->artisan('nova:security:check')
            ->expectsOutputToContain('APP_ENV must be "production"')
            ->expectsOutputToContain('APP_URL must use https://')
            ->assertFailed();
    }

    public function test_hardened_configuration_passes(): void
    {
        $this->app['env'] = 'production';
        config([
            'app.debug' => false,
            'app.url' => 'https://api.nova.uz',
            'logging.default' => 'stack',
            'logging.channels.stack.level' => 'warning',
            'mail.default' => 'smtp',
            'queue.default' => 'redis',
            'sanctum.expiration' => 129600,
            'database.connections.pgsql.password' => 'Strong-Prod-Password-1',
            'database.redis.default.password' => 'Strong-Redis-Password-1',
            'nova.sms.driver' => 'eskiz',
            'nova.push.driver' => 'fcm',
            'nova.memory.embeddings.driver' => 'voyage',
            'cors.allowed_origins' => [],
        ]);

        $this->artisan('nova:security:check')->expectsOutputToContain('Security configuration OK.')->assertSuccessful();

        config(['cors.allowed_origins' => ['*']]);
        $this->artisan('nova:security:check')->expectsOutputToContain('CORS: any website may call the API')->assertSuccessful();

        config(['mail.default' => 'log']);
        $this->artisan('nova:security:check')->expectsOutputToContain('MAIL_MAILER=log')->assertFailed();
    }
}
