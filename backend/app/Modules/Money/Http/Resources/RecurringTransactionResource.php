<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Resources;

use App\Modules\Money\Models\RecurringTransaction;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin RecurringTransaction
 */
final class RecurringTransactionResource extends JsonResource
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
            'category_id' => $this->category_id,
            'amount' => Amount::toDecimal($this->amount_minor, $this->currency),
            'currency' => $this->currency,
            'note' => $this->note,
            'frequency' => $this->frequency,
            'interval' => $this->interval,
            'day_of_month' => $this->day_of_month,
            'weekdays' => $this->weekdays,
            'starts_on' => $this->starts_on->toDateString(),
            'ends_on' => $this->ends_on?->toDateString(),
            'next_run_on' => $this->next_run_on->toDateString(),
            'last_run_on' => $this->last_run_on?->toDateString(),
            'auto_create' => $this->auto_create,
            'is_active' => $this->is_active,
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
