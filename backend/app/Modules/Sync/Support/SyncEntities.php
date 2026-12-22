<?php

declare(strict_types=1);

namespace App\Modules\Sync\Support;

use App\Modules\Goals\Http\Resources\GoalResource;
use App\Modules\Goals\Http\Resources\MilestoneResource;
use App\Modules\Goals\Models\Goal;
use App\Modules\Goals\Models\GoalMilestone;
use App\Modules\Habits\Http\Resources\HabitLogResource;
use App\Modules\Habits\Http\Resources\HabitResource;
use App\Modules\Habits\Models\Habit;
use App\Modules\Habits\Models\HabitLog;
use App\Modules\Money\Http\Resources\BudgetResource;
use App\Modules\Money\Http\Resources\CategoryResource;
use App\Modules\Money\Http\Resources\DebtPaymentResource;
use App\Modules\Money\Http\Resources\DebtResource;
use App\Modules\Money\Http\Resources\RecurringTransactionResource;
use App\Modules\Money\Http\Resources\TransactionResource;
use App\Modules\Money\Http\Resources\WalletResource;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\DebtPayment;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Modules\Planner\Http\Resources\ReminderResource;
use App\Modules\Planner\Http\Resources\TaskResource;
use App\Modules\Planner\Models\Reminder;
use App\Modules\Planner\Models\Task;
use App\Support\Models\SyncableModel;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * What the offline client can read (change feed) and write (push). Records are serialised
 * with the same resources as the REST API, so the cache and the API never disagree on shape.
 */
final class SyncEntities
{
    /**
     * entity => [model, resource, eager relations]
     *
     * @var array<string, array{0: class-string<SyncableModel>, 1: class-string<JsonResource>, 2: list<string>}>
     */
    public const READABLE = [
        'wallets' => [Wallet::class, WalletResource::class, []],
        'categories' => [Category::class, CategoryResource::class, []],
        'transactions' => [Transaction::class, TransactionResource::class, ['transferWallet']],
        'budgets' => [Budget::class, BudgetResource::class, []],
        'debts' => [Debt::class, DebtResource::class, []],
        'debt_payments' => [DebtPayment::class, DebtPaymentResource::class, []],
        'recurring_transactions' => [RecurringTransaction::class, RecurringTransactionResource::class, []],
        'tasks' => [Task::class, TaskResource::class, []],
        'reminders' => [Reminder::class, ReminderResource::class, []],
        'goals' => [Goal::class, GoalResource::class, []],
        'goal_milestones' => [GoalMilestone::class, MilestoneResource::class, []],
        'habits' => [Habit::class, HabitResource::class, []],
        'habit_logs' => [HabitLog::class, HabitLogResource::class, []],
    ];

    /**
     * Entities editable offline: entity => [REST path, money entity?]. Money entities never
     * auto-merge a field both sides changed (server wins, the client gets a conflict);
     * planner/goals use last-write-wins on the client's edit time.
     *
     * @var array<string, array{0: string, 1: bool}>
     */
    public const WRITABLE = [
        'transactions' => ['transactions', true],
        'tasks' => ['tasks', false],
        'goals' => ['goals', false],
    ];

    /**
     * Day-keyed "set" entities. A mutation targets the parent (`record_id` = habit id) and a day
     * (`data.date`), and carries an absolute value, so replaying or reordering them is harmless:
     * the last one pushed wins. entity => [parent model, REST path with {id} and {date}].
     *
     * @var array<string, array{0: class-string<SyncableModel>, 1: string}>
     */
    public const DAY_VALUES = [
        'habit_logs' => [Habit::class, 'habits/{id}/logs/{date}'],
    ];

    /**
     * Fields the client may never send (server-owned).
     */
    public const SERVER_FIELDS = ['id', 'user_id', 'revision', 'revision_xid', 'created_at', 'updated_at', 'deleted_at', 'base_revision', 'scope'];
}
