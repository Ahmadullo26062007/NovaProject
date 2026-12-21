<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Budgets\SaveBudget;
use App\Modules\Money\Http\Requests\BudgetRequest;
use App\Modules\Money\Http\Resources\BudgetResource;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Support\BudgetCalculator;
use App\Modules\Money\Support\MoneyInput;
use App\Support\Http\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

final class BudgetController
{
    public function __construct(private readonly BudgetCalculator $calculator) {}

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $budgets = Budget::query()->ownedBy($user)->orderByRaw('category_id IS NOT NULL')->orderBy('created_at')->get();
        $spent = $this->calculator->spent($user, $budgets);

        return ApiResponse::success($budgets->map(fn (Budget $b) => (new BudgetResource($b))->withSpent($spent[$b->id] ?? 0))->values());
    }

    public function store(BudgetRequest $request, SaveBudget $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $currency = $request->string('currency', $user->base_currency)->value();

        $budget = $save($user, $this->attributes($request, $currency), id: $request->input('id'));

        return ApiResponse::created($this->resource($user, $budget));
    }

    public function update(BudgetRequest $request, Budget $budget, SaveBudget $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $budget = $save($user, $this->attributes($request, $request->string('currency', $budget->currency)->value()), $budget);

        return ApiResponse::success($this->resource($user, $budget));
    }

    public function destroy(Budget $budget): JsonResponse
    {
        $budget->delete();

        return ApiResponse::noContent();
    }

    /**
     * @return array<string, mixed>
     */
    private function attributes(BudgetRequest $request, string $currency): array
    {
        $attributes = Arr::except($request->validated(), ['id', 'amount']);
        if ($request->has('amount')) {
            $attributes['amount_minor'] = MoneyInput::minor($request->input('amount'), $currency, 'amount');
        }

        return $attributes;
    }

    private function resource(User $user, Budget $budget): BudgetResource
    {
        return (new BudgetResource($budget))->withSpent($this->calculator->spent($user, collect([$budget]))[$budget->id] ?? 0);
    }
}
