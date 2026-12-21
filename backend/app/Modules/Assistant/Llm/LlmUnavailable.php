<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

use RuntimeException;

/**
 * The provider failed. The message is for logs only and never contains secrets or user content.
 */
final class LlmUnavailable extends RuntimeException
{
    public function __construct(string $message, public readonly bool $rateLimited = false, ?\Throwable $previous = null)
    {
        parent::__construct($message, 0, $previous);
    }
}
