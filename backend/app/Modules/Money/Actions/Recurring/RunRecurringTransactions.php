<?php

declare(strict_types=1);

namespace App\Modules\Money\Actions\Recurring;

use App\Modules\Identity\Models\User;
use App\Modules\Money\Actions\Transactions\CreateTransaction;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Support\RecurrenceCalculator;
use App\Modules\Money\Support\TransactionData;
use App\Support\Audit\AuditLogger;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;

/**
 * Materialises due occurrences of auto-create rules (including days missed while the
 * scheduler was down). Each occurrence is idempotent thanks to the unique
 * (recurring_transaction_id, recurring_occurrence) index.
 */
final class RunRecurringTransactions
{
    private const MAX_CATCH_UP = 62;

    public function __construct(private readonly CreateTransaction $create) {}

    /**
     * @return int Number of transactions created.
     */
    public function __invoke(): int
    {
        $created = 0;
        // The furthest "today" on Earth (UTC+14): no rule can be due later than that.
        $horizon = now('Pacific/Kiritimati')->toDateString();

        RecurringTransaction::query()
            ->where('is_active', true)
            ->where('auto_create', true)
            ->where('next_run_on', '<=', $horizon)
            ->with('user')
            ->lazyById(200)
            ->each(function (RecurringTransaction $rule) use (&$created) {
                $created += $this->runRule($rule);
            });

        return $created;
    }

    public function runRule(RecurringTransaction $rule): int
    {
        /** @var User $user */
        $user = $rule->user;
        $today = Carbon::parse(now($user->timezone)->toDateString());
        $created = 0;

        for ($i = 0; $i < self::MAX_CATCH_UP && $rule->is_active && $rule->next_run_on->lte($today); $i++) {
            $occurrence = $rule->next_run_on->copy();

            if ($rule->ends_on !== null && $occurrence->gt($rule->ends_on)) {
                $rule->is_active = false;
                $rule->save();
                break;
            }

            try {
                DB::transaction(function () use ($rule, $user, $occurrence, &$created) {
                    [, $wasCreated] = ($this->create)($user, new TransactionData(
                        type: $rule->type,
                        walletId: $rule->wallet_id,
                        amountMinor: $rule->amount_minor,
                        occurredAt: Carbon::parse($occurrence->toDateString().' 09:00', $user->timezone)->utc(),
                        categoryId: $rule->category_id,
                        note: $rule->note,
                        source: 'recurring',
                        recurringTransactionId: $rule->id,
                        recurringOccurrence: $occurrence->toDateString(),
                    ), AuditLogger::ACTOR_SYSTEM);
                    $created += $wasCreated ? 1 : 0;

                    $rule->last_run_on = $occurrence;
                    $rule->next_run_on = RecurrenceCalculator::next($rule->frequency, $rule->interval, $occurrence, $rule->day_of_month, $rule->weekdays);
                    $rule->save();
                });
            } catch (UniqueConstraintViolationException) {
                // Already materialised by a previous (crashed) run: just move the schedule on.
                $rule->next_run_on = RecurrenceCalculator::next($rule->frequency, $rule->interval, $occurrence, $rule->day_of_month, $rule->weekdays);
                $rule->save();
            } catch (ValidationException $e) {
                // e.g. wallet archived/deleted: pause the rule instead of failing every night.
                Log::warning('Recurring rule paused', ['rule' => $rule->id, 'errors' => $e->errors()]);
                $rule->is_active = false;
                $rule->save();
            }
        }

        return $created;
    }
}
