<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property string|null $category_id
 * @property int $amount_minor
 * @property string $currency
 * @property list<int> $alert_thresholds
 * @property Carbon $starts_on
 * @property Carbon|null $ends_on
 */
class Budget extends SyncableModel
{
    protected $table = 'budgets';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'amount_minor' => 'integer',
            'alert_thresholds' => 'array',
            'starts_on' => 'date',
            'ends_on' => 'date',
        ]);
    }

    /**
     * @return BelongsTo<Category, $this>
     */
    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }
}
