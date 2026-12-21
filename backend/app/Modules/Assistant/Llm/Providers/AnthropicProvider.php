<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm\Providers;

use Anthropic\Client;
use Anthropic\Core\Exceptions\APIConnectionException;
use Anthropic\Core\Exceptions\APIStatusException;
use Anthropic\Core\Exceptions\AuthenticationException;
use Anthropic\Core\Exceptions\OverloadedException;
use Anthropic\Core\Exceptions\PermissionDeniedException;
use Anthropic\Core\Exceptions\RateLimitException;
use App\Modules\Assistant\Llm\LlmMessage;
use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\LlmResponse;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Llm\ToolCall;
use GuzzleHttp\Client as GuzzleClient;

/**
 * Claude via the official Anthropic PHP SDK (Messages API, manual tool loop driven by RunAssistantTurn).
 *
 * - Prompt caching: a breakpoint on the static system block (tools + instructions are the same for
 *   every user) and an automatic one on the last message (the history grows append-only).
 * - Thinking: Opus 5.5 always thinks adaptively; its blocks come back in `content` and are stored in
 *   ai_messages.provider_content, then replayed unchanged.
 * - Refusals: server-side fallback (`fallbacks: "default"`), and stop_reason "refusal" is handled by the caller.
 */
final class AnthropicProvider implements LlmProvider
{
    public const FALLBACK_BETA = 'server-side-fallback-2026-07-01';

    /**
     * @param  array{model: string, effort: string, max_tokens: int, fallbacks: bool}  $options
     */
    public function __construct(
        private readonly Client $client,
        private readonly array $options,
    ) {}

    /**
     * @param  array<string, mixed>  $config  config('nova.ai.anthropic')
     */
    public static function fromConfig(array $config, ?GuzzleClient $transport = null): self
    {
        $key = (string) ($config['api_key'] ?? '');
        if ($key === '') {
            throw new LlmUnavailable('Anthropic API key is not configured.');
        }

        $client = new Client(apiKey: $key, requestOptions: [
            'transporter' => $transport ?? new GuzzleClient(['timeout' => (float) ($config['timeout'] ?? 120)]),
            'maxRetries' => (int) ($config['max_retries'] ?? 2),
        ]);

        return new self($client, [
            'model' => (string) $config['model'],
            'effort' => (string) $config['effort'],
            'max_tokens' => (int) $config['max_tokens'],
            'fallbacks' => (bool) $config['fallbacks'],
        ]);
    }

    public function name(): string
    {
        return 'anthropic';
    }

    public function complete(LlmRequest $request): LlmResponse
    {
        $fallbacks = $this->options['fallbacks'];

        try {
            $message = $this->client->beta->messages->create(
                model: $this->options['model'],
                maxTokens: $this->options['max_tokens'],
                system: [
                    ['type' => 'text', 'text' => $request->system, 'cacheControl' => ['type' => 'ephemeral']],
                    ['type' => 'text', 'text' => $request->context],
                ],
                messages: self::wireMessages($request->messages),
                tools: array_map(fn (array $tool) => [
                    'name' => $tool['name'],
                    'description' => $tool['description'],
                    'inputSchema' => $tool['schema'],
                ], $request->tools),
                cacheControl: ['type' => 'ephemeral'],
                outputConfig: ['effort' => $this->options['effort']],
                fallbacks: $fallbacks ? 'default' : null,
                betas: $fallbacks ? [self::FALLBACK_BETA] : null,
            );
        } catch (RateLimitException|OverloadedException $e) {
            throw new LlmUnavailable('Anthropic is rate limited or overloaded ('.$e->getType().').', rateLimited: true, previous: $e);
        } catch (AuthenticationException|PermissionDeniedException $e) {
            throw new LlmUnavailable('Anthropic rejected the credentials ('.$e->getType().').', previous: $e);
        } catch (APIStatusException $e) {
            throw new LlmUnavailable('Anthropic API error ('.$e->getType().').', previous: $e);
        } catch (APIConnectionException $e) {
            throw new LlmUnavailable('Anthropic is unreachable ('.$e::class.').', previous: $e);
        }

        $text = [];
        $calls = [];
        foreach ($message->content as $block) {
            if ($block->type === 'text') {
                $text[] = (string) $block->text;
            } elseif ($block->type === 'tool_use') {
                $input = json_decode((string) json_encode($block->input), true);
                $calls[] = new ToolCall((string) $block->id, (string) $block->name, is_array($input) ? $input : []);
            }
        }

        /** @var list<array<string, mixed>> $raw */
        $raw = json_decode((string) json_encode($message->content), true) ?: [];
        $usage = $message->usage;

        return new LlmResponse(
            text: $text === [] ? null : trim(implode("\n\n", $text)),
            toolCalls: $calls,
            stopReason: is_string($message->stopReason) ? $message->stopReason : (string) json_encode($message->stopReason),
            model: (string) $message->model,
            inputTokens: (int) $usage->inputTokens + (int) $usage->cacheReadInputTokens + (int) $usage->cacheCreationInputTokens,
            outputTokens: (int) $usage->outputTokens,
            providerContent: $raw,
        );
    }

    /**
     * Neutral history → Messages API turns. Tool results become user turns; consecutive turns of the same
     * role are merged (tool_result blocks stay first, as the API requires).
     *
     * @param  list<LlmMessage>  $messages
     * @return list<array{role: string, content: list<array<string, mixed>>}>
     */
    public static function wireMessages(array $messages): array
    {
        $wire = [];

        foreach ($messages as $m) {
            [$role, $blocks] = match ($m->role) {
                'assistant' => ['assistant', self::assistantBlocks($m)],
                'tool' => ['user', [[
                    'type' => 'tool_result',
                    'tool_use_id' => (string) $m->toolCallId,
                    'content' => (string) $m->content,
                    'is_error' => $m->isError,
                ]]],
                default => ['user', [['type' => 'text', 'text' => (string) $m->content]]],
            };

            if ($blocks === []) {
                continue;
            }

            $last = array_key_last($wire);
            if ($last !== null && $wire[$last]['role'] === $role) {
                $wire[$last]['content'] = array_merge($wire[$last]['content'], $blocks);
            } else {
                $wire[] = ['role' => $role, 'content' => $blocks];
            }
        }

        return $wire;
    }

    /**
     * @return list<array<string, mixed>>
     */
    private static function assistantBlocks(LlmMessage $m): array
    {
        if ($m->provider === 'anthropic' && $m->providerContent !== null && $m->providerContent !== []) {
            // Replayed unchanged; only a JSON round-trip artefact is undone ({} decoded to []).
            return array_map(function (array $block) {
                if (($block['type'] ?? null) === 'tool_use') {
                    $block['input'] = (object) ($block['input'] ?? []);
                }

                return $block;
            }, $m->providerContent);
        }

        $blocks = [];
        if ($m->content !== null && $m->content !== '') {
            $blocks[] = ['type' => 'text', 'text' => $m->content];
        }
        foreach ($m->toolCalls as $call) {
            $blocks[] = ['type' => 'tool_use', 'id' => $call->id, 'name' => $call->name, 'input' => (object) $call->input];
        }

        return $blocks;
    }
}
