<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Http\Controllers;

use App\Modules\Assistant\Actions\DecidePendingAction;
use App\Modules\Assistant\Http\Requests\ConfirmActionRequest;
use App\Modules\Assistant\Http\Resources\PendingActionResource;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Identity\Models\User;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

final class PendingActionController
{
    use PaginatesCursor;

    private const STATUSES = ['pending', 'confirmed', 'rejected', 'expired', 'executed', 'failed'];

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        DecidePendingAction::expireOverdue($user);

        $status = $this->filters($request)['status'] ?? null;
        $page = AiPendingAction::query()->ownedBy($user)
            ->when(in_array($status, self::STATUSES, true), fn ($q) => $q->where('status', $status))
            ->when(Str::isUuid((string) $request->query('conversation_id')), fn ($q) => $q->where('conversation_id', $request->query('conversation_id')))
            ->orderByDesc('created_at')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(PendingActionResource::collection($page->items()), $page);
    }

    public function show(AiPendingAction $action): JsonResponse
    {
        return ApiResponse::success(new PendingActionResource($action));
    }

    public function confirm(ConfirmActionRequest $request, AiPendingAction $action, DecidePendingAction $decide): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new PendingActionResource($decide->confirm($user, $action, $request->overrides())));
    }

    public function reject(Request $request, AiPendingAction $action, DecidePendingAction $decide): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new PendingActionResource($decide->reject($user, $action)));
    }
}
