<?php

declare(strict_types=1);

namespace Tests\Feature\Assistant;

use App\Modules\Assistant\Llm\LlmMessage;
use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\LlmResponse;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Llm\Providers\FakeProvider;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

final class AssistantChatTest extends TestCase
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

    /**
     * @return array<string, mixed>
     */
    private function send(string $conversationId, string $content, ?User $user = null): array
    {
        return $this->postJson("/api/v1/ai/conversations/{$conversationId}/messages", ['content' => $content], $this->as($user ?? $this->user))
            ->assertCreated()->json('data');
    }

    /**
     * @return array<string, mixed>
     */
    private static function lastToolResult(LlmRequest $request): array
    {
        $last = $request->messages[array_key_last($request->messages)];
        self::assertSame('tool', $last->role);

        return json_decode((string) $last->content, true);
    }

    public function test_read_tool_answers_with_real_data(): void
    {
        $card = $this->wallet($this->user, 2_500_000_00, 'UZS', ['name' => 'Karta']);
        $seen = null;

        $this->llm->push(
            FakeProvider::tool('get_balances'),
            function (LlmRequest $r) use (&$seen) {
                $seen = self::lastToolResult($r);

                return FakeProvider::text('Kartangizda 2 500 000 UZS bor.');
            },
        );

        $id = $this->conversation();
        $data = $this->send($id, 'Balansim qancha?');

        $this->assertSame('Kartangizda 2 500 000 UZS bor.', $data['message']['content']);
        $this->assertSame([], $data['pending_actions']);
        $this->assertSame(['used' => 1, 'limit' => 5], $data['usage']);
        $this->assertTrue($seen['ok']);
        $this->assertSame([['id' => $card->id, 'name' => 'Karta', 'type' => $card->type, 'currency' => 'UZS', 'balance' => '2500000.00']], $seen['data']['wallets']);

        // The model got the static prompt, the user context and every tool.
        $first = $this->llm->requests[0];
        $this->assertStringContainsString('Kunim', $first->system);
        $this->assertStringContainsString('2026-12-21 15:00', $first->context); // Tashkent = UTC+5
        $this->assertContains('create_transaction', array_column($first->tools, 'name'));

        // Only the visible conversation is listed; tool traffic stays internal.
        $messages = $this->getJson("/api/v1/ai/conversations/{$id}/messages", $this->as($this->user))->assertOk()->json('data');
        $this->assertSame(['assistant', 'user'], array_column($messages, 'role'));
        $this->assertArrayNotHasKey('tool_calls', $messages[0]);

        $this->getJson("/api/v1/ai/conversations/{$id}", $this->as($this->user))->assertOk()->assertJsonPath('data.title', 'Balansim qancha?');
        $this->getJson('/api/v1/ai/usage', $this->as($this->user))->assertOk()
            ->assertJsonPath('data.used', 1)->assertJsonPath('data.limit', 5)->assertJsonPath('data.remaining', 4);
    }

    public function test_write_tool_only_creates_a_pending_action_until_confirmed(): void
    {
        $cash = $this->wallet($this->user, 1_000_000_00, 'UZS', ['name' => 'Naqd']);
        $food = $this->category($this->user, 'expense', ['name' => 'Oziq-ovqat']);

        $this->llm->push(
            FakeProvider::tool('create_transaction', ['type' => 'expense', 'amount' => '150000', 'wallet_id' => $cash->id, 'category_id' => $food->id]),
            function (LlmRequest $r) {
                $result = self::lastToolResult($r);
                self::assertSame('awaiting_user_confirmation', $result['data']['status'] ?? $result['status']);

                return FakeProvider::text('150 000 so‘mlik xarajatni tasdiqlang.');
            },
        );

        $data = $this->send($this->conversation(), 'Bugun ovqatga 150 ming sarfladim');

        $this->assertCount(1, $data['pending_actions']);
        $action = $data['pending_actions'][0];
        $this->assertSame('create_transaction', $action['tool_name']);
        $this->assertSame('pending', $action['status']);
        $this->assertSame('Xarajat: 150 000 UZS · Oziq-ovqat · Naqd · 21.12.2026 15:00', $action['summary']);
        $this->assertSame('150000.00', $action['payload']['amount']);
        $this->assertSame($data['message']['id'], $action['message_id']);

        // Nothing was written.
        $this->assertSame(0, Transaction::query()->count());
        $this->assertSame(1_000_000_00, $this->balance($cash));

        // The card is attached to the visible reply.
        $this->getJson("/api/v1/ai/conversations/{$action['conversation_id']}/messages", $this->as($this->user))
            ->assertJsonPath('data.0.pending_actions.0.id', $action['id']);

        $this->postJson("/api/v1/ai/pending-actions/{$action['id']}/confirm", [], $this->as($this->user))
            ->assertOk()
            ->assertJsonPath('data.status', 'executed')
            ->assertJsonPath('data.result.type', 'transaction');

        $tx = Transaction::query()->sole();
        $this->assertSame('ai', $tx->source);
        $this->assertSame(150_000_00, $tx->amount_minor);
        $this->assertSame($food->id, $tx->category_id);
        $this->assertSame(850_000_00, $this->balance($cash));
        $this->assertLedgerConsistent();
        $this->assertDatabaseHas('audit_logs', ['user_id' => $this->user->id, 'action' => 'transaction.created', 'actor' => 'ai']);
        $this->assertDatabaseHas('audit_logs', ['user_id' => $this->user->id, 'action' => 'ai_action.confirmed', 'actor' => 'user']);

        // A second tap (or a replay) never executes twice.
        $this->postJson("/api/v1/ai/pending-actions/{$action['id']}/confirm", [], $this->as($this->user))
            ->assertStatus(409)->assertJsonPath('error.code', 'CONFLICT');
        $this->assertSame(1, Transaction::query()->count());
    }

    public function test_confirm_with_user_edits_revalidates(): void
    {
        $cash = $this->wallet($this->user, 1_000_000_00);
        $action = $this->proposeExpense($cash->id, '150000');

        // Unknown fields cannot be smuggled in through the overrides.
        $this->postJson("/api/v1/ai/pending-actions/{$action['id']}/confirm", ['payload_overrides' => ['user_id' => User::factory()->create()->id]], $this->as($this->user))
            ->assertStatus(422)->assertJsonPath('error.code', 'VALIDATION_FAILED');
        $this->postJson("/api/v1/ai/pending-actions/{$action['id']}/confirm", ['payload_overrides' => ['amount' => '-5']], $this->as($this->user))
            ->assertStatus(422);
        $this->assertSame('pending', AiPendingAction::query()->findOrFail($action['id'])->status);

        $this->postJson("/api/v1/ai/pending-actions/{$action['id']}/confirm", ['payload_overrides' => ['amount' => '120000', 'note' => 'Bozor']], $this->as($this->user))
            ->assertOk()
            ->assertJsonPath('data.payload.amount', '120000.00')
            ->assertJsonPath('data.summary', fn (string $s) => str_starts_with($s, 'Xarajat: 120 000 UZS'));

        $tx = Transaction::query()->sole();
        $this->assertSame(120_000_00, $tx->amount_minor);
        $this->assertSame('Bozor', $tx->note);
    }

    public function test_reject_and_expiry(): void
    {
        $cash = $this->wallet($this->user, 1_000_000_00);

        $rejected = $this->proposeExpense($cash->id, '1000');
        $this->postJson("/api/v1/ai/pending-actions/{$rejected['id']}/reject", [], $this->as($this->user))
            ->assertOk()->assertJsonPath('data.status', 'rejected');
        $this->postJson("/api/v1/ai/pending-actions/{$rejected['id']}/confirm", [], $this->as($this->user))->assertStatus(409);

        $expired = $this->proposeExpense($cash->id, '2000');
        Carbon::setTestNow(now()->addHours(25));
        $this->getJson("/api/v1/ai/pending-actions/{$expired['id']}", $this->as($this->user))->assertJsonPath('data.status', 'expired');
        $this->postJson("/api/v1/ai/pending-actions/{$expired['id']}/confirm", [], $this->as($this->user))
            ->assertStatus(410)->assertJsonPath('error.code', 'ACTION_EXPIRED');
        $this->assertSame('expired', AiPendingAction::query()->findOrFail($expired['id'])->status);
        $this->assertSame(0, Transaction::query()->count());

        $this->getJson('/api/v1/ai/pending-actions?filter[status]=pending', $this->as($this->user))->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/ai/pending-actions?filter[status]=rejected', $this->as($this->user))->assertJsonCount(1, 'data');
    }

    public function test_task_with_reminder_complete_task_and_goal_contribution(): void
    {
        $goal = Goal::factory()->for($this->user)->create(['title' => 'Kitob o‘qish']);
        $open = Task::factory()->for($this->user)->create(['title' => 'Hisobot yozish']);
        $card = $this->wallet($this->user, 5_000_000_00, 'UZS', ['name' => 'Karta']);
        $savings = $this->wallet($this->user, 0, 'UZS', ['name' => 'Jamg‘arma', 'type' => 'savings']);
        $laptop = Goal::factory()->for($this->user)->financial(10_000_000_00)->create(['title' => 'Noutbuk', 'wallet_id' => $savings->id]);

        $this->llm->push(
            FakeProvider::tools([
                ['create_task', ['title' => 'Internet to‘lovi', 'scheduled_for' => '2026-12-22', 'priority' => 'high', 'goal_id' => $goal->id, 'remind_at' => '2026-12-22 10:00']],
                ['complete_task', ['task_id' => $open->id]],
                ['contribute_to_goal', ['goal_id' => $laptop->id, 'from_wallet_id' => $card->id, 'amount' => '500000']],
            ]),
            FakeProvider::text('Uchta amalni tasdiqlang.'),
        );

        $actions = $this->send($this->conversation(), 'Ertaga internet to‘lovini eslat, hisobotni yopdim, noutbukka 500 ming qo‘y')['pending_actions'];
        $this->assertSame(['create_task', 'complete_task', 'contribute_to_goal'], array_column($actions, 'tool_name'));
        $this->assertSame('Vazifa: Internet to‘lovi · 22.12.2026 · Eslatma 22.12.2026 10:00', $actions[0]['summary']);
        $this->assertSame('pending', $open->fresh()?->status);

        foreach ($actions as $action) {
            $this->postJson("/api/v1/ai/pending-actions/{$action['id']}/confirm", [], $this->as($this->user))->assertOk()->assertJsonPath('data.status', 'executed');
        }

        $task = Task::query()->where('title', 'Internet to‘lovi')->sole();
        $this->assertSame('ai', $task->source);
        $this->assertSame($goal->id, $task->goal_id);
        $this->assertSame('2026-12-22', $task->scheduled_for?->toDateString());
        $reminder = Reminder::query()->sole();
        $this->assertSame('2026-12-22 05:00:00', $reminder->remind_at->utc()->format('Y-m-d H:i:s'));

        $this->assertSame('completed', $open->fresh()?->status);
        $this->assertSame(500_000_00, $this->balance($savings));
        $this->assertSame(500_000_00, $laptop->fresh()?->current_amount_minor);
        $this->assertLedgerConsistent();
    }

    public function test_history_is_replayed_and_tool_results_are_stored(): void
    {
        $this->wallet($this->user, 100_00);
        $this->llm->push(FakeProvider::tool('get_balances', [], 'Bir daqiqa', 'toolu_a'), FakeProvider::text('100 UZS.'));
        $id = $this->conversation();
        $this->send($id, 'Balans?');

        $this->llm->push(FakeProvider::text('Arzimaydi!'));
        $this->send($id, 'Rahmat');

        $second = $this->llm->requests[2];
        $this->assertSame(['user', 'assistant', 'tool', 'assistant', 'user'], array_map(fn (LlmMessage $m) => $m->role, $second->messages));
        $this->assertSame('toolu_a_0', $second->messages[1]->toolCalls[0]->id);
        $this->assertSame('toolu_a_0', $second->messages[2]->toolCallId);
        $this->assertSame('Rahmat', $second->messages[4]->content);
        $this->assertSame(2, $this->getJson('/api/v1/ai/usage', $this->as($this->user))->json('data.used'));
    }

    public function test_free_plan_daily_limit(): void
    {
        $id = $this->conversation();
        for ($i = 0; $i < 5; $i++) {
            $this->send($id, "Salom {$i}");
        }

        $this->postJson("/api/v1/ai/conversations/{$id}/messages", ['content' => 'Yana'], $this->as($this->user))
            ->assertStatus(403)
            ->assertJsonPath('error.code', 'PLAN_LIMIT_REACHED')
            ->assertJsonPath('error.details.limit', 'ai_messages_per_day')
            ->assertJsonPath('error.details.allowed', 5);
        $this->assertCount(5, $this->llm->requests);

        // A new day (user time zone) resets the quota.
        Carbon::setTestNow('2026-12-21 19:30:00'); // 00:30 in Tashkent
        $this->send($id, 'Yangi kun');
    }

    public function test_provider_failure_returns_503_and_gives_the_message_back(): void
    {
        $this->llm->push(new LlmUnavailable('down'));
        $id = $this->conversation();

        $this->postJson("/api/v1/ai/conversations/{$id}/messages", ['content' => 'Salom'], $this->as($this->user))
            ->assertStatus(503)->assertJsonPath('error.code', 'SERVICE_UNAVAILABLE');
        $this->assertSame(0, $this->getJson('/api/v1/ai/usage', $this->as($this->user))->json('data.used'));
        // The unanswered message is removed too, so sending it again does not duplicate it.
        $this->getJson("/api/v1/ai/conversations/{$id}/messages", $this->as($this->user))->assertJsonCount(0, 'data');

        // The next turn works normally.
        $this->llm->push(FakeProvider::text('Endi ishlayapman.'));
        $this->assertSame('Endi ishlayapman.', $this->send($id, 'Qayta')['message']['content']);
    }

    public function test_refusal_and_empty_answers_get_a_localized_text(): void
    {
        $this->llm->push(new LlmResponse(null, [], LlmResponse::STOP_REFUSAL, 'fake'));
        $id = $this->conversation();
        $this->assertSame(__('assistant.refused'), $this->send($id, '...')['message']['content']);

        $this->llm->push(new LlmResponse(null, [], LlmResponse::STOP_MAX_TOKENS, 'fake'));
        $this->assertSame(__('assistant.no_answer'), $this->send($id, '...')['message']['content']);
    }

    public function test_tool_loop_is_bounded(): void
    {
        config(['nova.ai.max_tool_rounds' => 3]);
        $this->llm->push(...array_fill(0, 5, FakeProvider::tool('get_balances')));

        $data = $this->send($this->conversation(), 'Cheksiz');

        $this->assertCount(3, $this->llm->requests);
        $this->assertSame(__('assistant.tool_limit'), $data['message']['content']);
    }

    public function test_conversation_crud(): void
    {
        $h = $this->as($this->user);
        $id = $this->postJson('/api/v1/ai/conversations', ['title' => 'Byudjet'], $h)->assertCreated()->json('data.id');
        $this->patchJson("/api/v1/ai/conversations/{$id}", ['title' => 'Yangi nom'], $h)->assertOk()->assertJsonPath('data.title', 'Yangi nom');
        $this->getJson('/api/v1/ai/conversations', $h)->assertOk()->assertJsonCount(1, 'data');
        $this->deleteJson("/api/v1/ai/conversations/{$id}", [], $h)->assertOk()->assertJsonPath('data', null);
        $this->getJson("/api/v1/ai/conversations/{$id}", $h)->assertNotFound();
        $this->getJson('/api/v1/ai/conversations', $h)->assertJsonCount(0, 'data');
    }

    /**
     * @return array<string, mixed>
     */
    private function proposeExpense(string $walletId, string $amount): array
    {
        $this->llm->push(
            FakeProvider::tool('create_transaction', ['type' => 'expense', 'amount' => $amount, 'wallet_id' => $walletId]),
            FakeProvider::text('Tasdiqlang.'),
        );

        return $this->send($this->conversation(), 'Xarajat')['pending_actions'][0];
    }
}
