<?php

declare(strict_types=1);

namespace App\Modules\Planner;

use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;

/**
 * Tasks, reminders, calendar.
 */
final class PlannerServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'task' => Task::class,
            'reminder' => Reminder::class,
        ]);
    }
}
