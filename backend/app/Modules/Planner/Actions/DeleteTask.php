<?php

declare(strict_types=1);

namespace App\Modules\Planner\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Task;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;

/**
 * scope=single on a recurring task cancels just that day (the row stays as the series'
 * exception, hidden from views); scope=series removes the series and its unfinished
 * occurrences, keeping completed ones as history.
 */
final class DeleteTask
{
    public function __construct(
        private readonly SaveTask $save,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(User $user, Task $task, string $scope = 'single', string $actor = AuditLogger::ACTOR_USER): void
    {
        DB::transaction(function () use ($user, $task, $scope, $actor) {
            $inSeries = $task->recurrence_parent_id !== null || $task->recurrence_rule !== null;

            if (! $inSeries) {
                $task->delete();
                $this->save->cancelReminders([$task->id]);
            } elseif ($scope === 'single') {
                $this->save->update($user, $task, ['status' => 'cancelled'], actor: $actor);
            } else {
                $master = $task->recurrence_parent_id !== null
                    ? Task::query()->ownedBy($user)->withTrashed()->findOrFail($task->recurrence_parent_id)
                    : $task;
                $removed = Task::query()->where('recurrence_parent_id', $master->id)->where('status', '<>', 'completed')->get();
                $removed->each->delete();
                $master->delete();
                $this->save->cancelReminders([$master->id, ...$removed->modelKeys()]);
            }

            $this->audit->record('task.deleted', userId: $user->id, subject: $task, actor: $actor, changes: ['scope' => $scope]);
        });
    }
}
