<?php

declare(strict_types=1);

namespace App\Modules\Planner\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Task;
use App\Support\Audit\AuditLogger;

/**
 * POST /tasks/{id}/complete and /reopen. Repeating the same call is harmless.
 */
final class ChangeTaskStatus
{
    public function __construct(private readonly SaveTask $save) {}

    public function complete(User $user, Task $task, string $actor = AuditLogger::ACTOR_USER): Task
    {
        return $task->status === 'completed' ? $task : $this->save->update($user, $task, ['status' => 'completed'], actor: $actor);
    }

    public function reopen(User $user, Task $task, string $actor = AuditLogger::ACTOR_USER): Task
    {
        return $task->status === 'pending' ? $task : $this->save->update($user, $task, ['status' => 'pending'], actor: $actor);
    }
}
