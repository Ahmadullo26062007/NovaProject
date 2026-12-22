<?php

declare(strict_types=1);

namespace Tests\Feature\Assistant;

use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Llm\Providers\FakeProvider;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Testing\TestResponse;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

/**
 * POST /ai/conversations/{id}/messages/stream: the same turn as /messages, as server-sent events.
 */
final class AssistantStreamTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    private User $user;

    private FakeProvider $llm;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00');
        $this->withHeader('Accept-Language', 'uz');
        $this->user = User::factory()->create(['timezone' => 'Asia/Tashkent', 'base_currency' => 'UZS', 'locale' => 'uz']);
        $llm = $this->app->make(LlmProvider::class);
        $this->assertInstanceOf(FakeProvider::class, $llm);
        $this->llm = $llm;
    }

    private function conversation(?User $user = null): string
    {
        return $this->postJson('/api/v1/ai/conversations', [], $this->as($user ?? $this->user))->assertCreated()->json('data.id');
    }

    private function stream(string $id, string $content, ?User $user = null): TestResponse
    {
        return $this->post("/api/v1/ai/conversations/{$id}/messages/stream", ['content' => $content], $this->as($user ?? $this->user) + ['Accept' => 'text/event-stream']);
    }

    /**
     * @return list<array{0: string, 1: array<string, mixed>}>
     */
    private static function events(TestResponse $response): array
    {
        $response->assertOk();
        self::assertStringStartsWith('text/event-stream', (string) $response->headers->get('Content-Type'));
        $events = [];
        foreach (preg_split("/\n\n/", trim($response->streamedContent())) ?: [] as $chunk) {
            preg_match('/^event: (\S+)\ndata: (.*)$/s', $chunk, $m);
            self::assertCount(3, $m, "malformed event: {$chunk}");
            $events[] = [$m[1], json_decode($m[2], true, flags: JSON_THROW_ON_ERROR)];
        }

        return $events;
    }

    public function test_text_arrives_in_pieces_then_done_carries_the_saved_turn(): void
    {
        $this->llm->push(FakeProvider::text('Bugun 3 ta vazifangiz bor.'));
        $id = $this->conversation();

        $events = self::events($this->stream($id, 'Bugun nima qilaman?'));

        $deltas = array_values(array_filter($events, fn ($e) => $e[0] === 'delta'));
        $this->assertGreaterThan(1, count($deltas));
        $this->assertSame('Bugun 3 ta vazifangiz bor.', implode('', array_map(fn ($e) => $e[1]['text'], $deltas)));

        [$last, $done] = $events[array_key_last($events)];
        $this->assertSame('done', $last);
        $this->assertSame('Bugun 3 ta vazifangiz bor.', $done['message']['content']);
        $this->assertSame('assistant', $done['message']['role']);
        $this->assertSame([], $done['pending_actions']);
        $this->assertSame(['used' => 1, 'limit' => 5], $done['usage']);

        // Stored exactly like a non-streamed turn.
        $this->assertSame(2, AiMessage::query()->where('conversation_id', $id)->count());
        $this->getJson("/api/v1/ai/conversations/{$id}/messages", $this->as($this->user))
            ->assertJsonPath('data.0.id', $done['message']['id']);
    }

    public function test_tool_rounds_are_announced_and_confirmation_cards_come_with_done(): void
    {
        $cash = $this->wallet($this->user, 1_000_000_00, 'UZS', ['name' => 'Naqd']);
        $this->llm->push(
            FakeProvider::tool('create_transaction', ['type' => 'expense', 'amount' => '150000', 'wallet_id' => $cash->id], 'Yozib qo‘yaman.'),
            FakeProvider::text('Tasdiqlang.'),
        );

        $events = self::events($this->stream($this->conversation(), 'Ovqatga 150 ming'));
        $names = array_column($events, 0);

        $this->assertSame('delta', $names[0]);
        $tool = array_search('tool', $names, true);
        $round = array_search('round', $names, true);
        $this->assertIsInt($tool);
        $this->assertIsInt($round);
        $this->assertLessThan($round, $tool);
        $this->assertSame(['name' => 'create_transaction'], $events[$tool][1]);
        $this->assertSame(['round' => 2], $events[$round][1]);

        $done = $events[array_key_last($events)][1];
        $this->assertSame('Tasdiqlang.', $done['message']['content']);
        $this->assertCount(1, $done['pending_actions']);
        $this->assertSame('pending', $done['pending_actions'][0]['status']);
        $this->assertSame('150000.00', $done['pending_actions'][0]['payload']['amount']);
        $this->assertSame(1_000_000_00, $this->balance($cash), 'nothing is written before the user confirms');
    }

    public function test_failures_become_error_events_and_the_message_is_given_back(): void
    {
        $this->llm->push(new LlmUnavailable('down'));
        $id = $this->conversation();

        $events = self::events($this->stream($id, 'Salom'));
        $this->assertSame([['error', ['code' => 'SERVICE_UNAVAILABLE', 'message' => __('assistant.unavailable'), 'status' => 503, 'details' => []]]], $events);
        $this->assertSame(0, AiMessage::query()->where('conversation_id', $id)->count());
        $this->assertSame(0, $this->getJson('/api/v1/ai/usage', $this->as($this->user))->json('data.used'));

        // Daily limit (Free: 5) also arrives as an event, with the same details as the JSON error.
        for ($i = 0; $i < 5; $i++) {
            self::events($this->stream($id, "Salom {$i}"));
        }
        $error = self::events($this->stream($id, 'Yana'))[0];
        $this->assertSame('error', $error[0]);
        $this->assertSame('PLAN_LIMIT_REACHED', $error[1]['code']);
        $this->assertSame(403, $error[1]['status']);
        $this->assertSame('ai_messages_per_day', $error[1]['details']['limit']);
    }

    public function test_request_errors_are_plain_json_and_foreign_conversations_are_404(): void
    {
        $other = User::factory()->create();
        $foreign = $this->conversation($other);

        $this->postJson("/api/v1/ai/conversations/{$foreign}/messages/stream", ['content' => 'Salom'], $this->as($this->user))
            ->assertNotFound()->assertJsonPath('error.code', 'NOT_FOUND');
        $this->postJson("/api/v1/ai/conversations/{$this->conversation()}/messages/stream", ['content' => ''], $this->as($this->user))
            ->assertStatus(422)->assertJsonPath('error.code', 'VALIDATION_FAILED');
        $this->app['auth']->forgetGuards();
        $this->postJson("/api/v1/ai/conversations/{$foreign}/messages/stream", ['content' => 'Salom'])->assertUnauthorized();
        $this->assertSame([], $this->llm->requests);
    }
}
