<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Actions;

use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmRequest;
use App\Modules\Assistant\Llm\LlmResponse;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Assistant\Support\AiUsage;
use App\Modules\Assistant\Support\AssistantContext;
use App\Modules\Assistant\Support\ConversationHistory;
use App\Modules\Assistant\Support\ToolExecutor;
use App\Modules\Assistant\Tools\ToolRegistry;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Closure;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

/**
 * One user message → assistant reply. The tool loop is driven here (not by the provider) so that every
 * tool call passes through ToolExecutor: user-scoped reads, and writes that only become pending actions.
 */
final class RunAssistantTurn
{
    private Carbon $clock;

    public function __construct(
        private readonly LlmProvider $llm,
        private readonly ToolRegistry $tools,
        private readonly ToolExecutor $executor,
        private readonly ConversationHistory $history,
        private readonly AssistantContext $context,
        private readonly AiUsage $usage,
    ) {}

    /** @var (Closure(string, array<string, mixed>): void)|null */
    private ?Closure $emit = null;

    /**
     * @param  (Closure(string, array<string, mixed>): void)|null  $emit  streaming: receives `delta` {text},
     *                                                                    `round` {round} and `tool` {name} events
     * @return array{message: AiMessage, pending_actions: list<AiPendingAction>}
     */
    public function __invoke(User $user, AiConversation $conversation, string $content, ?Closure $emit = null): array
    {
        $this->emit = $emit;
        $this->usage->reserve($user);
        $last = AiMessage::query()->where('conversation_id', $conversation->id)->max('created_at');
        $this->clock = $last !== null && Carbon::parse($last)->gte(now()) ? Carbon::parse($last) : now();

        $question = $this->store($user, $conversation, ['role' => 'user', 'content' => $content]);

        $request = fn () => new LlmRequest(
            system: $this->context->system(),
            context: $this->context->for($user),
            messages: $this->history->load($conversation),
            tools: $this->tools->definitions(),
        );

        /** @var list<AiPendingAction> $pending */
        $pending = [];
        $rounds = max(1, (int) config('nova.ai.max_tool_rounds', 6));
        $final = null;

        for ($round = 1; $round <= $rounds; $round++) {
            if ($round > 1) {
                $this->emit('round', ['round' => $round]); // the client starts a fresh reply bubble
            }
            $response = $this->ask($user, $request(), $round === 1 ? $question : null);
            $assistant = $this->storeAssistant($user, $conversation, $response);
            $final = $assistant;

            if (! $response->wantsTools()) {
                break;
            }

            $lastRound = $round === $rounds;
            foreach ($response->toolCalls as $call) {
                $this->emit('tool', ['name' => $call->name]);
                $outcome = $lastRound
                    ? ['content' => (string) json_encode(['ok' => false, 'error' => 'tool_limit']), 'is_error' => true, 'pending' => null]
                    : $this->executor->run($user, $conversation, $assistant, $call, count($pending));

                $this->store($user, $conversation, [
                    'role' => 'tool',
                    'content' => $outcome['content'],
                    'tool_call_id' => $call->id,
                    'tool_name' => mb_substr($call->name, 0, 60),
                ]);

                if ($outcome['pending'] !== null) {
                    $pending[] = $outcome['pending'];
                }
            }

            if ($lastRound) {
                $final = $this->store($user, $conversation, ['role' => 'assistant', 'content' => __('assistant.tool_limit')]);
            }
        }

        /** @var AiMessage $final */
        if ($final->content === null || trim($final->content) === '') {
            $final->content = $pending !== [] ? __('assistant.confirm_cards') : __('assistant.no_answer');
            $final->save();
        }

        // Confirmation cards hang on the visible final reply.
        foreach ($pending as $action) {
            $action->message_id = $final->id;
            $action->save();
        }

        $conversation->last_message_at = now();
        $conversation->title ??= Str::limit(trim(preg_replace('/\s+/u', ' ', $content) ?? $content), 60, '…');
        $conversation->save();

        return ['message' => $final, 'pending_actions' => $pending];
    }

    /**
     * @param  AiMessage|null  $question  the user's message on the first round: if nothing was
     *                                    answered yet, the turn is undone (message removed, usage
     *                                    given back) so the client can simply send it again.
     */
    private function ask(User $user, LlmRequest $request, ?AiMessage $question): LlmResponse
    {
        try {
            $emit = $this->emit;

            return $emit === null
                ? $this->llm->complete($request)
                : $this->llm->stream($request, fn (string $text) => $emit('delta', ['text' => $text]));
        } catch (LlmUnavailable $e) {
            // No user content and no secrets in the log line.
            Log::warning('assistant.provider_failed', ['provider' => $this->llm->name(), 'reason' => $e->getMessage()]);
            if ($question !== null) {
                $question->delete();
                $this->usage->release($user);
            }

            throw new ApiException(
                $e->rateLimited ? ErrorCode::TooManyRequests : ErrorCode::ServiceUnavailable,
                __('assistant.unavailable'),
            );
        }
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function emit(string $event, array $data): void
    {
        if ($this->emit !== null) {
            ($this->emit)($event, $data);
        }
    }

    private function storeAssistant(User $user, AiConversation $conversation, LlmResponse $response): AiMessage
    {
        $this->usage->addTokens($user, $response->inputTokens, $response->outputTokens);
        $refused = $response->stopReason === LlmResponse::STOP_REFUSAL;

        return $this->store($user, $conversation, [
            'role' => 'assistant',
            'content' => $refused ? __('assistant.refused') : $response->text,
            'tool_calls' => $response->toolCalls === [] ? null : array_map(fn ($c) => $c->toArray(), $response->toolCalls),
            // A refused turn is replayed as plain text, not as the provider's partial blocks.
            'provider_content' => $refused ? null : $response->providerContent,
            'provider' => $this->llm->name(),
            'model' => mb_substr($response->model, 0, 60),
            'input_tokens' => $response->inputTokens,
            'output_tokens' => $response->outputTokens,
        ]);
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function store(User $user, AiConversation $conversation, array $attributes): AiMessage
    {
        $message = new AiMessage($attributes + ['conversation_id' => $conversation->id]);
        $message->user_id = $user->id;
        // Strictly increasing timestamps keep the history order deterministic, even with a frozen test clock.
        $this->clock = $this->clock->copy()->addMicrosecond();
        $message->created_at = $this->clock;
        $message->save();

        return $message;
    }
}
