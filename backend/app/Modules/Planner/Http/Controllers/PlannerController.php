<?php

declare(strict_types=1);

namespace App\Modules\Planner\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Http\Resources\TaskResource;
use App\Modules\Planner\Models\Task;
use App\Modules\Planner\Support\PlannerViews;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

final class PlannerController
{
    public function __construct(private readonly PlannerViews $views) {}

    public function day(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $today = now($user->timezone)->toDateString();
        $date = $request->validate(['date' => ['sometimes', 'date_format:Y-m-d']])['date'] ?? $today;

        $tasks = $this->views->tasksBetween($user, $date, $date);

        return ApiResponse::success([
            'date' => $date,
            'tasks' => TaskResource::collection($tasks),
            // Overdue work is shown on today's page only.
            'overdue' => $date === $today ? TaskResource::collection($this->views->overdue($user, $date)) : [],
            'payments' => $this->views->paymentsBetween($user, $date, $date)[$date] ?? [],
            'summary' => [
                'total' => $tasks->count(),
                'completed' => $tasks->where('status', 'completed')->count(),
            ],
        ]);
    }

    public function week(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $start = $this->views->weekStart(
            $user,
            $request->validate(['start' => ['sometimes', 'date_format:Y-m-d']])['start'] ?? now($user->timezone)->toDateString(),
        );
        $end = $start->copy()->addDays(6);

        $tasks = $this->views->tasksBetween($user, $start->toDateString(), $end->toDateString())
            ->groupBy(fn (Task $t) => $this->views->dayOf($t, $user));
        $payments = $this->views->paymentsBetween($user, $start->toDateString(), $end->toDateString());

        $days = [];
        for ($d = $start->copy(); $d->lte($end); $d->addDay()) {
            $key = $d->toDateString();
            $days[] = [
                'date' => $key,
                'tasks' => TaskResource::collection($tasks->get($key, collect())),
                'payments' => $payments[$key] ?? [],
            ];
        }

        return ApiResponse::success(['start' => $start->toDateString(), 'end' => $end->toDateString(), 'days' => $days]);
    }

    public function calendar(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $month = $request->validate(['month' => ['sometimes', 'date_format:Y-m']])['month'] ?? now($user->timezone)->format('Y-m');
        $first = Carbon::createFromFormat('!Y-m', $month) ?: now();
        $from = $first->copy()->startOfMonth()->toDateString();
        $to = $first->copy()->endOfMonth()->toDateString();

        $tasks = $this->views->tasksBetween($user, $from, $to)->groupBy(fn (Task $t) => $this->views->dayOf($t, $user));
        $payments = $this->views->paymentsBetween($user, $from, $to);

        $days = [];
        foreach (collect($tasks->keys())->merge(array_keys($payments))->unique()->sort() as $date) {
            $dayTasks = $tasks->get($date, collect());
            $days[] = [
                'date' => $date,
                'tasks' => $dayTasks->count(),
                'completed' => $dayTasks->where('status', 'completed')->count(),
                'payments' => count($payments[$date] ?? []),
            ];
        }

        return ApiResponse::success(['month' => $month, 'days' => $days]);
    }
}
