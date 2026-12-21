<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Models;

use App\Support\Models\Concerns\BelongsToUser;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string|null $title
 * @property Carbon|null $last_message_at
 */
class AiConversation extends Model
{
    use BelongsToUser, HasUuids, SoftDeletes;

    protected $guarded = ['id', 'user_id'];

    protected function casts(): array
    {
        return ['last_message_at' => 'datetime'];
    }

    /**
     * @return HasMany<AiMessage, $this>
     */
    public function messages(): HasMany
    {
        return $this->hasMany(AiMessage::class, 'conversation_id');
    }

    /**
     * @return HasMany<AiPendingAction, $this>
     */
    public function pendingActions(): HasMany
    {
        return $this->hasMany(AiPendingAction::class, 'conversation_id');
    }
}
