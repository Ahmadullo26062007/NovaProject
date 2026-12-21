<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools;

final readonly class PreparedAction
{
    /**
     * @param  array<string, mixed>  $payload
     */
    public function __construct(
        public array $payload,
        public string $summary,
    ) {}
}
