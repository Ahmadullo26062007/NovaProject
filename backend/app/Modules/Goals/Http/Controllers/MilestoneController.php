<?php

declare(strict_types=1);

namespace App\Modules\Goals\Http\Controllers;

use App\Modules\Goals\Actions\ManageMilestones;
use App\Modules\Goals\Http\Requests\MilestoneRequest;
use App\Modules\Goals\Http\Resources\MilestoneResource;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

final class MilestoneController
{
    public function __construct(private readonly ManageMilestones $milestones) {}

    public function index(Goal $goal): JsonResponse
    {
        return ApiResponse::success(MilestoneResource::collection($goal->milestones()->orderBy('sort_order')->get()));
    }

    public function store(MilestoneRequest $request, Goal $goal): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::created(new MilestoneResource($this->milestones->create($user, $goal, Arr::except($request->validated(), ['id']), $request->input('id'))));
    }

    public function update(MilestoneRequest $request, Goal $goal, GoalMilestone $milestone): JsonResponse
    {
        $this->assertBelongs($goal, $milestone);

        return ApiResponse::success(new MilestoneResource($this->milestones->update($milestone, Arr::except($request->validated(), ['id']))));
    }

    public function destroy(Goal $goal, GoalMilestone $milestone): JsonResponse
    {
        $this->assertBelongs($goal, $milestone);
        $milestone->delete();

        return ApiResponse::noContent();
    }

    public function reorder(Request $request, Goal $goal): JsonResponse
    {
        $ids = $request->validate(['ids' => ['required', 'array', 'max:500'], 'ids.*' => ['uuid']])['ids'];
        $this->milestones->reorder($goal, array_values($ids));

        return ApiResponse::success(MilestoneResource::collection($goal->milestones()->orderBy('sort_order')->get()));
    }

    private function assertBelongs(Goal $goal, GoalMilestone $milestone): void
    {
        if ($milestone->goal_id !== $goal->id) {
            throw new ApiException(ErrorCode::NotFound);
        }
    }
}
