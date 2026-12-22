<?php

declare(strict_types=1);

namespace App\Modules\Habits\Actions;

use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;

/**
 * Soft-deletes the habit and its logs (tombstones for offline clients).
 */
final class DeleteHabit
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function __invoke(User $user, Habit $habit, string $actor = AuditLogger::ACTOR_USER): void
    {
        DB::transaction(function () use ($user, $habit, $actor) {
            HabitLog::query()->where('habit_id', $habit->id)->get()->each->delete();
            $habit->delete();
            $this->audit->record('habit.deleted', userId: $user->id, subject: $habit, actor: $actor);
        });
    }
}
