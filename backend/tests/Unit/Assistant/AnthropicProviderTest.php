<?php

declare(strict_types=1);

namespace Tests\Unit\Assistant;

use App\Modules\Assistant\Llm\LlmMessage;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\LlmResponse;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Llm\Providers\AnthropicProvider;
use App\Modules\Assistant\Llm\ToolCall;
use App\Modules\Assistant\Support\ToolFormat;
use GuzzleHttp\Client as GuzzleClient;
use GuzzleHttp\Handler\MockHandler;
use GuzzleHttp\HandlerStack;
use GuzzleHttp\Middleware;
use GuzzleHttp\Psr7\Response;
use PHPUnit\Framework\TestCase;
use Psr\Http\Message\RequestInterface;

/**
 * The real SDK against a mocked HTTP transport: request shape, response parsing and error mapping — no network.
 */
final class AnthropicProviderTest extends TestCase
{
    /** @var list<array{request: RequestInterface}> */
    private array $sent = [];

    /**
     * @param  list<Response>  $responses
     */
    private function provider(array $responses, bool $fallbacks = true): AnthropicProvider
    {
        $stack = HandlerStack::create(new MockHandler($responses));
        $stack->push(Middleware::history($this->sent));

        return AnthropicProvider::fromConfig([
            'api_key' => 'test-key',
            'model' => 'claude-opus-5-5',
            'effort' => 'medium',
            'max_tokens' => 16000,
            'max_retries' => 0,
            'fallbacks' => $fallbacks,
        ], new GuzzleClient(['handler' => $stack]));
    }

    /**
     * @param  array<string, mixed>  $body
     */
    private static function json(array $body, int $status = 200): Response
    {
        return new Response($status, ['Content-Type' => 'application/json'], (string) json_encode($body));
    }

    /**
     * @return array<string, mixed>
     */
    private function body(int $i = 0): array
    {
        return json_decode((string) $this->sent[$i]['request']->getBody(), true);
    }

    private static function request(): LlmRequest
    {
        return new LlmRequest(
            system: 'SYSTEM',
            context: 'CONTEXT',
            messages: [
                LlmMessage::user('Balans?'),
                new LlmMessage('assistant', null, [new ToolCall('toolu_1', 'get_balances', [])]),
                LlmMessage::toolResult('toolu_1', '{"ok":true}'),
                LlmMessage::user('Rahmat'),
            ],
            tools: [['name' => 'get_balances', 'description' => 'd', 'schema' => ToolFormat::object([])]],
        );
    }

    public function test_request_shape_and_tool_use_response(): void
    {
        $provider = $this->provider([self::json([
            'id' => 'msg_1', 'type' => 'message', 'role' => 'assistant', 'model' => 'claude-opus-5-5',
            'content' => [
                ['type' => 'thinking', 'thinking' => '', 'signature' => 'sig'],
                ['type' => 'text', 'text' => 'Tekshiraman'],
                ['type' => 'tool_use', 'id' => 'toolu_2', 'name' => 'list_tasks', 'input' => ['from' => '2026-12-21']],
            ],
            'stop_reason' => 'tool_use', 'stop_sequence' => null,
            'usage' => ['input_tokens' => 100, 'output_tokens' => 20, 'cache_read_input_tokens' => 900, 'cache_creation_input_tokens' => 0],
        ])]);

        $response = $provider->complete(self::request());

        $request = $this->sent[0]['request'];
        $this->assertSame('/v1/messages', $request->getUri()->getPath());
        $this->assertSame('Bearer test-key', $request->getHeaderLine('Authorization'));
        $this->assertSame(AnthropicProvider::FALLBACK_BETA, $request->getHeaderLine('anthropic-beta'));

        $body = $this->body();
        $this->assertSame('claude-opus-5-5', $body['model']);
        $this->assertSame(16000, $body['max_tokens']);
        $this->assertSame('default', $body['fallbacks']);
        $this->assertSame(['effort' => 'medium'], $body['output_config']);
        $this->assertSame(['type' => 'ephemeral'], $body['cache_control']);
        $this->assertSame(['type' => 'ephemeral'], $body['system'][0]['cache_control']);
        $this->assertSame('CONTEXT', $body['system'][1]['text']);
        $this->assertArrayNotHasKey('thinking', $body); // Opus 5.5 always thinks adaptively
        $this->assertSame(['type' => 'object', 'properties' => [], 'additionalProperties' => false], $body['tools'][0]['input_schema']);
        $this->assertStringContainsString('"properties":{}', (string) $request->getBody());

        // Tool result and the next user text share one user turn, tool_result first.
        $this->assertSame(['user', 'assistant', 'user'], array_column($body['messages'], 'role'));
        $this->assertSame('tool_result', $body['messages'][2]['content'][0]['type']);
        $this->assertSame('toolu_1', $body['messages'][2]['content'][0]['tool_use_id']);
        $this->assertSame('Rahmat', $body['messages'][2]['content'][1]['text']);
        $this->assertStringContainsString('"input":{}', (string) $request->getBody());

        $this->assertSame(LlmResponse::STOP_TOOL_USE, $response->stopReason);
        $this->assertSame('Tekshiraman', $response->text);
        $this->assertEquals([new ToolCall('toolu_2', 'list_tasks', ['from' => '2026-12-21'])], $response->toolCalls);
        $this->assertSame(1000, $response->inputTokens);
        $this->assertSame(20, $response->outputTokens);
        $this->assertSame('thinking', $response->providerContent[0]['type'] ?? null);
    }

