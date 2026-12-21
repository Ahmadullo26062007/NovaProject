<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Resources;

use App\Modules\Money\Models\Transaction;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Transaction
 */
final class TransactionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'wallet_id' => $this->wallet_id,
            'transfer_wallet_id' => $this->transfer_wallet_id,
            'category_id' => $this->category_id,
            'amount' => Amount::toDecimal($this->amount_minor, $this->currency),
            'transfer_amount' => $this->transfer_amount_minor === null || $this->transferWallet === null
                ? null
                : Amount::toDecimal($this->transfer_amount_minor, $this->transferWallet->currency),
            'currency' => $this->currency,
            'occurred_at' => $this->occurred_at->toIso8601ZuluString(),
            'note' => $this->note,
            'goal_id' => $this->goal_id,
            'source' => $this->source,
            'recurring_transaction_id' => $this->recurring_transaction_id,
            'category' => new CategoryResource($this->whenLoaded('category')),
            'wallet' => new WalletResource($this->whenLoaded('wallet')),
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
