<?php

declare(strict_types=1);

namespace App\Modules\System\Health;

use Illuminate\Support\Facades\Log;
use Throwable;

final class HealthReporter
{
    /**
     * @param  iterable<HealthCheck>  $checks
     */
    public function __construct(private readonly iterable $checks) {}

    /**
     * @return array{healthy: bool, checks: array<string, array{ok: bool, latency_ms: int}>}
     */
    public function report(): array
    {
        $results = [];
        $healthy = true;

        foreach ($this->checks as $check) {
            $started = hrtime(true);

            try {
                $check->run();
                $ok = true;
            } catch (Throwable $e) {
                $ok = false;
                $healthy = false;
                // Failure details go to the log only; the public report stays minimal.
                Log::warning('Health check failed', ['check' => $check->name(), 'exception' => $e->getMessage()]);
            }

            $results[$check->name()] = [
                'ok' => $ok,
                'latency_ms' => intdiv(hrtime(true) - $started, 1_000_000),
            ];
        }

        return ['healthy' => $healthy, 'checks' => $results];
    }
}
