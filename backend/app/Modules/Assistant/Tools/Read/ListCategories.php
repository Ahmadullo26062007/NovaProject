<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Category;
use Illuminate\Validation\Rule;

final class ListCategories implements ReadTool
{
    public function name(): string
    {
        return 'list_categories';
    }

    public function description(): string
    {
        return "List the user's income or expense categories (id, name, type). Use it to pick category_id for a transaction.";
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'type' => ToolFormat::enum(['income', 'expense'], 'Only categories of this type. Omit for both.'),
        ]);
    }

    public function rules(): array
    {
        return ['type' => ['sometimes', Rule::in(['income', 'expense'])]];
    }

    public function run(User $user, array $args): array
    {
        $categories = Category::query()->ownedBy($user)->where('is_archived', false)
            ->when(isset($args['type']), fn ($q) => $q->where('type', $args['type']))
            ->orderBy('type')->orderBy('sort_order')->orderBy('name')->limit(200)->get();

        return ['categories' => $categories->map(fn (Category $c) => [
            'id' => $c->id,
            'name' => $c->name,
            'type' => $c->type,
        ])->values()->all()];
    }
}
