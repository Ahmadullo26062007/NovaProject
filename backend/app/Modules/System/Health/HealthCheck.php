<?php

declare(strict_types=1);

namespace App\Modules\System\Health;

interface HealthCheck
{
    /**
     * Short machine name shown in the health report (db, redis, queue …).
     */
    public function name(): string;

    /**
     * Throws on failure. Must be fast (< 1s) and side-effect free.
     */
    public function run(): void;
}
