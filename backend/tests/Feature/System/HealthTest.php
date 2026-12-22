<?php

declare(strict_types=1);

namespace Tests\Feature\System;

use App\Modules\System\Health\DatabaseCheck;
use App\Modules\System\Health\HealthCheck;
use App\Modules\System\Health\HealthReporter;
use RuntimeException;
use Tests\TestCase;

final class HealthTest extends TestCase
{
    public function test_healthy_service_reports_ok(): void
    {
        $this->getJson('/api/v1/health')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', 'ok')
            ->assertJsonPath('data.version', config('nova.version'))
            ->assertJsonPath('data.checks.database.ok', true)
            ->assertJsonPath('data.checks.redis.ok', true)
            ->assertJsonPath('data.checks.queue.ok', true);
    }

    public function test_failing_dependency_returns_503_without_leaking_details(): void
    {
        $failing = new class implements HealthCheck
        {
            public function name(): string
            {
                return 'redis';
            }

            public function run(): void
            {
                throw new RuntimeException('NOAUTH secret-password');
            }
        };

        $this->app->instance(HealthReporter::class, new HealthReporter([new DatabaseCheck, $failing]));

        $response = $this->getJson('/api/v1/health')
            ->assertStatus(503)
            ->assertJsonPath('error.code', 'SERVICE_UNAVAILABLE')
            ->assertJsonPath('error.details.status', 'degraded')
            ->assertJsonPath('error.details.checks.redis.ok', false)
            ->assertJsonPath('error.details.checks.database.ok', true);

        $this->assertStringNotContainsString('secret-password', $response->getContent());
    }

    public function test_root_identifies_the_service(): void
    {
        $this->get('/')->assertOk()->assertJsonPath('data.name', 'Kunim API');
    }
}
