<?php

declare(strict_types=1);

namespace App\Modules\Habits;

use App\Modules\Habits\Console\SendHabitRemindersCommand;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Support\Http\Routing\OwnedBinding;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;

/**
 * Habits and daily logs (stage 18).
 */
final class HabitsServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'habit' => Habit::class,
            'habit_log' => HabitLog::class,
        ]);

        OwnedBinding::register('habit', Habit::class);

        if ($this->app->runningInConsole()) {
            $this->commands([SendHabitRemindersCommand::class]);
        }
    }
}
