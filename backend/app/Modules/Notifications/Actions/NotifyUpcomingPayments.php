<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\RecurringTransaction;
use App\Support\Money\Amount;
use Illuminate\Support\Carbon;

/**
 * Hourly: once the user's local clock passes the digest hour, tells them about debts due
 * today/tomorrow and recurring payments due tomorrow (manual ones also on the day).
 * Dedup keys make every hourly run after the first one a no-op.
 */
final class NotifyUpcomingPayments
{
    public function __construct(private readonly NotifyUser $notify) {}

    /**
     * @return int notifications created
     */
    public function __invoke(): int
    {
        // Every local "today" on Earth lies within UTC-1 … UTC+2 days.
        $from = now()->subDay()->toDateString();
        $to = now()->addDays(2)->toDateString();
        $created = 0;

        Debt::query()->where('status', 'open')->whereBetween('due_date', [$from, $to])
            ->with('user')->lazyById(200)
            ->each(function (Debt $debt) use (&$created) {
                $created += $this->debt($debt) ? 1 : 0;
            });

        RecurringTransaction::query()->where('is_active', true)->whereBetween('next_run_on', [$from, $to])
            ->with(['user', 'category'])->lazyById(200)
            ->each(function (RecurringTransaction $rule) use (&$created) {
                $created += $this->recurring($rule) ? 1 : 0;
            });

        return $created;
    }

    private function debt(Debt $debt): bool
    {
        $user = $debt->user;
        if (! $user instanceof User || $debt->due_date === null || ($today = $this->digestDay($user)) === null) {
            return false;
        }

        $when = match (true) {
            $debt->due_date->isSameDay($today) => 'today',
            $debt->due_date->isSameDay($today->copy()->addDay()) => 'tomorrow',
            default => null,
        };
        if ($when === null) {
            return false;
        }

        $amount = Amount::format($debt->amount_minor - $debt->paid_minor, $debt->currency);

        return ($this->notify)(
            $user,
            type: 'debt_due',
            title: __("notifications.debt_due_{$when}", [], $user->locale),
            body: __("notifications.debt_{$debt->direction}", ['name' => $debt->counterparty_name, 'amount' => $amount], $user->locale),
            data: ['debt_id' => $debt->id],
            dedupKey: "debt:{$debt->id}:{$debt->due_date->toDateString()}:{$when}",
        ) !== null;
    }

    private function recurring(RecurringTransaction $rule): bool
    {
        $user = $rule->user;
        if (! $user instanceof User || ($today = $this->digestDay($user)) === null) {
            return false;
        }

        $auto = (bool) $rule->getAttribute('auto_create');
        $when = match (true) {
            $rule->next_run_on->isSameDay($today->copy()->addDay()) => 'tomorrow',
            ! $auto && $rule->next_run_on->isSameDay($today) => 'today',
            default => null,
        };
        if ($when === null) {
            return false;
        }

        $name = $rule->getAttribute('note') ?: ($rule->category->name ?? __("notifications.recurring_{$rule->type}", [], $user->locale));

        return ($this->notify)(
            $user,
            type: 'recurring_due',
            title: __("notifications.recurring_{$when}", ['name' => $name], $user->locale),
            body: __($auto ? 'notifications.recurring_auto' : 'notifications.recurring_manual', [
                'amount' => Amount::format($rule->amount_minor, $rule->currency),
            ], $user->locale),
            data: ['recurring_id' => $rule->id],
            dedupKey: "recurring:{$rule->id}:{$rule->next_run_on->toDateString()}:{$when}",
        ) !== null;
    }

    /**
     * The user's local date once their clock has passed the digest hour; null before that.
     */
    private function digestDay(User $user): ?Carbon
    {
        $local = now($user->timezone);

        return $local->hour >= (int) config('nova.notifications.digest_hour', 9)
            ? Carbon::parse($local->toDateString())
            : null;
    }
}
