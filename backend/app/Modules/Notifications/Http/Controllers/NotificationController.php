<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Http\Resources\NotificationResource;
use App\Modules\Notifications\Models\Notification;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class NotificationController
{
    use PaginatesCursor;

    /**
     * History, newest first; `meta.unread_count` feeds the bell badge.
     */
    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $page = Notification::query()->ownedBy($user)
            ->when($request->boolean('filter.unread'), fn ($q) => $q->whereNull('read_at'))
            ->orderByDesc('created_at')->orderByDesc('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(NotificationResource::collection($page->items()), $page, [
            'unread_count' => Notification::query()->ownedBy($user)->whereNull('read_at')->count(),
        ]);
    }

    public function read(Notification $notification): JsonResponse
    {
        if ($notification->read_at === null) {
            $notification->read_at = now();
            $notification->save();
        }

        return ApiResponse::success(new NotificationResource($notification));
    }

    public function readAll(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $count = Notification::query()->ownedBy($user)->whereNull('read_at')->update(['read_at' => now()]);

        return ApiResponse::success(['updated' => $count]);
    }
}
