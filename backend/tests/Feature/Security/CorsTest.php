<?php

declare(strict_types=1);

namespace Tests\Feature\Security;

use Illuminate\Testing\TestResponse;
use Tests\TestCase;

/** The web app is same-origin in production; other origins only when NOVA_CORS_ORIGINS lists them. */
final class CorsTest extends TestCase
{
    private function preflight(string $origin): TestResponse
    {
        return $this->call('OPTIONS', '/api/v1/auth/login', server: [
            'HTTP_ORIGIN' => $origin,
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'POST',
            'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => 'authorization, content-type, idempotency-key',
        ]);
    }

    public function test_listed_origin_is_allowed_without_credentials(): void
    {
        config(['cors.allowed_origins' => ['https://app.nova.uz']]);

        $this->preflight('https://app.nova.uz')
            ->assertNoContent()
            ->assertHeader('Access-Control-Allow-Origin', 'https://app.nova.uz')
            ->assertHeader('Access-Control-Max-Age', '3600')
            ->assertHeaderMissing('Access-Control-Allow-Credentials');

        $this->getJson('/api/v1/health', ['Origin' => 'https://app.nova.uz'])
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', 'https://app.nova.uz')
            ->assertHeader('Access-Control-Expose-Headers', 'X-Request-Id, Retry-After');
    }

    public function test_other_origins_are_not_allowed(): void
    {
        // One listed origin is always echoed as is; the browser refuses it for any other site.
        config(['cors.allowed_origins' => ['https://app.nova.uz']]);
        $this->preflight('https://evil.example')->assertHeader('Access-Control-Allow-Origin', 'https://app.nova.uz');

        config(['cors.allowed_origins' => ['https://app.nova.uz', 'https://staging.nova.uz']]);
        $this->preflight('https://evil.example')->assertHeaderMissing('Access-Control-Allow-Origin');
        $this->getJson('/api/v1/health', ['Origin' => 'https://evil.example'])->assertHeaderMissing('Access-Control-Allow-Origin');
        $this->preflight('https://staging.nova.uz')->assertHeader('Access-Control-Allow-Origin', 'https://staging.nova.uz');
    }

    public function test_production_default_is_same_origin_only(): void
    {
        $config = (static function (): array {
            $_ENV['APP_ENV'] = $_SERVER['APP_ENV'] = 'production';
            unset($_ENV['NOVA_CORS_ORIGINS'], $_SERVER['NOVA_CORS_ORIGINS']);

            try {
                return require base_path('config/cors.php');
            } finally {
                $_ENV['APP_ENV'] = $_SERVER['APP_ENV'] = 'testing';
            }
        })();

        $this->assertSame([], $config['allowed_origins']);
        $this->assertFalse($config['supports_credentials']);
    }
}
