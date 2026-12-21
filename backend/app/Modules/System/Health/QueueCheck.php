<?php

declare(strict_types=1);

namespace App\Modules\System\Health;

use Illuminate\Support\Facades\Queue;

final class QueueCheck implements HealthCheck
{
    public function name(): string
    {
        return 'queue';
    }

    public function run(): void
    {
        Queue::connection()->size();
    }
}
