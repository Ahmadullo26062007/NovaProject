<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Resources;

use App\Modules\Money\Models\Budget;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Budget
 */
final class BudgetResource extends JsonResource
{
    public int $spentMinor = 0;

    public function withSpent(int $spentMinor): self
    {
        $this->spentMinor = $spentMinor;

        return $this;
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'period' => $this->period,
            'amount' => Amount::toDecimal($this->amount_minor, $this->currency),
            'currency' => $this->currency,
            'alert_thresholds' => $this->alert_thresholds,
            'starts_on' => $this->starts_on->toDateString(),
            'ends_on' => $this->ends_on?->toDateString(),
            'spent' => Amount::toDecimal($this->spentMinor, $this->currency),
            'remaining' => Amount::toDecimal(max(0, $this->amount_minor - $this->spentMinor), $this->currency),
            'overspent' => Amount::toDecimal(max(0, $this->spentMinor - $this->amount_minor), $this->currency),
            // Whole percent, integer arithmetic (no floats).
            'percent' => intdiv($this->spentMinor * 100, $this->amount_minor),
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
