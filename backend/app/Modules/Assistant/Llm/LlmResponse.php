<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

final readonly class LlmResponse
{
    public const STOP_END = 'end_turn';

    public const STOP_TOOL_USE = 'tool_use';

    public const STOP_MAX_TOKENS = 'max_tokens';

    public const STOP_REFUSAL = 'refusal';

    /**
     * @param  list<ToolCall>  $toolCalls
     * @param  list<array<string, mixed>>|null  $providerContent
     */
    public function __construct(
        public ?string $text,
        public array $toolCalls,
        public string $stopReason,
        public string $model,
        public int $inputTokens = 0,
        public int $outputTokens = 0,
        public ?array $providerContent = null,
    ) {}

    public function wantsTools(): bool
    {
        return $this->stopReason === self::STOP_TOOL_USE && $this->toolCalls !== [];
    }
}
