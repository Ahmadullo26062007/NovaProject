<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Identity\Models\User;
use App\Modules\Planner\Models\Task;
use App\Modules\Planner\Support\PlannerViews;
use Illuminate\Support\Carbon;

final class ListTasks implements ReadTool
{
    public function __construct(private readonly PlannerViews $views) {}

    public function name(): string
    {
        return 'list_tasks';
    }

    public function description(): string
    {
        return "The user's tasks whose day is in [from, to] (default: today), plus unfinished overdue tasks when the range "
            .'includes today. Use the returned id for complete_task.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'from' => ToolFormat::string('From date YYYY-MM-DD. Default today.', 'date'),
            'to' => ToolFormat::string('To date YYYY-MM-DD, inclusive, at most 31 days after from. Default = from.', 'date'),
        ]);
    }

    public function rules(): array
    {
        return [
            'from' => ['sometimes', 'date_format:Y-m-d'],
            'to' => ['sometimes', 'date_format:Y-m-d', 'after_or_equal:from'],
        ];
    }

    public function run(User $user, array $args): array
    {
        $today = Carbon::now($user->timezone)->toDateString();
        $from = (string) ($args['from'] ?? $today);
        $to = (string) ($args['to'] ?? $from);
        if (Carbon::parse($from)->diffInDays(Carbon::parse($to)) > 31) {
            $to = Carbon::parse($from)->addDays(31)->toDateString();
        }

        $map = fn (Task $t) => [
            'id' => $t->id,
            'title' => $t->title,
            'status' => $t->status,
            'priority' => $t->priority,
            'day' => $this->views->dayOf($t, $user),
            'due_at' => $t->due_at === null ? null : ToolFormat::localDateTime($t->due_at, $user),
            'recurring' => $t->recurrence_rule !== null || $t->recurrence_parent_id !== null,
        ];

        $result = ['from' => $from, 'to' => $to, 'tasks' => $this->views->tasksBetween($user, $from, $to)->take(100)->map($map)->values()->all()];

        if ($from <= $today && $today <= $to) {
            $result['overdue'] = $this->views->overdue($user, $today)->map($map)->values()->all();
        }

        return $result;
    }
}
