<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

final readonly class LlmRequest
{
    /**
     * @param  string  $system  static instructions (identical for every user → cacheable)
     * @param  string  $context  per-user facts (date, timezone, currency, language)
     * @param  list<LlmMessage>  $messages
     * @param  list<array{name: string, description: string, schema: array<string, mixed>}>  $tools
     */
    public function __construct(
        public string $system,
        public string $context,
        public array $messages,
        public array $tools,
    ) {}
}
