<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Modules\Goals\Models\Goal;
use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property string $type income|expense|transfer
 * @property string $wallet_id
 * @property string|null $transfer_wallet_id
 * @property string|null $category_id
 * @property int $amount_minor
 * @property string $currency
 * @property int|null $transfer_amount_minor
 * @property Carbon $occurred_at
 * @property string|null $goal_id
 * @property string $source
 * @property Carbon|null $recurring_occurrence
 */
class Transaction extends SyncableModel
{
    protected $table = 'transactions';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'amount_minor' => 'integer',
            'transfer_amount_minor' => 'integer',
            'occurred_at' => 'datetime',
            'recurring_occurrence' => 'date',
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
     * @return BelongsTo<Wallet, $this>
     */
    public function transferWallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class, 'transfer_wallet_id')->withTrashed();
    }

    /**
     * @return BelongsTo<Category, $this>
     */
    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class)->withTrashed();
    }

    /**
     * @return BelongsTo<Goal, $this>
     */
    public function goal(): BelongsTo
    {
        return $this->belongsTo(Goal::class);
    }

    /**
     * @return BelongsTo<RecurringTransaction, $this>
     */
    public function recurringTransaction(): BelongsTo
    {
        return $this->belongsTo(RecurringTransaction::class);
    }
}
