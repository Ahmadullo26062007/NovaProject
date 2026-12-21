<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * An AI-proposed write that runs only after the user confirms it (ADR-005).
 *
 * @property string $id
 * @property string $conversation_id
 * @property string $tool_name
 * @property array<string, mixed> $payload
 * @property string $summary
 * @property string $status pending|confirmed|rejected|expired|executed|failed
 * @property array<string, mixed>|null $result
 * @property Carbon $expires_at
 * @property string|null $message_id
 * @property string|null $error
 * @property Carbon|null $decided_at
 * @property Carbon|null $executed_at
 * @property Carbon $created_at
 */
class AiPendingAction extends Model
{
    use BelongsToUser, HasUuids;

    protected $guarded = ['id', 'user_id'];

    protected function casts(): array
    {
        return [
            'payload' => 'array',
            'result' => 'array',
            'expires_at' => 'datetime',
            'decided_at' => 'datetime',
            'executed_at' => 'datetime',
        ];
    }

    /**
     * @return BelongsTo<AiConversation, $this>
     */
    public function conversation(): BelongsTo
    {
        return $this->belongsTo(AiConversation::class, 'conversation_id');
    }

    public function isExpired(): bool
    {
        return $this->status === 'pending' && $this->expires_at->isPast();
    }

    /** Status as the client should see it (an overdue pending action is expired even before the sweep). */
    public function effectiveStatus(): string
    {
        return $this->isExpired() ? 'expired' : $this->status;
    }
}
