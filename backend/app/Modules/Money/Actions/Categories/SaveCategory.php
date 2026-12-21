<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Categories;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Transaction;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class SaveCategory
{
    /**
     * @param  array<string, mixed>  $attributes  validated: type, name, parent_id, icon, color, is_archived, sort_order
     */
    public function __invoke(User $user, array $attributes, ?Category $category = null, ?string $id = null): Category
    {
        $category ??= tap(new Category, function (Category $c) use ($user, $id) {
            $c->user_id = $user->id;
            if ($id !== null) {
                $c->id = $id;
            }
        });

        $type = $attributes['type'] ?? $category->type;

        if ($category->exists && $type !== $category->type && Transaction::query()->where('category_id', $category->id)->exists()) {
            throw ValidationException::withMessages(['type' => __('money.category_type_mismatch')]);
        }

        if (! empty($attributes['parent_id'])) {
            $parent = Category::query()->ownedBy($user)->find($attributes['parent_id']);

            // One level of nesting, same type, never itself.
            if ($parent === null || $parent->type !== $type || $parent->parent_id !== null || $parent->id === $category->id) {
                throw ValidationException::withMessages(['parent_id' => __('money.category_not_found')]);
            }
        }

        try {
            // Savepoint: a unique violation must not abort a surrounding transaction (PostgreSQL).
            DB::transaction(fn () => $category->fill($attributes)->save());
        } catch (UniqueConstraintViolationException) {
            throw ValidationException::withMessages(['name' => __('validation.unique', ['attribute' => __('validation.attributes.name')])]);
        }

        return $category;
    }
}
