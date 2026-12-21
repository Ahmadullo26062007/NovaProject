<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Actions\SaveReminder;
use App\Modules\Planner\Http\Requests\ReminderRequest;
use App\Modules\Planner\Http\Resources\ReminderResource;
use App\Modules\Planner\Models\Reminder;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Str;

final class ReminderController
{
    use PaginatesCursor;

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $f = $this->filters($request);

        $page = Reminder::query()->ownedBy($user)
            ->when(in_array($f['status'] ?? null, ['scheduled', 'sent', 'cancelled', 'failed'], true), fn ($q) => $q->where('status', $f['status']))
            ->when(is_string($f['task_id'] ?? null) && Str::isUuid($f['task_id']), fn ($q) => $q->where('remindable_type', 'task')->where('remindable_id', $f['task_id']))
            ->orderBy('remind_at')->orderBy('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(ReminderResource::collection($page->items()), $page);
    }

    public function store(ReminderRequest $request, SaveReminder $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::created(new ReminderResource($save($user, Arr::except($request->validated(), ['id']), id: $request->input('id'))));
    }

    public function update(ReminderRequest $request, Reminder $reminder, SaveReminder $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new ReminderResource($save($user, Arr::except($request->validated(), ['id']), $reminder)));
    }

    public function destroy(Reminder $reminder): JsonResponse
    {
        $reminder->delete();

        return ApiResponse::noContent();
    }
}
