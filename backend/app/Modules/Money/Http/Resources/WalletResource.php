<?php

declare(strict_types=1);

namespace App\Modules\Money\Http\Resources;

use App\Modules\Money\Models\Wallet;
use App\Support\Money\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Wallet
 */
final class WalletResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'type' => $this->type,
            'currency' => $this->currency,
            'balance' => Amount::toDecimal($this->balance_minor, $this->currency),
            'initial_balance' => Amount::toDecimal($this->initial_balance_minor, $this->currency),
            'include_in_total' => $this->include_in_total,
            'is_archived' => $this->is_archived,
            'color' => $this->color,
            'icon' => $this->icon,
            'sort_order' => $this->sort_order,
            'revision' => $this->revision,
            'created_at' => $this->created_at?->toIso8601ZuluString(),
            'updated_at' => $this->updated_at?->toIso8601ZuluString(),
            'deleted_at' => $this->deleted_at?->toIso8601ZuluString(),
        ];
    }
}
