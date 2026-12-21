<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Actions\ChangeTaskStatus;
use App\Modules\Planner\Actions\DeleteTask;
use App\Modules\Planner\Actions\SaveTask;
use App\Modules\Planner\Http\Requests\TaskRequest;
use App\Modules\Planner\Http\Resources\TaskResource;
use App\Modules\Planner\Models\Task;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\ChecksRevision;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;

final class TaskController
{
    use ChecksRevision, PaginatesCursor;

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $f = $this->filters($request) + $request->only(['date', 'from', 'to', 'status', 'priority', 'goal_id']);
        $date = static fn (mixed $v): ?string => is_string($v) && preg_match('/^\d{4}-\d{2}-\d{2}$/', $v) === 1 ? $v : null;
        $from = $date($f['date'] ?? null) ?? $date($f['from'] ?? null);
        $to = $date($f['date'] ?? null) ?? $date($f['to'] ?? null);

        $page = Task::query()->ownedBy($user)
            ->when($from, fn (Builder $q, string $d) => $q->where(fn (Builder $w) => $w->where('scheduled_for', '>=', $d)
                ->orWhere(fn (Builder $w) => $w->whereNull('scheduled_for')->where('due_at', '>=', Carbon::parse($d, $user->timezone)->startOfDay()->utc()))))
            ->when($to, fn (Builder $q, string $d) => $q->where(fn (Builder $w) => $w->where('scheduled_for', '<=', $d)
                ->orWhere(fn (Builder $w) => $w->whereNull('scheduled_for')->where('due_at', '<=', Carbon::parse($d, $user->timezone)->endOfDay()->utc()))))
            ->when(in_array($f['status'] ?? null, ['pending', 'in_progress', 'completed', 'cancelled'], true), fn (Builder $q) => $q->where('status', $f['status']))
            ->when(in_array($f['priority'] ?? null, ['low', 'medium', 'high', 'urgent'], true), fn (Builder $q) => $q->where('priority', $f['priority']))
            ->when(is_string($f['goal_id'] ?? null) && Str::isUuid($f['goal_id']), fn (Builder $q) => $q->where('goal_id', $f['goal_id']))
            ->orderByRaw('scheduled_for ASC NULLS LAST')->orderBy('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(TaskResource::collection($page->items()), $page);
    }

    public function store(TaskRequest $request, SaveTask $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        [$task, $created] = $save->create($user, $request->taskAttributes(), $request->input('id'));

        return $created ? ApiResponse::created(new TaskResource($task)) : ApiResponse::success(new TaskResource($task));
    }

    public function show(Task $task): JsonResponse
    {
        return ApiResponse::success(new TaskResource($task));
    }

    public function update(TaskRequest $request, Task $task, SaveTask $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($task, $request->input('base_revision'), TaskResource::class);

        $task = $save->update($user, $task, $request->taskAttributes(), $request->string('scope', 'single')->value());

        return ApiResponse::success(new TaskResource($task));
    }

    public function destroy(Request $request, Task $task, DeleteTask $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $scope = $request->validate(['scope' => ['sometimes', 'in:single,series']])['scope'] ?? 'single';
        $this->assertRevision($task, $request->query('base_revision'), TaskResource::class);
        $delete($user, $task, $scope);

        return ApiResponse::noContent();
    }

    public function complete(Request $request, Task $task, ChangeTaskStatus $status): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new TaskResource($status->complete($user, $task)));
    }

    public function reopen(Request $request, Task $task, ChangeTaskStatus $status): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new TaskResource($status->reopen($user, $task)));
    }
}