    public function test_provider_blocks_are_replayed_unchanged(): void
    {
        $blocks = [
            ['type' => 'thinking', 'thinking' => '', 'signature' => 'sig'],
            ['type' => 'tool_use', 'id' => 'toolu_1', 'name' => 'get_balances', 'input' => []],
        ];
        $wire = AnthropicProvider::wireMessages([
            LlmMessage::user('a'),
            new LlmMessage('assistant', null, [new ToolCall('toolu_1', 'get_balances', [])], providerContent: $blocks, provider: 'anthropic'),
            LlmMessage::toolResult('toolu_1', '{"ok":false}', true),
        ]);

        $this->assertSame('sig', $wire[1]['content'][0]['signature']);
        $this->assertEquals((object) [], $wire[1]['content'][1]['input']);
        $this->assertTrue($wire[2]['content'][0]['is_error']);

        // Blocks of another provider are not replayed; the neutral form is used instead.
        $other = AnthropicProvider::wireMessages([
            LlmMessage::user('a'),
            new LlmMessage('assistant', 'Salom', providerContent: [['type' => 'x']], provider: 'fake'),
        ]);
        $this->assertSame([['type' => 'text', 'text' => 'Salom']], $other[1]['content']);
    }

    public function test_fallbacks_can_be_disabled(): void
    {
        $this->provider([self::json([
            'id' => 'msg_1', 'type' => 'message', 'role' => 'assistant', 'model' => 'claude-opus-5-5',
            'content' => [['type' => 'text', 'text' => 'Salom']],
            'stop_reason' => 'end_turn', 'stop_sequence' => null,
            'usage' => ['input_tokens' => 1, 'output_tokens' => 1],
        ])], fallbacks: false)->complete(self::request());

        $this->assertArrayNotHasKey('fallbacks', $this->body());
        $this->assertSame('', $this->sent[0]['request']->getHeaderLine('anthropic-beta'));
    }

    public function test_errors_are_mapped_without_leaking_details(): void
    {
        $error = fn (int $status, string $type) => self::json(['type' => 'error', 'error' => ['type' => $type, 'message' => 'details']], $status);

        try {
            $this->provider([$error(429, 'rate_limit_error')])->complete(self::request());
            $this->fail('Expected LlmUnavailable');
        } catch (LlmUnavailable $e) {
            $this->assertTrue($e->rateLimited);
        }

        try {
            $this->provider([$error(401, 'authentication_error')])->complete(self::request());
            $this->fail('Expected LlmUnavailable');
        } catch (LlmUnavailable $e) {
            $this->assertFalse($e->rateLimited);
            $this->assertStringNotContainsString('test-key', $e->getMessage());
        }
    }

    public function test_missing_key_is_reported(): void
    {
        $this->expectException(LlmUnavailable::class);
        AnthropicProvider::fromConfig(['api_key' => '', 'model' => 'claude-opus-5-5', 'effort' => 'medium', 'max_tokens' => 1, 'fallbacks' => true]);
    }
}
