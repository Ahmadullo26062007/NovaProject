<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

/**
 * Provider-neutral chat history entry.
 *  - user:      content
 *  - assistant: content and/or toolCalls; providerContent = the provider's raw blocks (replayed as-is)
 *  - tool:      result of one tool call (toolCallId), content is JSON
 */
final readonly class LlmMessage
{
    /**
     * @param  list<ToolCall>  $toolCalls
     * @param  list<array<string, mixed>>|null  $providerContent
     */
    public function __construct(
        public string $role,
        public ?string $content = null,
        public array $toolCalls = [],
        public ?string $toolCallId = null,
        public bool $isError = false,
        public ?array $providerContent = null,
        public ?string $provider = null,
    ) {}

    public static function user(string $content): self
    {
        return new self('user', $content);
    }

    public static function toolResult(string $toolCallId, string $content, bool $isError = false): self
    {
        return new self('tool', $content, toolCallId: $toolCallId, isError: $isError);
    }
}
