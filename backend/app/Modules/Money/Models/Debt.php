<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * @property string $direction lent|borrowed
 * @property string $counterparty_name
 * @property string|null $counterparty_phone Encrypted at rest.
 * @property int $amount_minor
 * @property int $paid_minor
 * @property string $currency
 * @property string $status open|paid|cancelled
 */
class Debt extends SyncableModel
{
    protected $table = 'debts';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'counterparty_phone' => 'encrypted',
            'amount_minor' => 'integer',
            'paid_minor' => 'integer',
            'issued_at' => 'date',
            'due_date' => 'date',
        ]);
    }

    /**
     * @return HasMany<DebtPayment, $this>
     */
    public function payments(): HasMany
    {
        return $this->hasMany(DebtPayment::class);
    }

    /**
     * @return BelongsTo<Wallet, $this>
     */
    public function wallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class);
    }
}
