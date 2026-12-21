<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Support;

use App\Modules\Assistant\Llm\LlmMessage;
use App\Modules\Assistant\Llm\ToolCall;
use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;

/**
 * Rebuilds the provider-neutral history from ai_messages. The result is deterministic for the same rows,
 * so the request prefix stays byte-identical between turns (prompt cache, preserved thinking).
 */
final class ConversationHistory
{
    /**
     * @return list<LlmMessage>
     */
    public function load(AiConversation $conversation): array
    {
        $rows = AiMessage::query()
            ->where('conversation_id', $conversation->id)
            ->orderByDesc('created_at')->orderByDesc('id')
            ->limit((int) config('nova.ai.history_messages', 200))
            ->get()
            ->reverse()
            ->values();

        // A window must start with a user turn (never with orphaned tool results).
        while ($rows->isNotEmpty() && $rows->first()->role !== 'user') {
            $rows->shift();
        }

        $messages = [];
        $open = []; // tool_call ids of the last assistant turn still waiting for a result

        foreach ($rows as $row) {
            if ($row->role !== 'tool') {
                $messages = $this->closeOpen($messages, $open);
            }

            if ($row->role === 'tool') {
                if (! isset($open[$row->tool_call_id])) {
                    continue;
                }
                unset($open[$row->tool_call_id]);
                $messages[] = LlmMessage::toolResult((string) $row->tool_call_id, (string) $row->content, self::isError($row->content));
            } elseif ($row->role === 'assistant') {
                $calls = array_map(fn (array $c) => ToolCall::fromArray($c), $row->tool_calls ?? []);
                $messages[] = new LlmMessage('assistant', $row->content, $calls, providerContent: $row->provider_content, provider: $row->provider);
                $open = array_fill_keys(array_map(fn (ToolCall $c) => $c->id, $calls), true);
            } else {
                $messages[] = LlmMessage::user((string) $row->content);
            }
        }

        return $this->closeOpen($messages, $open);
    }

    /**
     * An interrupted turn (crash between tool call and result) would make the provider reject the history.
     *
     * @param  list<LlmMessage>  $messages
     * @param  array<string, true>  $open
     * @return list<LlmMessage>
     */
    private function closeOpen(array $messages, array &$open): array
    {
        foreach (array_keys($open) as $id) {
            $messages[] = LlmMessage::toolResult((string) $id, (string) json_encode(['ok' => false, 'error' => 'interrupted']), true);
        }
        $open = [];

        return $messages;
    }

    public static function isError(?string $content): bool
    {
        $decoded = json_decode((string) $content, true);

        return is_array($decoded) && ($decoded['ok'] ?? true) === false;
    }
}
