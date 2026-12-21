<?php

declare(strict_types=1);

namespace App\Modules\System\Health;

use Illuminate\Support\Facades\Redis;
use RuntimeException;

final class RedisCheck implements HealthCheck
{
    public function name(): string
    {
        return 'redis';
    }

    public function run(): void
    {
        $pong = (string) Redis::connection()->command('ping');

        if (! in_array(strtoupper($pong), ['PONG', '1'], true)) {
            throw new RuntimeException('Unexpected PING reply.');
        }
    }
}
