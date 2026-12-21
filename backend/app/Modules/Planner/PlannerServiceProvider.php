<?php

declare(strict_types=1);

namespace App\Modules\Planner;

use App\Modules\Planner\Console\MaterializeRecurringTasksCommand;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use App\Support\Http\Routing\OwnedBinding;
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

        OwnedBinding::register('task', Task::class);
        OwnedBinding::register('reminder', Reminder::class);

        if ($this->app->runningInConsole()) {
            $this->commands([MaterializeRecurringTasksCommand::class]);
        }
    }
}
