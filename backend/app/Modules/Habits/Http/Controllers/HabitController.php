<?php

declare(strict_types=1);

namespace App\Modules\Habits\Http\Controllers;

use App\Modules\Habits\Actions\DeleteHabit;
use App\Modules\Habits\Actions\LogHabit;
use App\Modules\Habits\Actions\SaveHabit;
use App\Modules\Habits\Http\Requests\HabitRequest;
use App\Modules\Habits\Http\Resources\HabitLogResource;
use App\Modules\Habits\Http\Resources\HabitResource;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Habits\Support\HabitAccess;
use App\Modules\Habits\Support\HabitStats;
use App\Modules\Identity\Models\User;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\ChecksRevision;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class HabitController
{
    use ChecksRevision;

    public function __construct(private readonly HabitStats $stats) {}

    public function index(Request $request, HabitAccess $access): JsonResponse
    {
        $archived = $request->validate(['filter.archived' => ['sometimes', 'boolean']])['filter']['archived'] ?? false;
        /** @var User $user */
        $user = $request->user();

        $habits = Habit::query()->ownedBy($user)->where('is_archived', (bool) $archived)->orderBy('created_at')->orderBy('id')->limit(200)->get();
        $stats = $this->stats->for($user, $habits);

        return ApiResponse::success(
            $habits->map(fn (Habit $h) => HabitResource::withStats($h, $stats[$h->id])->resolve($request))->all(),
            meta: ['plan_allows' => $access->allowed($user)],
        );
    }

    public function store(HabitRequest $request, SaveHabit $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        [$habit, $created] = $save->create($user, $request->habitAttributes(), $request->input('id'));
        $resource = $this->resource($user, $habit);

        return $created ? ApiResponse::created($resource) : ApiResponse::success($resource);
    }

    public function show(Request $request, Habit $habit): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(HabitResource::withStats($habit, $this->stats->for($user, [$habit], 35)[$habit->id]));
    }

    public function update(HabitRequest $request, Habit $habit, SaveHabit $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($habit, $request->input('base_revision'), HabitResource::class);

        return ApiResponse::success($this->resource($user, $save->update($user, $habit, $request->habitAttributes())));
    }

    public function destroy(Request $request, Habit $habit, DeleteHabit $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $this->assertRevision($habit, $request->query('base_revision'), HabitResource::class);
        $delete($user, $habit);

        return ApiResponse::noContent();
    }

    /**
     * PUT /habits/{habit}/logs/{date}: sets that day's count (0 = not done).
     */
    public function log(Request $request, Habit $habit, string $date, LogHabit $log): JsonResponse
    {
        $request->merge(['date' => $date]);
        $data = $request->validate([
            'date' => ['required', 'date_format:Y-m-d'],
            'count' => ['required', 'integer', 'between:0,1000'],
            'note' => ['sometimes', 'nullable', 'string', 'max:255'],
        ]);
        /** @var User $user */
        $user = $request->user();
        $log($user, $habit, $data['date'], (int) $data['count'], array_key_exists('note', $data) ? (string) $data['note'] : null);

        return ApiResponse::success($this->resource($user, $habit->refresh()));
    }

    public function logs(Request $request, Habit $habit): JsonResponse
    {
        $data = $request->validate([
            'from' => ['sometimes', 'date_format:Y-m-d'],
            'to' => ['sometimes', 'date_format:Y-m-d', 'after_or_equal:from'],
        ]);
        /** @var User $user */
        $user = $request->user();
        $today = $this->stats->today($user);
        $from = $data['from'] ?? $today->subDays(89)->toDateString();
        $to = $data['to'] ?? $today->toDateString();

        $logs = HabitLog::query()->where('habit_id', $habit->id)
            ->whereDate('logged_on', '>=', $from)->whereDate('logged_on', '<=', $to)
            ->orderBy('logged_on')->limit(400)->get();

        return ApiResponse::success(HabitLogResource::collection($logs)->resolve($request));
    }

    private function resource(User $user, Habit $habit): HabitResource
    {
        return HabitResource::withStats($habit, $this->stats->for($user, [$habit])[$habit->id]);
    }
}
