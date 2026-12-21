<?php

declare(strict_types=1);

namespace App\Modules\Assistant;

use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;

/**
 * Central AI assistant: providers, tools, conversations, pending actions (stage 14).
 */
final class AssistantServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'ai_conversation' => AiConversation::class,
            'ai_message' => AiMessage::class,
            'ai_pending_action' => AiPendingAction::class,
        ]);
    }
}
