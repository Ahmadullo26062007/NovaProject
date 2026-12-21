<?php

declare(strict_types=1);

namespace App\Modules\Money\Models;

use App\Support\Models\SyncableModel;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * @property string $name
 * @property string $type cash|card|bank|savings|other
 * @property string $currency
 * @property int $initial_balance_minor
 * @property int $balance_minor Cached; changed only by the money ledger.
 * @property bool $include_in_total
 * @property bool $is_archived
 */
class Wallet extends SyncableModel
{
    protected $table = 'wallets';

    protected function casts(): array
    {
        return array_merge(parent::casts(), [
            'initial_balance_minor' => 'integer',
            'balance_minor' => 'integer',
            'include_in_total' => 'boolean',
            'is_archived' => 'boolean',
            'sort_order' => 'integer',
        ]);
    }

    /**
     * @return HasMany<Transaction, $this>
     */
    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class, 'wallet_id');
    }
}
