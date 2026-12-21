<?php

declare(strict_types=1);

namespace App\Modules\Goals\Actions;

use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Support\GoalAmounts;
use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Models\ClientId;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Creates and edits goals. Enforces the plan's active-goal limit (Free: 3) whenever a goal
 * becomes active — on create and on re-activation — under a per-user lock.
 */
final class SaveGoal
{
    public function __construct(
        private readonly PlanResolver $plans,
        private readonly GoalAmounts $amounts,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $attributes  validated fields (target_amount already as target_amount_minor)
     * @return array{0: Goal, 1: bool}
     */
    public function create(User $user, array $attributes, ?string $id = null, string $actor = AuditLogger::ACTOR_USER): array
    {
        if (($existing = ClientId::existing(Goal::class, $user, $id)) !== null) {
            return [$existing, false];
        }

        $goal = DB::transaction(function () use ($user, $attributes, $id, $actor) {
            $goal = new Goal;
            if ($id !== null) {
                $goal->id = $id;
            }
            $goal->user_id = $user->id;
            $goal->status = 'active';
            $goal->type = $attributes['type'] ?? 'general';
            $goal->progress_mode = $attributes['progress_mode'] ?? ($goal->type === 'financial' ? 'amount' : 'manual');
            $goal->manual_progress = 0;
            $goal->current_amount_minor = 0;
            $goal->starts_on = Carbon::parse(now($user->timezone)->toDateString());

            $this->apply($user, $goal, $attributes);
            $this->assertActiveLimit($user);
            $goal->save();

            $this->audit->record('goal.created', userId: $user->id, subject: $goal, actor: $actor);

            return $goal;
        });

        return [$goal, true];
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    public function update(User $user, Goal $goal, array $attributes, string $actor = AuditLogger::ACTOR_USER): Goal
    {
        return DB::transaction(function () use ($user, $goal, $attributes, $actor) {
            $wasActive = $goal->status === 'active';
            $this->apply($user, $goal, $attributes);

            if (! $wasActive && $goal->status === 'active') {
                $this->assertActiveLimit($user);
            }

            $recalculate = $goal->isDirty(['currency', 'progress_mode']);
            $changes = array_keys($goal->getDirty());
            $goal->save();

            if ($recalculate) {
                $this->amounts->recalculate([$goal->id]);
            }

            $this->audit->record('goal.updated', userId: $user->id, subject: $goal, actor: $actor, changes: ['fields' => $changes]);

            return $goal->refresh();
        });
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function apply(User $user, Goal $goal, array $attributes): void
    {
        $status = $attributes['status'] ?? null;
        unset($attributes['status']);

        if (isset($attributes['currency']) && $goal->exists && $attributes['currency'] !== $goal->currency
            && Transaction::query()->where('goal_id', $goal->id)->exists()) {
            throw ValidationException::withMessages(['currency' => __('goals.currency_locked')]);
        }

        $goal->fill($attributes);

        if ($goal->progress_mode === 'amount') {
            $goal->currency ??= $user->base_currency;
            if (($goal->target_amount_minor ?? 0) <= 0) {
                throw ValidationException::withMessages(['target_amount' => __('goals.target_required')]);
            }
        }

        if ($goal->wallet_id !== null && $goal->isDirty(['wallet_id', 'currency'])) {
            $wallet = Wallet::query()->ownedBy($user)->find($goal->wallet_id);
            if ($wallet === null || ($goal->currency !== null && $wallet->currency !== $goal->currency)) {
                throw ValidationException::withMessages(['wallet_id' => __('goals.wallet_invalid')]);
            }
        }

        if ($goal->target_date !== null && $goal->target_date->lt($goal->starts_on)) {
            throw ValidationException::withMessages(['target_date' => __('validation.after_or_equal', ['attribute' => 'target_date', 'date' => 'starts_on'])]);
        }

        if ($status !== null && $status !== $goal->status) {
            $goal->status = $status;
            $goal->completed_at = $status === 'completed' ? now() : null;
        }
    }

    private function assertActiveLimit(User $user): void
    {
        $allowed = $this->plans->planFor($user)->limit('active_goals');
        if ($allowed === null) {
            return;
        }

        // Serialise concurrent creations of the same user so the limit can't be raced.
        User::query()->whereKey($user->id)->lockForUpdate()->first();

        if (Goal::query()->ownedBy($user)->where('status', 'active')->count() >= $allowed) {
            throw new ApiException(ErrorCode::PlanLimitReached, details: ['limit' => 'active_goals', 'allowed' => $allowed]);
        }
    }
}
