<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Push;

final readonly class PushReport
{
    /**
     * @param  list<string>  $invalidTokens  tokens the provider rejected for good (app removed, token rotated)
     */
    public function __construct(
        public int $delivered,
        public array $invalidTokens = [],
    ) {}
}
