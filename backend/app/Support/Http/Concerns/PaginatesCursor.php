<?php

declare(strict_types=1);

namespace App\Support\Http\Concerns;

use Illuminate\Http\Request;

/**
 * Common list parameters (docs/API.md §1.6): ?per_page=1..100 (default 30).
 */
trait PaginatesCursor
{
    protected function perPage(Request $request): int
    {
        return max(1, min(100, $request->integer('per_page', 30)));
    }

    /**
     * @return array<string, mixed>
     */
    protected function filters(Request $request): array
    {
        $filters = $request->query('filter', []);

        return is_array($filters) ? $filters : [];
    }
}
