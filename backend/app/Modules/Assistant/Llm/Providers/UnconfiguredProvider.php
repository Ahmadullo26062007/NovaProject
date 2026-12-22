<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm\Providers;

use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\LlmResponse;
use App\Modules\Assistant\Llm\LlmUnavailable;
use Closure;

/**
 * Stands in when the configured provider has no credentials: every call is a clean 503, never a crash.
 */
final class UnconfiguredProvider implements LlmProvider
{
    public function __construct(private readonly string $provider, private readonly string $reason) {}

    public function name(): string
    {
        return $this->provider;
    }

    public function complete(LlmRequest $request): LlmResponse
    {
        throw new LlmUnavailable($this->reason);
    }

    public function stream(LlmRequest $request, Closure $onText): LlmResponse
    {
        throw new LlmUnavailable($this->reason);
    }
}
