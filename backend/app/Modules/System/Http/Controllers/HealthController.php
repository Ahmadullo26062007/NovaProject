<?php

declare(strict_types=1);

namespace App\Modules\System\Http\Controllers;

use App\Modules\System\Health\HealthReporter;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;

final class HealthController
{
    public function __invoke(HealthReporter $reporter): JsonResponse
    {
        $report = $reporter->report();

        $data = [
            'status' => $report['healthy'] ? 'ok' : 'degraded',
            'version' => config('nova.version'),
            'time' => now()->toIso8601ZuluString(),
            'checks' => $report['checks'],
        ];

        return $report['healthy']
            ? ApiResponse::success($data)
            : ApiResponse::error(ErrorCode::ServiceUnavailable, details: $data);
    }
}
