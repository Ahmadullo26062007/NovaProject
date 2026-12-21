<?php

declare(strict_types=1);

namespace App\Modules\Goals\Actions;

use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Identity\Models\User;
use App\Support\Models\ClientId;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class ManageMilestones
{
    /**
     * @param  array<string, mixed>  $attributes  title, target_date, is_completed
     */
    public function create(User $user, Goal $goal, array $attributes, ?string $id = null): GoalMilestone
    {
        if (($existing = ClientId::existing(GoalMilestone::class, $user, $id)) !== null) {
            return $existing;
        }

        $milestone = new GoalMilestone;
        if ($id !== null) {
            $milestone->id = $id;
        }
        $milestone->user_id = $user->id;
        $milestone->goal_id = $goal->id;
        $milestone->sort_order = (int) GoalMilestone::query()->where('goal_id', $goal->id)->max('sort_order') + 1;
        $milestone->is_completed = false;

        return $this->update($milestone, $attributes);
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    public function update(GoalMilestone $milestone, array $attributes): GoalMilestone
    {
        $completed = $attributes['is_completed'] ?? null;
        unset($attributes['is_completed']);
        $milestone->fill($attributes);

        if ($completed !== null && (bool) $completed !== $milestone->is_completed) {
            $milestone->is_completed = (bool) $completed;
            $milestone->completed_at = $completed ? now() : null;
        }

        $milestone->save();

        return $milestone;
    }

    /**
     * @param  list<string>  $ids  every live milestone of the goal, in the new order
     */
    public function reorder(Goal $goal, array $ids): void
    {
        $current = GoalMilestone::query()->where('goal_id', $goal->id)->pluck('id')->all();

        if (count($ids) !== count(array_unique($ids)) || array_diff($current, $ids) !== [] || array_diff($ids, $current) !== []) {
            throw ValidationException::withMessages(['ids' => __('goals.reorder_mismatch')]);
        }

        DB::transaction(function () use ($ids) {
            foreach ($ids as $position => $id) {
                GoalMilestone::query()->whereKey($id)->where('sort_order', '<>', $position + 1)
                    ->update(['sort_order' => $position + 1, 'updated_at' => now()]);
            }
        });
    }
}
