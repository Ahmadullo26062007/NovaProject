<?php

declare(strict_types=1);

namespace App\Modules\Planner\Console;

use App\Modules\Planner\Actions\MaterializeRecurringTasks;
use Illuminate\Console\Command;

final class MaterializeRecurringTasksCommand extends Command
{
    protected $signature = 'nova:tasks:materialize';

    protected $description = 'Create upcoming occurrences of recurring tasks';

    public function handle(MaterializeRecurringTasks $materialize): int
    {
        $this->info('Created '.$materialize->all().' occurrence(s).');

        return self::SUCCESS;
    }
}
