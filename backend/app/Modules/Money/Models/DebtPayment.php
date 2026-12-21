<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property string $debt_id
 * @property int $amount_minor
 * @property Carbon $paid_at
 * @property string|null $transaction_id
 */
class DebtPayment extends SyncableModel
{
    protected $table = 'debt_payments';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'amount_minor' => 'integer',
            'paid_at' => 'datetime',
        ]);
    }

    /**
     * @return BelongsTo<Debt, $this>
     */
    public function debt(): BelongsTo
    {
        return $this->belongsTo(Debt::class)->withTrashed();
    }

    /**
     * @return BelongsTo<Wallet, $this>
     */
    public function wallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class)->withTrashed();
    }

    /**
     * @return BelongsTo<Transaction, $this>
     */
    public function transaction(): BelongsTo
    {
        return $this->belongsTo(Transaction::class);
    }
}
