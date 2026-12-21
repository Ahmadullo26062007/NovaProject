<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Categories;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Transaction;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * A used category is never silently emptied: its transactions and recurring rules must be
 * moved to another category of the same type (docs/API.md §2.5).
 */
final class DeleteCategory
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user, Category $category, ?string $reassignTo): void
    {
        DB::transaction(function () use ($user, $category, $reassignTo) {
            $used = Transaction::query()->where('category_id', $category->id)->exists()
                || RecurringTransaction::query()->where('category_id', $category->id)->exists();

            $target = null;
            if ($reassignTo !== null) {
                $target = Category::query()->ownedBy($user)->find($reassignTo);
                if ($target === null || $target->id === $category->id || $target->type !== $category->type) {
                    throw ValidationException::withMessages(['reassign_to' => __('money.category_reassign_invalid')]);
                }
            } elseif ($used) {
                throw ValidationException::withMessages(['reassign_to' => __('money.category_reassign_required')]);
            }

            if ($target !== null) {
                // Bulk updates go through the revision trigger, so offline clients receive the moves.
                Transaction::query()->where('category_id', $category->id)->update(['category_id' => $target->id, 'updated_at' => now()]);
                RecurringTransaction::query()->where('category_id', $category->id)->update(['category_id' => $target->id, 'updated_at' => now()]);
            }

            Budget::query()->where('category_id', $category->id)->get()->each->delete();
            Category::query()->where('parent_id', $category->id)->update(['parent_id' => null, 'updated_at' => now()]);
            $category->delete();

            $this->audit->record('category.deleted', userId: $user->id, subject: $category, changes: ['reassigned_to' => $target?->id]);
        });
    }
}
