<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Push;

/**
 * One push for a person's devices. `data` values are strings (FCM requirement).
 */
final readonly class PushMessage
{
    /**
     * @param  array<string, string>  $data
     */
    public function __construct(
        public string $title,
        public ?string $body,
        public array $data = [],
    ) {}
}
