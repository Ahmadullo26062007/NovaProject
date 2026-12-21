<?php

declare(strict_types=1);

namespace App\Support\Exceptions;

use RuntimeException;

/**
 * Domain exception that is rendered with the unified error envelope.
 * Throw it (or a subclass) from Actions/Services instead of returning error responses.
 */
class ApiException extends RuntimeException
{
    /**
     * @param  array<string, mixed>  $details  Extra machine-readable data for the client.
     * @param  array<string, string>  $headers
     */
    public function __construct(
        public readonly ErrorCode $errorCode,
        ?string $message = null,
        public readonly array $details = [],
        public readonly array $headers = [],
    ) {
        parent::__construct($message ?? __($errorCode->messageKey()));
    }

    public function status(): int
    {
        return $this->errorCode->httpStatus();
    }
}
