<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

use Closure;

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

    /**
     * Same as complete(), but the reply's text is handed to $onText piece by piece as it is generated.
     * The returned response is the whole reply (what complete() would have returned).
     *
     * @param  Closure(string): void  $onText
     *
     * @throws LlmUnavailable
     */
    public function stream(LlmRequest $request, Closure $onText): LlmResponse;
}
