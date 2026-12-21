<?php

declare(strict_types=1);

namespace App\Modules\Goals\Actions;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Planner\Models\Task;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;

/**
 * Deletes a goal and its milestones. Linked tasks and transactions stay, only unlinked
 * (money history and balances are never affected).
 */
final class DeleteGoal
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user, Goal $goal, string $actor = AuditLogger::ACTOR_USER): void
    {
        DB::transaction(function () use ($user, $goal, $actor) {
            Task::query()->where('goal_id', $goal->id)->update(['goal_id' => null, 'updated_at' => now()]);
            Transaction::query()->where('goal_id', $goal->id)->update(['goal_id' => null, 'updated_at' => now()]);
            GoalMilestone::query()->where('goal_id', $goal->id)->get()->each->delete();
            $goal->delete();

            $this->audit->record('goal.deleted', userId: $user->id, subject: $goal, actor: $actor);
        });
    }
}
