<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Resources;

use App\Modules\Money\Models\Debt;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Debt
 */
final class DebtResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'direction' => $this->direction,
            'counterparty_name' => $this->counterparty_name,
            'counterparty_phone' => $this->counterparty_phone,
            'amount' => Amount::toDecimal($this->amount_minor, $this->currency),
            'paid' => Amount::toDecimal($this->paid_minor, $this->currency),
            'remaining' => Amount::toDecimal($this->amount_minor - $this->paid_minor, $this->currency),
            'currency' => $this->currency,
            'wallet_id' => $this->wallet_id,
            'issued_at' => $this->issued_at->toDateString(),
            'due_date' => $this->due_date?->toDateString(),
            'status' => $this->status,
            'note' => $this->note,
            'payments' => DebtPaymentResource::collection($this->whenLoaded('payments')),
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
