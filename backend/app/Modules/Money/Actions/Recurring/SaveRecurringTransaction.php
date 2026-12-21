<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Recurring;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Support\RecurrenceCalculator;
use App\Modules\Money\Support\TransactionData;
use App\Modules\Money\Support\TransactionRules;
use Illuminate\Support\Carbon;

final class SaveRecurringTransaction
{
    public function __construct(private readonly TransactionRules $rules) {}

    /**
     * @param  array<string, mixed>  $attributes  validated rule fields (amount already in amount_minor)
     */
    public function __invoke(User $user, array $attributes, ?RecurringTransaction $rule = null, ?string $id = null): RecurringTransaction
    {
        $rule ??= tap(new RecurringTransaction, function (RecurringTransaction $r) use ($user, $id) {
            $r->user_id = $user->id;
            if ($id !== null) {
                $r->id = $id;
            }
        });
        $rule->fill($attributes);

        $wallet = $this->rules->validate($user, new TransactionData(
            type: $rule->type,
            walletId: $rule->wallet_id,
            amountMinor: $rule->amount_minor,
            occurredAt: now(),
            categoryId: $rule->category_id,
        ));
        $rule->currency = $wallet->currency;

        $scheduleChanged = ! $rule->exists || $rule->isDirty(['frequency', 'interval', 'day_of_month', 'weekdays', 'starts_on']);
        if ($scheduleChanged) {
            $today = Carbon::parse(now($user->timezone)->toDateString());
            $first = RecurrenceCalculator::first($rule->frequency, $rule->starts_on, $rule->day_of_month, $rule->weekdays);

            // Editing never back-fills the past: the schedule restarts from today at the earliest.
            while ($rule->exists && $first->lt($today)) {
                $first = RecurrenceCalculator::next($rule->frequency, $rule->interval, $first, $rule->day_of_month, $rule->weekdays);
            }
            $rule->next_run_on = $first;
        }

        $rule->save();

        return $rule;
    }
}
