<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Write;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\PreparedAction;
use App\Modules\Assistant\Tools\WriteTool;
use App\Modules\Identity\Models\User;
use App\Modules\Planner\Actions\ChangeTaskStatus;
use App\Modules\Planner\Models\Task;
use App\Support\Audit\AuditLogger;
use Illuminate\Validation\ValidationException;

final class CompleteTask implements WriteTool
{
    public function __construct(private readonly ChangeTaskStatus $status) {}

    public function name(): string
    {
        return 'complete_task';
    }

    public function description(): string
    {
        return 'Propose marking a task as done (task id from list_tasks). NOT changed until the user confirms.';
    }

    public function schema(): array
    {
        return ToolFormat::object(['task_id' => ToolFormat::string('Task id from list_tasks.', 'uuid')], ['task_id']);
    }

    public function rules(): array
    {
        return ['task_id' => ['required', 'uuid']];
    }

    public function prepare(User $user, array $args): PreparedAction
    {
        $task = $this->task($user, (string) $args['task_id']);

        return new PreparedAction(['task_id' => $task->id], __('assistant.summary.complete_task').': '.$task->title);
    }

    public function execute(User $user, array $payload): array
    {
        $task = $this->status->complete($user, $this->task($user, (string) $payload['task_id']), AuditLogger::ACTOR_AI);

        return ['type' => 'task', 'id' => $task->id];
    }

    private function task(User $user, string $id): Task
    {
        $task = Task::query()->ownedBy($user)->find($id);

        if ($task === null) {
            throw ValidationException::withMessages(['task_id' => __('assistant.task_not_found')]);
        }
        if (in_array($task->status, ['completed', 'cancelled'], true)) {
            throw ValidationException::withMessages(['task_id' => __('assistant.task_not_open')]);
        }

        return $task;
    }
}
