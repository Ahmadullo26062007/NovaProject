<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Support;

use App\Modules\Assistant\Llm\ToolCall;
use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Assistant\Tools\ToolArguments;
use App\Modules\Assistant\Tools\ToolRegistry;
use App\Modules\Assistant\Tools\WriteTool;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * Runs one tool call for the authenticated user:
 *   unknown tool / bad arguments → error result for the model
 *   read tool  → query scoped to the user → result for the model
 *   write tool → validated proposal stored as ai_pending_actions(status=pending) — NOT executed
 */
final class ToolExecutor
{
    public function __construct(private readonly ToolRegistry $registry) {}

    /**
     * @return array{content: string, is_error: bool, pending: AiPendingAction|null}
     */
    public function run(User $user, AiConversation $conversation, AiMessage $assistant, ToolCall $call, int $pendingSoFar): array
    {
        $tool = $this->registry->find($call->name);
        if ($tool === null) {
            return $this->error('unknown_tool', __('assistant.unknown_tool'));
        }

        try {
            $args = ToolArguments::validate($tool, $call->input);

            if ($tool instanceof ReadTool) {
                return $this->ok(['data' => $tool->run($user, $args)]);
            }

            if ($tool instanceof WriteTool) {
                if ($pendingSoFar >= (int) config('nova.ai.max_pending_per_turn', 5)) {
                    return $this->error('too_many_actions', __('assistant.too_many_actions'));
                }

                $prepared = $tool->prepare($user, $args);

                $pending = new AiPendingAction([
                    'conversation_id' => $conversation->id,
                    'message_id' => $assistant->id,
                    'tool_name' => $tool->name(),
                    'payload' => $prepared->payload,
                    'summary' => mb_substr($prepared->summary, 0, 500),
                    'status' => 'pending',
                    'expires_at' => now()->addHours((int) config('nova.ai.pending_ttl_hours', 24)),
                ]);
                $pending->user_id = $user->id; // from the session, never from the model
                $pending->save();

                return $this->ok([
                    'status' => 'awaiting_user_confirmation',
                    'pending_action_id' => $pending->id,
                    'summary' => $pending->summary,
                ], $pending);
            }

            return $this->error('unknown_tool', __('assistant.unknown_tool'));
        } catch (ValidationException $e) {
            return $this->error('validation_failed', __('assistant.invalid_arguments'), $e->errors());
        } catch (ApiException $e) {
            return $this->error(strtolower($e->errorCode->value), $e->getMessage());
        } catch (Throwable $e) {
            report($e);

            return $this->error('internal_error', __('assistant.tool_failed'));
        }
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array{content: string, is_error: bool, pending: AiPendingAction|null}
     */
    private function ok(array $data, ?AiPendingAction $pending = null): array
    {
        return ['content' => self::json(['ok' => true] + $data), 'is_error' => false, 'pending' => $pending];
    }

    /**
     * @param  array<string, mixed>  $fields
     * @return array{content: string, is_error: bool, pending: null}
     */
    private function error(string $code, string $message, array $fields = []): array
    {
        return [
            'content' => self::json(array_filter(['ok' => false, 'error' => $code, 'message' => $message, 'fields' => $fields ?: null], fn ($v) => $v !== null)),
            'is_error' => true,
            'pending' => null,
        ];
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private static function json(array $data): string
    {
        return (string) json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRESERVE_ZERO_FRACTION);
    }
}
