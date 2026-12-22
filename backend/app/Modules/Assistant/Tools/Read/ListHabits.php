<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Support\HabitAccess;
use App\Modules\Habits\Support\HabitStats;
use App\Modules\Identity\Models\User;

final class ListHabits implements ReadTool
{
    public function __construct(
        private readonly HabitStats $stats,
        private readonly HabitAccess $access,
    ) {}

    public function name(): string
    {
        return 'list_habits';
    }

    public function description(): string
    {
        return "The user's active habits with today's status, current/longest streak and 30-day completion rate. "
            .'Habits are a Plus/Pro feature: plan_allows=false means the user can only view old habits.';
    }

    public function schema(): array
    {
        return ToolFormat::object([]);
    }

    public function rules(): array
    {
        return [];
    }

    public function run(User $user, array $args): array
    {
        $habits = Habit::query()->ownedBy($user)->where('is_archived', false)->orderBy('created_at')->limit(50)->get();
        $stats = $this->stats->for($user, $habits);

        return [
            'plan_allows' => $this->access->allowed($user),
            'habits' => $habits->map(fn (Habit $h) => [
                'id' => $h->id,
                'name' => $h->name,
                'frequency' => $h->frequency,
                'weekdays' => $h->weekdays,
                'target_per_day' => $h->target_per_day,
                'today' => $stats[$h->id]['today'],
                'current_streak' => $stats[$h->id]['current_streak'],
                'longest_streak' => $stats[$h->id]['longest_streak'],
                'completion_rate_30d' => $stats[$h->id]['completion_rate_30d'],
            ])->values()->all(),
        ];
    }
}
