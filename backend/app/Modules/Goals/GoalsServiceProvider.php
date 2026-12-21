<?php

declare(strict_types=1);

namespace App\Modules\Goals;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;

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
    }
}
