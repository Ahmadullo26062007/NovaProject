<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Support;

use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Daily message quota per plan (plans.limits.ai_messages_per_day, null = unlimited), counted per user-local day.
 * reserve() is a single conditional UPDATE, so parallel requests cannot exceed the limit.
 */
final class AiUsage
{
    public const LIMIT_KEY = 'ai_messages_per_day';

    public function __construct(private readonly PlanResolver $plans) {}

    public function limit(User $user): ?int
    {
        return $this->plans->planFor($user)->limit(self::LIMIT_KEY);
    }

    /**
     * @return array{date: string, used: int, limit: int|null, input_tokens: int, output_tokens: int}
     */
    public function current(User $user): array
    {
        $row = DB::table('ai_usage_daily')->where('user_id', $user->id)->where('usage_date', $this->today($user))->first();

        return [
            'date' => $this->today($user),
            'used' => (int) ($row->messages ?? 0),
            'limit' => $this->limit($user),
            'input_tokens' => (int) ($row->input_tokens ?? 0),
            'output_tokens' => (int) ($row->output_tokens ?? 0),
        ];
    }

    /**
     * Counts one user message, or throws PLAN_LIMIT_REACHED.
     */
    public function reserve(User $user): void
    {
        $date = $this->today($user);
        $limit = $this->limit($user);

        DB::table('ai_usage_daily')->insertOrIgnore(['user_id' => $user->id, 'usage_date' => $date]);

        $updated = DB::table('ai_usage_daily')
            ->where('user_id', $user->id)->where('usage_date', $date)
            ->when($limit !== null, fn ($q) => $q->where('messages', '<', $limit))
            ->increment('messages');

        if ($updated === 0) {
            throw new ApiException(ErrorCode::PlanLimitReached, __('assistant.limit_reached'), details: [
                'limit' => self::LIMIT_KEY,
                'allowed' => $limit,
                'resets_at' => Carbon::now($user->timezone)->addDay()->startOfDay()->toIso8601String(),
            ]);
        }
    }

    /**
     * Gives the message back when the provider failed before answering.
     */
    public function release(User $user): void
    {
        DB::table('ai_usage_daily')
            ->where('user_id', $user->id)->where('usage_date', $this->today($user))->where('messages', '>', 0)
            ->decrement('messages');
    }

    public function addTokens(User $user, int $input, int $output): void
    {
        DB::table('ai_usage_daily')
            ->where('user_id', $user->id)->where('usage_date', $this->today($user))
            ->incrementEach(['input_tokens' => $input, 'output_tokens' => $output]);
    }

    private function today(User $user): string
    {
        return Carbon::now($user->timezone)->toDateString();
    }
}
