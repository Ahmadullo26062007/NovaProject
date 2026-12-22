<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Http\Controllers;

use App\Modules\Assistant\Actions\RunAssistantTurn;
use App\Modules\Assistant\Http\Requests\ConversationRequest;
use App\Modules\Assistant\Http\Requests\SendMessageRequest;
use App\Modules\Assistant\Http\Resources\ConversationResource;
use App\Modules\Assistant\Http\Resources\MessageResource;
use App\Modules\Assistant\Http\Resources\PendingActionResource;
use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Assistant\Support\AiUsage;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Throwable;

final class ConversationController
{
    use PaginatesCursor;

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $page = AiConversation::query()->ownedBy($user)
            ->orderByRaw('last_message_at DESC NULLS LAST')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(ConversationResource::collection($page->items()), $page);
    }

    public function store(ConversationRequest $request): JsonResponse
    {
        $conversation = new AiConversation(['title' => $request->validated('title')]);
        $conversation->user_id = (string) $request->user()?->getAuthIdentifier();
        $conversation->save();

        return ApiResponse::created(new ConversationResource($conversation));
    }

    public function show(AiConversation $conversation): JsonResponse
    {
        return ApiResponse::success(new ConversationResource($conversation));
    }

    public function update(ConversationRequest $request, AiConversation $conversation): JsonResponse
    {
        $conversation->update(['title' => $request->validated('title')]);

        return ApiResponse::success(new ConversationResource($conversation));
    }

    public function destroy(AiConversation $conversation): JsonResponse
    {
        $conversation->delete();

        return ApiResponse::success(null);
    }

    /**
     * Visible chat messages, newest first (cursor). Tool traffic is internal and never listed.
     */
    public function messages(Request $request, AiConversation $conversation): JsonResponse
    {
        $page = AiMessage::query()
            ->where('conversation_id', $conversation->id)
            ->whereIn('role', ['user', 'assistant'])
            ->whereNotNull('content')
            ->with('pendingActions')
            ->orderByDesc('created_at')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(MessageResource::collection($page->items()), $page);
    }

    public function send(SendMessageRequest $request, AiConversation $conversation, RunAssistantTurn $turn, AiUsage $usage): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $result = $turn($user, $conversation, $request->content());

        return ApiResponse::created($this->turnPayload($result, $usage->current($user)));
    }

    /**
     * Same turn as send(), streamed as server-sent events (docs/API.md §2.9):
     * `delta` {text} while the model writes, `round`/`tool` between tool rounds, then `done` with
     * send()'s payload, or `error` {code, message}. Request errors (auth, validation, 404) are
     * normal JSON responses because they happen before the stream opens.
     */
    public function stream(SendMessageRequest $request, AiConversation $conversation, RunAssistantTurn $turn, AiUsage $usage): StreamedResponse
    {
        /** @var User $user */
        $user = $request->user();
        $content = $request->content();

        return response()->stream(function () use ($user, $conversation, $content, $turn, $usage) {
            $send = static function (string $event, array $data): void {
                echo 'event: '.$event."\n".'data: '.json_encode($data, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)."\n\n";
                if (ob_get_level() > 0) {
                    ob_flush();
                }
                flush();
            };

            try {
                $result = $turn($user, $conversation, $content, $send);
                $send('done', $this->turnPayload($result, $usage->current($user)));
            } catch (ApiException $e) {
                $send('error', ['code' => $e->errorCode->value, 'message' => $e->getMessage(), 'status' => $e->status(), 'details' => (object) $e->details]);
            } catch (Throwable $e) {
                report($e);
                $send('error', ['code' => ErrorCode::ServerError->value, 'message' => __(ErrorCode::ServerError->messageKey()), 'status' => 500, 'details' => (object) []]);
            }
        }, 200, [
            'Content-Type' => 'text/event-stream; charset=UTF-8',
            'Cache-Control' => 'no-cache, no-transform',
            'X-Accel-Buffering' => 'no', // nginx: pass events through as they are written
        ]);
    }

    /**
     * @param  array{message: AiMessage, pending_actions: list<AiPendingAction>}  $result
     * @param  array{used: int, limit: int|null}  $current
     * @return array<string, mixed>
     */
    private function turnPayload(array $result, array $current): array
    {
        return [
            'message' => (new MessageResource($result['message']))->resolve(),
            'pending_actions' => PendingActionResource::collection($result['pending_actions'])->resolve(),
            'usage' => ['used' => $current['used'], 'limit' => $current['limit']],
        ];
    }
}
