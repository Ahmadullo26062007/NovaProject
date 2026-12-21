<?php

declare(strict_types=1);

namespace App\Modules\Goals;

use App\Modules\Goals\Listeners\RecalculateGoalAmounts;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Money\Events\TransactionsChanged;
use App\Support\Http\Routing\OwnedBinding;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\Facades\Event;

/**
 * Goals, milestones, progress.
 */
final class GoalsServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'goal' => Goal::class,
            'goal_milestone' => GoalMilestone::class,
        ]);

        Event::listen(TransactionsChanged::class, RecalculateGoalAmounts::class);

        OwnedBinding::register('goal', Goal::class);
        OwnedBinding::register('milestone', GoalMilestone::class);
    }
}
