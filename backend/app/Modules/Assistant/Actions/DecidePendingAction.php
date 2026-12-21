<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Actions;

use App\Modules\Assistant\Models\AiPendingAction;
use App\Modules\Assistant\Tools\ToolArguments;
use App\Modules\Assistant\Tools\ToolRegistry;
use App\Modules\Identity\Models\User;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * The user's decision on an AI proposal. Confirm re-validates the (optionally edited) payload against the current
 * data and runs the same Action as the REST API, inside one transaction with the row locked — a double tap or a
 * replay cannot execute it twice.
 */
final class DecidePendingAction
{
    public function __construct(
        private readonly ToolRegistry $tools,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * @param  array<string, mixed>  $overrides  user edits of payload fields (same allowlist as the tool arguments)
     */
    public function confirm(User $user, AiPendingAction $action, array $overrides = []): AiPendingAction
    {
        try {
            $outcome = DB::transaction(function () use ($user, $action, $overrides) {
                $locked = $this->lock($user, $action);
                if ($locked->isExpired()) {
                    $this->expire($locked);

                    return 'expired';
                }

                $tool = $this->tools->writeTool($locked->tool_name) ?? throw new ApiException(ErrorCode::Conflict);
                $prepared = $tool->prepare($user, ToolArguments::validate($tool, array_merge($locked->payload, $overrides)));
                $result = $tool->execute($user, $prepared->payload);

                $locked->forceFill([
                    'payload' => $prepared->payload,
                    'summary' => mb_substr($prepared->summary, 0, 500),
                    'status' => 'executed',
                    'result' => $result,
                    'decided_at' => now(),
                    'executed_at' => now(),
                ])->save();

                $this->audit->record('ai_action.confirmed', userId: $user->id, subject: $locked, changes: [
                    'tool' => $locked->tool_name,
                    'result' => $result,
                    'edited' => array_keys($overrides),
                ]);

                return $locked;
            });
        } catch (ValidationException|ApiException $e) {
            throw $e; // still pending: the user can fix the fields and confirm again
        } catch (Throwable $e) {
            $this->fail($action, $e);

            throw $e;
        }

        if ($outcome === 'expired') {
            throw new ApiException(ErrorCode::ActionExpired, __('assistant.action_expired'));
        }

        return $outcome;
    }

    public function reject(User $user, AiPendingAction $action): AiPendingAction
    {
        $outcome = DB::transaction(function () use ($user, $action) {
            $locked = $this->lock($user, $action);
            if ($locked->isExpired()) {
                $this->expire($locked);

                return 'expired';
            }

            $locked->forceFill(['status' => 'rejected', 'decided_at' => now()])->save();
            $this->audit->record('ai_action.rejected', userId: $user->id, subject: $locked, changes: ['tool' => $locked->tool_name]);

            return $locked;
        });

        if ($outcome === 'expired') {
            throw new ApiException(ErrorCode::ActionExpired, __('assistant.action_expired'));
        }

        return $outcome;
    }

    /**
     * Marks overdue pending actions of a user as expired (also run daily for everyone by the scheduler).
     */
    public static function expireOverdue(?User $user = null): int
    {
        return AiPendingAction::query()
            ->when($user !== null, fn ($q) => $q->ownedBy($user))
            ->where('status', 'pending')
            ->where('expires_at', '<', now())
            ->update(['status' => 'expired', 'updated_at' => now()]);
    }

    private function lock(User $user, AiPendingAction $action): AiPendingAction
    {
        $locked = AiPendingAction::query()->ownedBy($user)->whereKey($action->id)->lockForUpdate()->first()
            ?? throw new ApiException(ErrorCode::NotFound);

        if ($locked->status !== 'pending') {
            throw new ApiException(ErrorCode::Conflict, __('assistant.action_decided'), details: ['status' => $locked->status]);
        }

        return $locked;
    }

    private function expire(AiPendingAction $action): void
    {
        $action->forceFill(['status' => 'expired'])->save();
    }

    private function fail(AiPendingAction $action, Throwable $e): void
    {
        AiPendingAction::query()->whereKey($action->id)->where('status', 'pending')->update([
            'status' => 'failed',
            'error' => mb_substr(class_basename($e), 0, 500), // no messages: they may contain user data
            'decided_at' => now(),
            'updated_at' => now(),
        ]);
    }
}
