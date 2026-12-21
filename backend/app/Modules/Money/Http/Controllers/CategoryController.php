<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Categories\DeleteCategory;
use App\Modules\Money\Actions\Categories\SaveCategory;
use App\Modules\Money\Http\Requests\CategoryRequest;
use App\Modules\Money\Http\Resources\CategoryResource;
use App\Modules\Money\Models\Category;
use App\Support\Http\ApiResponse;
use App\Support\Http\Concerns\PaginatesCursor;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;

final class CategoryController
{
    use PaginatesCursor;

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $filters = $this->filters($request);

        $categories = Category::query()->ownedBy($user)
            ->when(in_array($filters['type'] ?? null, ['income', 'expense'], true), fn ($q) => $q->where('type', $filters['type']))
            ->when(! $request->boolean('include_archived'), fn ($q) => $q->where('is_archived', false))
            ->orderBy('type')->orderBy('sort_order')->orderBy('name')
            ->get();

        return ApiResponse::success(CategoryResource::collection($categories));
    }

    public function store(CategoryRequest $request, SaveCategory $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::created(new CategoryResource($save($user, Arr::except($request->validated(), ['id']), id: $request->input('id'))));
    }

    public function update(CategoryRequest $request, Category $category, SaveCategory $save): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return ApiResponse::success(new CategoryResource($save($user, Arr::except($request->validated(), ['id']), $category)));
    }

    public function destroy(Request $request, Category $category, DeleteCategory $delete): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $request->validate(['reassign_to' => ['sometimes', 'nullable', 'uuid']]);
        $delete($user, $category, $request->input('reassign_to'));

        return ApiResponse::noContent();
    }
}
