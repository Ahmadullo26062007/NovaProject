<?php

declare(strict_types=1);

namespace App\Modules\System\Health;

use Illuminate\Support\Facades\DB;

final class DatabaseCheck implements HealthCheck
{
    public function name(): string
    {
        return 'database';
    }

    public function run(): void
    {
        DB::select('select 1');
    }
}
