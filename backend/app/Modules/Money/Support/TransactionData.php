<?php

declare(strict_types=1);

namespace App\Modules\Money\Support;

use Illuminate\Support\Carbon;

/**
 * Validated input for creating/updating a transaction. Amounts are already minor units.
 * Used by REST, AI tools and sync alike.
 */
final readonly class TransactionData
{
    public function __construct(
        public string $type,
        public string $walletId,
        public int $amountMinor,
        public Carbon $occurredAt,
        public ?string $categoryId = null,
        public ?string $transferWalletId = null,
        public ?int $transferAmountMinor = null,
        public ?string $note = null,
        public ?string $goalId = null,
        public string $source = 'manual',
        public ?string $id = null,
        public ?string $recurringTransactionId = null,
        public ?string $recurringOccurrence = null,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function attributes(): array
    {
        return [
            'type' => $this->type,
            'wallet_id' => $this->walletId,
            'transfer_wallet_id' => $this->type === 'transfer' ? $this->transferWalletId : null,
            'category_id' => $this->type === 'transfer' ? null : $this->categoryId,
            'amount_minor' => $this->amountMinor,
            'transfer_amount_minor' => $this->type === 'transfer' ? $this->transferAmountMinor : null,
            'occurred_at' => $this->occurredAt,
            'note' => $this->note,
            'goal_id' => $this->goalId,
        ];
    }
}
