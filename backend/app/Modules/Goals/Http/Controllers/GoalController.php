<?php

declare(strict_types=1);

namespace App\Modules\Goals\Http\Controllers;

use App\Modules\Goals\Actions\ContributeToGoal;
use App\Modules\Goals\Actions\DeleteGoal;
use App\Modules\Goals\Actions\SaveGoal;
use App\Modules\Goals\Http\Requests\GoalRequest;
use App\Modules\Goals\Http\Resources\GoalResource;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Support\GoalProgress;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Http\Resources\TransactionResource;
use App\Modules\Money\Support\MoneyInput;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

final class GoalController
{
    use PaginatesCursor;

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $f = $this->filters($request);

        $goals = GoalProgress::withCounts(Goal::query()->ownedBy($user))
            ->when(in_array($f['status'] ?? null, ['active', 'completed', 'archived', 'cancelled'], true), fn ($q) => $q->where('status', $f['status']))
            ->when(in_array($f['type'] ?? null, ['financial', 'habit', 'learning', 'general'], true), fn ($q) => $q->where('type', $f['type']))
            ->orderByRaw("status = 'active' DESC")->orderByRaw('target_date ASC NULLS LAST')->orderBy('id')
            ->cursorPaginate($this->perPage($request));

        return ApiResponse::paginated(GoalResource::collection($goals->items()), $goals);
    }

    public function store(GoalRequest $request, SaveGoal $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        [$goal, $created] = $save->create($user, $this->attributes($request, $user), $request->input('id'));
        $resource = new GoalResource($goal->load('milestones'));

        return $created ? ApiResponse::created($resource) : ApiResponse::success($resource);
    }

    public function show(Goal $goal): JsonResponse
    {
        return ApiResponse::success(new GoalResource($goal->load(['milestones' => fn ($q) => $q->orderBy('sort_order')])));
    }

    public function update(GoalRequest $request, Goal $goal, SaveGoal $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $goal = $save->update($user, $goal, $this->attributes($request, $user, $goal));

        return ApiResponse::success(new GoalResource($goal->load(['milestones' => fn ($q) => $q->orderBy('sort_order')])));
    }

    public function destroy(Request $request, Goal $goal, DeleteGoal $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $delete($user, $goal);

        return ApiResponse::noContent();
    }

    public function progress(Request $request, Goal $goal, GoalProgress $progress): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success($progress->of($goal, $user));
    }

    public function contribute(Request $request, Goal $goal, ContributeToGoal $contribute): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $data = $request->validate([
            'id' => ['sometimes', 'uuid'],
            'from_wallet_id' => ['required', 'uuid'],
            'amount' => ['required', 'string', MoneyInput::RULE],
            'note' => ['sometimes', 'nullable', 'string', 'max:500'],
        ]);

        [$transaction, $created] = $contribute(
            $user,
            $goal,
            $data['from_wallet_id'],
            MoneyInput::minor($data['amount'], $goal->currency ?? $user->base_currency, 'amount'),
            $data['note'] ?? null,
            $data['id'] ?? null,
        );

        $payload = [
            'goal' => new GoalResource($goal->refresh()),
            'transaction' => new TransactionResource($transaction->load(['category', 'wallet', 'transferWallet'])),
        ];

        return $created ? ApiResponse::created($payload) : ApiResponse::success($payload);
    }

    /**
     * @return array<string, mixed>
     */
    private function attributes(GoalRequest $request, User $user, ?Goal $goal = null): array
    {
        $attributes = Arr::except($request->validated(), ['id', 'target_amount']);

        if ($request->has('target_amount')) {
            $currency = $request->input('currency', $goal !== null && $goal->currency !== null ? $goal->currency : $user->base_currency);
            $attributes['target_amount_minor'] = MoneyInput::nullableMinor($request->input('target_amount'), (string) $currency, 'target_amount');
        }

        return $attributes;
    }
}
