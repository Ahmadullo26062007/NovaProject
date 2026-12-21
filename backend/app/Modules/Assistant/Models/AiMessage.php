<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $conversation_id
 * @property string $role user|assistant|tool
 * @property string|null $content
 * @property array<int, mixed>|null $tool_calls
 * @property list<array<string, mixed>>|null $provider_content
 * @property string|null $tool_call_id
 * @property string|null $tool_name
 * @property string|null $provider
 * @property string|null $model
 * @property Carbon $created_at
 */
class AiMessage extends Model
{
    use BelongsToUser, HasUuids;

    public const UPDATED_AT = null;

    /** Microseconds keep the order of the rows written within one turn. */
    protected $dateFormat = 'Y-m-d H:i:s.uP';

    protected $guarded = ['id', 'user_id'];

    protected function casts(): array
    {
        return [
            'tool_calls' => 'array',
            'provider_content' => 'array',
            'input_tokens' => 'integer',
            'output_tokens' => 'integer',
        ];
    }

    /**
     * @return BelongsTo<AiConversation, $this>
     */
    public function conversation(): BelongsTo
    {
        return $this->belongsTo(AiConversation::class, 'conversation_id');
    }

    /**
     * Confirmation cards attached to this (final, visible) assistant message.
     *
     * @return HasMany<AiPendingAction, $this>
     */
    public function pendingActions(): HasMany
    {
        return $this->hasMany(AiPendingAction::class, 'message_id');
    }
}
