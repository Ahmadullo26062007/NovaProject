<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * @property string $type income|expense
 * @property int $amount_minor
 * @property string $currency
 * @property string $frequency daily|weekly|monthly|yearly
 * @property int $interval
 * @property list<int>|null $weekdays
 * @property Carbon $next_run_on
 * @property bool $is_active
 * @property Carbon $starts_on
 * @property Carbon|null $ends_on
 * @property Carbon|null $last_run_on
 */
class RecurringTransaction extends SyncableModel
{
    protected $table = 'recurring_transactions';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'amount_minor' => 'integer',
            'interval' => 'integer',
            'day_of_month' => 'integer',
            'weekdays' => 'array',
            'starts_on' => 'date',
            'ends_on' => 'date',
            'next_run_on' => 'date',
            'last_run_on' => 'date',
            'auto_create' => 'boolean',
            'is_active' => 'boolean',
        ]);
    }

    /**
     * @return BelongsTo<Wallet, $this>
     */
    public function wallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class)->withTrashed();
    }

    /**
     * @return BelongsTo<Category, $this>
     */
    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class)->withTrashed();
    }

    /**
     * @return HasMany<Transaction, $this>
     */
    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }
}
