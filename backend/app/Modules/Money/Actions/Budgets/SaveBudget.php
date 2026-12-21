<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Budgets;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Category;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * One monthly budget per expense category, plus at most one overall budget (category_id = null).
 */
final class SaveBudget
{
    /**
     * @param  array<string, mixed>  $attributes  validated: category_id, currency, alert_thresholds, starts_on, ends_on (+ amount_minor)
     */
    public function __invoke(User $user, array $attributes, ?Budget $budget = null, ?string $id = null): Budget
    {
        $budget ??= tap(new Budget, function (Budget $b) use ($user, $id) {
            $b->user_id = $user->id;
            if ($id !== null) {
                $b->id = $id;
            }
            $b->currency = $user->base_currency;
            $b->starts_on = now($user->timezone)->startOfMonth();
        });

        if (! empty($attributes['category_id'])) {
            $category = Category::query()->ownedBy($user)->find($attributes['category_id']);
            if ($category === null || $category->type !== 'expense') {
                throw ValidationException::withMessages(['category_id' => __('money.category_not_found')]);
            }
        }

        try {
            // Savepoint: a unique violation must not abort a surrounding transaction (PostgreSQL).
            DB::transaction(fn () => $budget->fill($attributes)->save());
        } catch (UniqueConstraintViolationException) {
            throw ValidationException::withMessages(['category_id' => __('validation.unique', ['attribute' => 'category_id'])]);
        }

        return $budget;
    }
}
