<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * @property string $type income|expense
 * @property string $name
 * @property string|null $system_key
 * @property string|null $parent_id
 */
class Category extends SyncableModel
{
    protected $table = 'categories';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'is_archived' => 'boolean',
            'sort_order' => 'integer',
        ]);
    }

    /**
     * @return BelongsTo<Category, $this>
     */
    public function parent(): BelongsTo
    {
        return $this->belongsTo(Category::class, 'parent_id');
    }

    /**
     * @return HasMany<Category, $this>
     */
    public function children(): HasMany
    {
        return $this->hasMany(Category::class, 'parent_id');
    }
}
