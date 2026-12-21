<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Write;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\PreparedAction;
use App\Modules\Assistant\Tools\WriteTool;
use App\Modules\Goals\Models\Goal;
use App\Modules\Identity\Models\User;
use App\Modules\Planner\Actions\SaveReminder;
use App\Modules\Planner\Actions\SaveTask;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

final class CreateTask implements WriteTool
{
    private const PRIORITIES = ['low', 'medium', 'high', 'urgent'];

    public function __construct(
        private readonly SaveTask $save,
        private readonly SaveReminder $reminders,
    ) {}

    public function name(): string
    {
        return 'create_task';
    }

    public function description(): string
    {
        return 'Propose a planner task, optionally with a reminder. NOT saved until the user confirms. '
            .'Dates and times are local to the user ("YYYY-MM-DD", "YYYY-MM-DD HH:MM"). '
            .'Use scheduled_for for the day, due_at for a deadline time, remind_at for a push reminder.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'title' => ToolFormat::string('Short task title, max 200 chars.'),
            'description' => ToolFormat::string('Optional details, max 2000 chars.'),
            'scheduled_for' => ToolFormat::string('Day YYYY-MM-DD.', 'date'),
            'due_at' => ToolFormat::string('Deadline "YYYY-MM-DD HH:MM" (local).'),
            'priority' => ToolFormat::enum(self::PRIORITIES, 'Default medium.'),
            'goal_id' => ToolFormat::string('Link to a goal (id from list_goals).', 'uuid'),
            'remind_at' => ToolFormat::string('Reminder time "YYYY-MM-DD HH:MM" (local), in the future.'),
        ], ['title']);
    }

    public function rules(): array
    {
        return [
            'title' => ['required', 'string', 'max:200'],
            'description' => ['sometimes', 'string', 'max:2000'],
            'scheduled_for' => ['sometimes', 'date_format:Y-m-d'],
            'due_at' => ['sometimes', 'date'],
            'priority' => ['sometimes', Rule::in(self::PRIORITIES)],
            'goal_id' => ['sometimes', 'uuid'],
            'remind_at' => ['sometimes', 'date'],
        ];
    }

    public function prepare(User $user, array $args): PreparedAction
    {
        if (isset($args['goal_id']) && ! Goal::query()->ownedBy($user)->whereKey($args['goal_id'])->exists()) {
            throw ValidationException::withMessages(['goal_id' => __('planner.goal_not_found')]);
        }

        $dueAt = isset($args['due_at']) ? Carbon::parse((string) $args['due_at'], $user->timezone) : null;
        $remindAt = isset($args['remind_at']) ? Carbon::parse((string) $args['remind_at'], $user->timezone) : null;
        if ($remindAt !== null && $remindAt->lt(now()->subMinute())) {
            throw ValidationException::withMessages(['remind_at' => __('planner.remind_at_past')]);
        }

        $day = $args['scheduled_for'] ?? $dueAt?->toDateString();

        return new PreparedAction(
            payload: array_filter([
                'title' => trim((string) $args['title']),
                'description' => $args['description'] ?? null,
                'scheduled_for' => $args['scheduled_for'] ?? null,
                'due_at' => $dueAt?->toIso8601String(),
                'priority' => $args['priority'] ?? null,
                'goal_id' => $args['goal_id'] ?? null,
                'remind_at' => $remindAt?->toIso8601String(),
            ], fn ($v) => $v !== null),
            summary: implode(' · ', array_filter([
                __('assistant.summary.task').': '.trim((string) $args['title']),
                $dueAt !== null ? ToolFormat::displayDateTime($dueAt, $user) : ($day !== null ? ToolFormat::displayDate($day) : null),
                $remindAt !== null ? __('assistant.summary.reminder').' '.ToolFormat::displayDateTime($remindAt, $user) : null,
            ])),
        );
    }

    public function execute(User $user, array $payload): array
    {
        return DB::transaction(function () use ($user, $payload) {
            $attributes = array_intersect_key($payload, array_flip(['title', 'description', 'scheduled_for', 'due_at', 'priority', 'goal_id']));
            $attributes['all_day'] = ! isset($payload['due_at']);

            [$task] = $this->save->create($user, $attributes, source: 'ai', actor: AuditLogger::ACTOR_AI);

            if (isset($payload['remind_at'])) {
                ($this->reminders)($user, [
                    'title' => $task->title,
                    'remind_at' => $payload['remind_at'],
                    'remindable_type' => 'task',
                    'remindable_id' => $task->id,
                ]);
            }

            return ['type' => 'task', 'id' => $task->id];
        });
    }
}
