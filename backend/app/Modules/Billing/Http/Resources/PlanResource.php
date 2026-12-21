<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Resources;

use App\Modules\Billing\Models\Plan;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Plan
 */
final class PlanResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'code' => $this->code,
            'name' => $this->name,
            'price' => ['amount' => Amount::toDecimal($this->price_minor, $this->currency), 'currency' => $this->currency],
            'interval' => $this->interval,
            'limits' => $this->limits,
            'features' => $this->features,
        ];
    }
}
