<?php

declare(strict_types=1);

namespace App\Modules\Habits\Actions;

use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Support\HabitAccess;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use App\Support\Models\ClientId;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class SaveHabit
{
    public const FIELDS = ['name', 'description', 'icon', 'color', 'frequency', 'weekdays', 'target_per_day', 'reminder_time', 'is_archived'];

    public function __construct(
        private readonly HabitAccess $access,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated
     * @return array{0: Habit, 1: bool} [habit, created]
     */
    public function create(User $user, array $attributes, ?string $id = null, string $actor = AuditLogger::ACTOR_USER): array
    {
        if (($existing = ClientId::existing(Habit::class, $user, $id)) !== null) {
            return [$existing, false];
        }
        $this->access->assertAllowed($user);

        $habit = DB::transaction(function () use ($user, $attributes, $id, $actor) {
            $habit = new Habit;
            if ($id !== null) {
                $habit->id = $id;
            }
            $habit->user_id = $user->id;
            $habit->frequency = 'daily';
            $habit->target_per_day = 1;
            $this->apply($habit, $attributes);
            $habit->save();
            $this->audit->record('habit.created', userId: $user->id, subject: $habit, actor: $actor);

            return $habit;
        });

        return [$habit, true];
    }

    /**
     * @param  array<string, mixed>  $attributes  validated
     */
    public function update(User $user, Habit $habit, array $attributes, string $actor = AuditLogger::ACTOR_USER): Habit
    {
        $this->access->assertAllowed($user);

        return DB::transaction(function () use ($user, $habit, $attributes, $actor) {
            $this->apply($habit, $attributes);
            $changes = $habit->getDirty();
            $habit->save();
            $this->audit->record('habit.updated', userId: $user->id, subject: $habit, changes: ['new' => $changes], actor: $actor);

            return $habit;
        });
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function apply(Habit $habit, array $attributes): void
    {
        $habit->fill(array_intersect_key($attributes, array_flip(self::FIELDS)));

        if ($habit->frequency === 'daily') {
            $habit->weekdays = null;
        } elseif ($habit->weekdays === null || $habit->weekdays === []) {
            throw ValidationException::withMessages(['weekdays' => __('validation.required', ['attribute' => 'weekdays'])]);
        } else {
            $days = array_values(array_unique($habit->weekdays));
            sort($days);
            $habit->weekdays = $days;
        }
    }
}
