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
use App\Modules\Assistant\Support\AiUsage;
use App\Modules\Identity\Models\User;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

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
        $current = $usage->current($user);

        return ApiResponse::created([
            'message' => new MessageResource($result['message']),
            'pending_actions' => PendingActionResource::collection($result['pending_actions']),
            'usage' => ['used' => $current['used'], 'limit' => $current['limit']],
        ]);
    }
}
