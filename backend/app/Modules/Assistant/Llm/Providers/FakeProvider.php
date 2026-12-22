<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm\Providers;

use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\LlmResponse;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Llm\ToolCall;
use Closure;

/**
 * Scripted provider: tests queue the model's replies (or closures that inspect the request).
 * With an empty queue it answers with a fixed demo text, so the app is usable locally without a key.
 */
final class FakeProvider implements LlmProvider
{
    /** @var list<LlmResponse|Closure(LlmRequest): LlmResponse|LlmUnavailable> */
    private array $queue = [];

    /** @var list<LlmRequest> */
    public array $requests = [];

    public function name(): string
    {
        return 'fake';
    }

    /**
     * @param  LlmResponse|Closure(LlmRequest): LlmResponse|LlmUnavailable  ...$replies
     */
    public function push(LlmResponse|Closure|LlmUnavailable ...$replies): self
    {
        array_push($this->queue, ...$replies);

        return $this;
    }

    public function complete(LlmRequest $request): LlmResponse
    {
        $this->requests[] = $request;
        $next = array_shift($this->queue);

        if ($next instanceof LlmUnavailable) {
            throw $next;
        }
        if ($next instanceof Closure) {
            return $next($request);
        }

        return $next ?? self::text(__('assistant.demo_reply'));
    }

    /**
     * Replays the scripted reply word by word, like a real stream.
     */
    public function stream(LlmRequest $request, Closure $onText): LlmResponse
    {
        $response = $this->complete($request);
        foreach (preg_split('/(?<=\s)/u', (string) $response->text, -1, PREG_SPLIT_NO_EMPTY) ?: [] as $piece) {
            $onText($piece);
        }

        return $response;
    }

    public static function text(string $text): LlmResponse
    {
        return new LlmResponse($text, [], LlmResponse::STOP_END, 'fake', 10, 5);
    }

    /**
     * @param  array<string, mixed>  $input
     */
    public static function tool(string $name, array $input = [], ?string $text = null, ?string $id = null): LlmResponse
    {
        return self::tools([[$name, $input]], $text, $id);
    }

    /**
     * @param  list<array{0: string, 1: array<string, mixed>}>  $calls
     */
    public static function tools(array $calls, ?string $text = null, ?string $idPrefix = null): LlmResponse
    {
        $prefix = $idPrefix ?? 'toolu_'.bin2hex(random_bytes(4));
        $toolCalls = [];
        foreach ($calls as $i => [$name, $input]) {
            $toolCalls[] = new ToolCall($prefix.'_'.$i, $name, $input);
        }

        return new LlmResponse($text, $toolCalls, LlmResponse::STOP_TOOL_USE, 'fake', 10, 5);
    }
}
