<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $plan_code
 * @property string $status active|trialing|past_due|cancelled|expired
 * @property string $provider system|click|payme|manual
 * @property Carbon|null $current_period_end
 * @property-read Plan $plan
 */
class Subscription extends Model
{
    use BelongsToUser, HasUuids;

    public const LIVE_STATUSES = ['active', 'trialing', 'past_due'];

    protected $guarded = ['id', 'user_id'];

    protected function casts(): array
    {
        return [
            'current_period_start' => 'datetime',
            'current_period_end' => 'datetime',
            'cancel_at_period_end' => 'boolean',
            'cancelled_at' => 'datetime',
        ];
    }

    /**
     * @return BelongsTo<Plan, $this>
     */
    public function plan(): BelongsTo
    {
        return $this->belongsTo(Plan::class, 'plan_code', 'code');
    }
}
