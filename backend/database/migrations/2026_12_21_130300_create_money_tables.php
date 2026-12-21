<?php

declare(strict_types=1);

use App\Support\Database\Constraint;
use App\Support\Database\Syncable;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('recurring_transactions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('type', 10);
            $table->foreignUuid('wallet_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('category_id')->nullable()->constrained()->nullOnDelete();
            $table->bigInteger('amount_minor');
            $table->char('currency', 3);
            $table->string('note', 255)->nullable();
            $table->string('frequency', 10);
            $table->smallInteger('interval')->default(1);
            $table->smallInteger('day_of_month')->nullable();
            $table->jsonb('weekdays')->nullable();
            $table->date('starts_on');
            $table->date('ends_on')->nullable();
            $table->date('next_run_on');
            $table->date('last_run_on')->nullable();
            $table->boolean('auto_create')->default(true);
            $table->boolean('is_active')->default(true);
            Syncable::columns($table);

            $table->index(['is_active', 'next_run_on']);
        });
        Constraint::in('recurring_transactions', 'type', ['income', 'expense']);
        Constraint::in('recurring_transactions', 'frequency', ['daily', 'weekly', 'monthly', 'yearly']);
        Constraint::check('recurring_transactions', 'recurring_amount_check', 'amount_minor > 0');
        Constraint::check('recurring_transactions', 'recurring_interval_check', 'interval BETWEEN 1 AND 365');
        Constraint::check('recurring_transactions', 'recurring_day_check', 'day_of_month IS NULL OR day_of_month BETWEEN 1 AND 31');
        Syncable::attachRevisionTrigger('recurring_transactions');

        Schema::create('debts', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('direction', 10);
            $table->string('counterparty_name', 100);
            $table->text('counterparty_phone')->nullable(); // encrypted at rest
            $table->bigInteger('amount_minor');
            $table->bigInteger('paid_minor')->default(0);
            $table->char('currency', 3);
            $table->foreignUuid('wallet_id')->nullable()->constrained()->nullOnDelete();
            $table->date('issued_at');
            $table->date('due_date')->nullable();
            $table->string('status', 10)->default('open');
            $table->string('note', 500)->nullable();
            Syncable::columns($table);

            $table->index(['user_id', 'status', 'due_date']);
        });
        Constraint::in('debts', 'direction', ['lent', 'borrowed']);
        Constraint::in('debts', 'status', ['open', 'paid', 'cancelled']);
        Constraint::check('debts', 'debts_amounts_check', 'amount_minor > 0 AND paid_minor >= 0 AND paid_minor <= amount_minor');
        Syncable::attachRevisionTrigger('debts');

        Schema::create('transactions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('type', 10);
            $table->foreignUuid('wallet_id')->constrained()->restrictOnDelete();
            $table->foreignUuid('transfer_wallet_id')->nullable()->constrained('wallets')->restrictOnDelete();
            $table->foreignUuid('category_id')->nullable()->constrained()->nullOnDelete();
            $table->bigInteger('amount_minor');
            $table->char('currency', 3);
            $table->bigInteger('transfer_amount_minor')->nullable();
            $table->timestampTz('occurred_at');
            $table->string('note', 500)->nullable();
            $table->foreignUuid('goal_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignUuid('recurring_transaction_id')->nullable()->constrained()->nullOnDelete();
            $table->date('recurring_occurrence')->nullable();
            $table->string('source', 10)->default('manual');
            Syncable::columns($table);

            $table->index(['user_id', 'occurred_at', 'id']);
            $table->index(['user_id', 'wallet_id', 'occurred_at']);
            $table->index(['user_id', 'category_id', 'occurred_at']);
            $table->index(['user_id', 'goal_id']);
            // A recurring rule produces at most one transaction per occurrence date.
            $table->unique(['recurring_transaction_id', 'recurring_occurrence']);
        });
        Constraint::in('transactions', 'type', ['income', 'expense', 'transfer']);
        Constraint::in('transactions', 'source', ['manual', 'ai', 'recurring', 'debt', 'import']);
        Constraint::check('transactions', 'transactions_amount_check', 'amount_minor > 0 AND (transfer_amount_minor IS NULL OR transfer_amount_minor > 0)');
        Constraint::check('transactions', 'transactions_transfer_check', "(type = 'transfer') = (transfer_wallet_id IS NOT NULL) AND (transfer_wallet_id IS NULL OR transfer_wallet_id <> wallet_id)");
        Constraint::check('transactions', 'transactions_transfer_category_check', "type <> 'transfer' OR category_id IS NULL");
        Syncable::attachRevisionTrigger('transactions');

        Schema::create('debt_payments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('debt_id')->constrained()->cascadeOnDelete();
            $table->bigInteger('amount_minor');
            $table->timestampTz('paid_at');
            $table->foreignUuid('wallet_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignUuid('transaction_id')->nullable()->unique()->constrained()->nullOnDelete();
            $table->string('note', 255)->nullable();
            Syncable::columns($table);

            $table->index(['debt_id', 'paid_at']);
        });
        Constraint::check('debt_payments', 'debt_payments_amount_check', 'amount_minor > 0');
        Syncable::attachRevisionTrigger('debt_payments');

        Schema::create('budgets', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('category_id')->nullable()->constrained()->cascadeOnDelete();
            $table->string('period', 10)->default('monthly');
            $table->bigInteger('amount_minor');
            $table->char('currency', 3);
            $table->jsonb('alert_thresholds')->default('[80, 100]');
            $table->date('starts_on');
            $table->date('ends_on')->nullable();
            Syncable::columns($table);
        });
        Constraint::in('budgets', 'period', ['monthly']);
        Constraint::check('budgets', 'budgets_amount_check', 'amount_minor > 0');
        DB::statement('CREATE UNIQUE INDEX budgets_user_category_period_unique ON budgets (user_id, category_id, period) NULLS NOT DISTINCT WHERE deleted_at IS NULL');
        Syncable::attachRevisionTrigger('budgets');
    }

    public function down(): void
    {
        foreach (['budgets', 'debt_payments', 'transactions', 'debts', 'recurring_transactions'] as $table) {
            Schema::dropIfExists($table);
        }
    }
};
