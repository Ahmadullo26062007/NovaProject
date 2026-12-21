<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

/**
 * A chat model with tool calling. Drivers: anthropic (default), fake (tests / local demo).
 * Selected by NOVA_AI_PROVIDER; the rest of the module never talks to a vendor SDK directly.
 */
interface LlmProvider
{
    public function name(): string;

    /**
     * @throws LlmUnavailable when the provider cannot answer (network, auth, rate limit, overload)
     */
    public function complete(LlmRequest $request): LlmResponse;
}
