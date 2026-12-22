<?php

declare(strict_types=1);

namespace App\Modules\Assistant;

use App\Modules\Assistant\Console\ExpirePendingActionsCommand;
use App\Modules\Assistant\Llm\LlmProvider;
use App\Modules\Assistant\Llm\LlmUnavailable;
use App\Modules\Assistant\Llm\Providers\AnthropicProvider;
use App\Modules\Assistant\Llm\Providers\FakeProvider;
use App\Modules\Assistant\Llm\Providers\UnconfiguredProvider;
use App\Modules\Assistant\Models\AiConversation;
use App\Modules\Assistant\Models\AiMessage;
use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Assistant\Tools\Read\GetBalances;
use App\Modules\Assistant\Tools\Read\GetSpendingSummary;
use App\Modules\Assistant\Tools\Read\ListCategories;
use App\Modules\Assistant\Tools\Read\ListGoals;
use App\Modules\Assistant\Tools\Read\ListHabits;
use App\Modules\Assistant\Tools\Read\ListTasks;
use App\Modules\Assistant\Tools\Read\ListTransactions;
use App\Modules\Assistant\Tools\Read\SearchMemory;
use App\Modules\Assistant\Tools\ToolRegistry;
use App\Modules\Assistant\Tools\Write\CompleteTask;
use App\Modules\Assistant\Tools\Write\ContributeToGoal;
use App\Modules\Assistant\Tools\Write\CreateTask;
use App\Modules\Assistant\Tools\Write\CreateTransaction;
use App\Modules\Assistant\Tools\Write\SaveNoteTool;
use App\Support\Http\Routing\OwnedBinding;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Contracts\Foundation\Application;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Central AI assistant: providers, tools, conversations, pending actions (stage 14).
 */
final class AssistantServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    /**
     * Every tool the model can call. Adding a capability = adding a class here (and its tests).
     */
    public const TOOLS = [
        GetBalances::class,
        GetSpendingSummary::class,
        ListCategories::class,
        ListGoals::class,
        ListHabits::class,
        SearchMemory::class,
        ListTasks::class,
        ListTransactions::class,
        CompleteTask::class,
        ContributeToGoal::class,
        CreateTask::class,
        SaveNoteTool::class,
        CreateTransaction::class,
    ];

    public function register(): void
    {
        $this->app->singleton(LlmProvider::class, function (): LlmProvider {
            $driver = (string) config('nova.ai.provider', 'anthropic');

            try {
                return match ($driver) {
                    'fake' => new FakeProvider,
                    'anthropic' => AnthropicProvider::fromConfig((array) config('nova.ai.anthropic')),
                    default => new UnconfiguredProvider($driver, "Unknown AI provider [{$driver}]."),
                };
            } catch (LlmUnavailable $e) {
                return new UnconfiguredProvider($driver, $e->getMessage());
            }
        });

        $this->app->singleton(ToolRegistry::class, fn (Application $app) => new ToolRegistry(
            array_map(fn (string $class) => $app->make($class), self::TOOLS),
        ));
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'ai_conversation' => AiConversation::class,
            'ai_message' => AiMessage::class,
            'ai_pending_action' => AiPendingAction::class,
        ]);

        OwnedBinding::register('conversation', AiConversation::class);
        OwnedBinding::register('action', AiPendingAction::class);

        RateLimiter::for('ai', fn (Request $request) => Limit::perMinute((int) config('nova.ai.rate_per_minute', 20))
            ->by('ai:'.$request->user()?->getAuthIdentifier()));

        if ($this->app->runningInConsole()) {
            $this->commands([ExpirePendingActionsCommand::class]);
        }
    }
}
