<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools\Read;

use App\Modules\Assistant\Support\ToolFormat;
use App\Modules\Assistant\Tools\ReadTool;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Support\GoalProgress;
use App\Modules\Identity\Models\User;
use Illuminate\Validation\Rule;

final class ListGoals implements ReadTool
{
    private const STATUSES = ['active', 'completed', 'archived', 'cancelled'];

    public function __construct(private readonly GoalProgress $progress) {}

    public function name(): string
    {
        return 'list_goals';
    }

    public function description(): string
    {
        return "The user's goals with progress (percent, saved vs target amount, pace). Default: active goals. "
            .'Use the returned id for contribute_to_goal or create_task.goal_id.';
    }

    public function schema(): array
    {
        return ToolFormat::object([
            'status' => ToolFormat::enum(self::STATUSES, 'Default active.'),
        ]);
    }

    public function rules(): array
    {
        return ['status' => ['sometimes', Rule::in(self::STATUSES)]];
    }

    public function run(User $user, array $args): array
    {
        $goals = GoalProgress::withCounts(Goal::query()->ownedBy($user))
            ->where('status', $args['status'] ?? 'active')
            ->orderByRaw('target_date ASC NULLS LAST')->orderBy('id')
            ->limit(30)->get();

        return ['goals' => $goals->map(function (Goal $g) use ($user) {
            $p = $this->progress->of($g, $user);

            return [
                'id' => $g->id,
                'title' => $g->title,
                'type' => $g->type,
                'status' => $g->status,
                'percent' => $p['percent'],
                'saved' => $p['current'],
                'target' => $p['target'],
                'currency' => $p['currency'],
                'can_contribute' => $g->progress_mode === 'amount' && $g->wallet_id !== null && $g->status === 'active',
                'target_date' => $g->target_date?->toDateString(),
                'pace' => $p['pace'],
            ];
        })->values()->all()];
    }
}
