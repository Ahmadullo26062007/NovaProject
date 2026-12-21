<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * Tariff reference data (seeded by migration). Limits: null means unlimited.
 *
 * @property string $code free|plus|pro
 * @property string $name
 * @property int $price_minor
 * @property string $currency
 * @property array<string, int|null> $limits
 * @property array<string, bool> $features
 */
class Plan extends Model
{
    public const FREE = 'free';

    protected $primaryKey = 'code';

    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'price_minor' => 'integer',
            'limits' => 'array',
            'features' => 'array',
            'is_active' => 'boolean',
        ];
    }

    public function limit(string $key): ?int
    {
        $value = $this->limits[$key] ?? null;

        return $value === null ? null : (int) $value;
    }

    public function allows(string $feature): bool
    {
        return (bool) ($this->features[$feature] ?? false);
    }
}
