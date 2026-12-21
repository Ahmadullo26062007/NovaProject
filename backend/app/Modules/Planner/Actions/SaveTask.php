<?php

declare(strict_types=1);

namespace App\Modules\Planner\Actions;

use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use App\Modules\Planner\Support\TaskRecurrence;
use App\Support\Audit\AuditLogger;
use App\Support\Models\ClientId;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use InvalidArgumentException;

/**
 * Creates and edits tasks (REST, AI tools and sync share this).
 *
 * Series edits (scope=series, or any change of the rule/start date):
 *  - rule or start changed → future unfinished occurrences are replaced by a fresh schedule;
 *  - only details changed  → future unfinished occurrences take over the new details.
 * Finished occurrences (completed) are history and never touched.
 */
final class SaveTask
{
    /** Fields an occurrence inherits from its series. */
    private const TEMPLATE = ['title', 'description', 'priority', 'goal_id', 'all_day', 'sort_order'];

    public function __construct(
        private readonly MaterializeRecurringTasks $materialize,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated task fields
     * @return array{0: Task, 1: bool} [task, created]
     */
    public function create(User $user, array $attributes, ?string $id = null, string $source = 'manual', string $actor = AuditLogger::ACTOR_USER): array
    {
        if (($existing = ClientId::existing(Task::class, $user, $id)) !== null) {
            return [$existing, false];
        }

        $task = DB::transaction(function () use ($user, $attributes, $id, $source, $actor) {
            $task = new Task;
            if ($id !== null) {
                $task->id = $id;
            }
            $task->user_id = $user->id;
            $task->source = $source;
            $task->status = 'pending';
            // Explicit defaults: the in-memory model is the template for occurrences.
            $task->priority = 'medium';
            $task->all_day = true;
            $task->sort_order = 0;

            $this->apply($user, $task, $attributes);
            $task->save();

            $this->materialize->forSeries($task);
            $this->audit->record('task.created', userId: $user->id, subject: $task, actor: $actor);

            return $task;
        });

        return [$task, true];
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    public function update(User $user, Task $task, array $attributes, string $scope = 'single', string $actor = AuditLogger::ACTOR_USER): Task
    {
        return DB::transaction(function () use ($user, $task, $attributes, $scope, $actor) {
            $isMaster = $task->recurrence_parent_id === null && $task->recurrence_rule !== null;
            $scheduleKeys = array_intersect(array_keys($attributes), ['recurrence_rule', 'scheduled_for']);

            if ($task->recurrence_parent_id !== null && array_key_exists('recurrence_rule', $attributes)) {
                throw ValidationException::withMessages(['recurrence_rule' => __('planner.occurrence_rule')]);
            }

            if ($scope === 'series' && ($task->recurrence_parent_id !== null || $isMaster)) {
                $master = $task->recurrence_parent_id !== null
                    ? Task::query()->ownedBy($user)->findOrFail($task->recurrence_parent_id)
                    : $task;

                // From an occurrence only the shared details can be changed for the whole series.
                $seriesAttributes = $task->recurrence_parent_id !== null
                    ? array_intersect_key($attributes, array_flip([...self::TEMPLATE, 'due_at']))
                    : $attributes;
                $this->updateSeries($user, $master, $seriesAttributes);

                // The edited occurrence itself (status etc.) is still applied to it.
                if ($task->id !== $master->id) {
                    $task->refresh();
                    $this->apply($user, $task, array_diff_key($attributes, $seriesAttributes));
                    $task->save();
                }
            } elseif ($isMaster && $scheduleKeys !== []) {
                $this->updateSeries($user, $task, $attributes);
            } else {
                $this->apply($user, $task, $attributes);
                $task->save();
            }

            $this->audit->record('task.updated', userId: $user->id, subject: $task, actor: $actor, changes: ['fields' => array_keys($attributes), 'scope' => $scope]);

            return $task->refresh();
        });
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function updateSeries(User $user, Task $master, array $attributes): void
    {
        $this->apply($user, $master, $attributes);
        $scheduleChanged = $master->isDirty(['recurrence_rule', 'scheduled_for']);
        $templateChanged = $master->isDirty([...self::TEMPLATE, 'due_at']);
        $master->save();

        $today = now($user->timezone)->toDateString();
        $future = Task::query()->where('recurrence_parent_id', $master->id)
            ->where('scheduled_for', '>=', $today)
            ->whereIn('status', ['pending', 'in_progress', 'cancelled']);

        if ($scheduleChanged) {
            $removed = $future->get();
            $removed->each->delete();
            $this->cancelReminders($removed->modelKeys());
            $this->materialize->forSeries($master);

            return;
        }

        if ($templateChanged) {
            foreach ($future->where('status', '<>', 'cancelled')->get() as $occurrence) {
                $occurrence->fill($master->only(self::TEMPLATE));
                if ($master->due_at !== null && $occurrence->scheduled_for !== null) {
                    $time = $master->due_at->copy()->setTimezone($user->timezone)->format('H:i:s');
                    $occurrence->due_at = Carbon::parse($occurrence->scheduled_for->toDateString().' '.$time, $user->timezone)->utc();
                } elseif ($master->due_at === null) {
                    $occurrence->due_at = null;
                }
                $occurrence->save();
            }
        }
    }

    /**
     * Validates domain rules and fills the model (does not save).
     *
     * @param  array<string, mixed>  $attributes
     */
    private function apply(User $user, Task $task, array $attributes): void
    {
        if (! empty($attributes['goal_id']) && ! Goal::query()->ownedBy($user)->whereKey($attributes['goal_id'])->exists()) {
            throw ValidationException::withMessages(['goal_id' => __('planner.goal_not_found')]);
        }

        if (array_key_exists('recurrence_rule', $attributes) && $attributes['recurrence_rule'] !== null) {
            try {
                $attributes['recurrence_rule'] = TaskRecurrence::parse((string) $attributes['recurrence_rule'])->toString();
            } catch (InvalidArgumentException) {
                throw ValidationException::withMessages(['recurrence_rule' => __('planner.invalid_rule')]);
            }
        }

        if (array_key_exists('due_at', $attributes) && $attributes['due_at'] !== null) {
            $attributes['due_at'] = Carbon::parse((string) $attributes['due_at'], $user->timezone)->utc();
        }

        $status = $attributes['status'] ?? null;
        unset($attributes['status']);
        $task->fill($attributes);

        if ($task->recurrence_rule !== null && $task->scheduled_for === null) {
            throw ValidationException::withMessages(['scheduled_for' => __('planner.rule_requires_date')]);
        }

        if ($status !== null && $status !== $task->status) {
            $task->status = $status;
            $task->completed_at = $status === 'completed' ? now() : null;

            if (in_array($status, ['completed', 'cancelled'], true) && $task->exists) {
                $this->cancelReminders([$task->id]);
            }
        }
    }

    /**
     * @param  list<string>  $taskIds
     */
    public function cancelReminders(array $taskIds): void
    {
        if ($taskIds === []) {
            return;
        }

        Reminder::query()
            ->where('remindable_type', 'task')
            ->whereIn('remindable_id', $taskIds)
            ->where('status', 'scheduled')
            ->update(['status' => 'cancelled', 'updated_at' => now()]);
    }
}
