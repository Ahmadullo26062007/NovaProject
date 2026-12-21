<?php

declare(strict_types=1);

use App\Support\Database\Constraint;
use App\Support\Database\Syncable;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('goals', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('title', 150);
            $table->text('description')->nullable();
            $table->string('type', 15)->default('general');
            $table->string('status', 15)->default('active');
            $table->string('progress_mode', 15)->default('manual');
            $table->bigInteger('target_amount_minor')->nullable();
            $table->bigInteger('current_amount_minor')->default(0);
            $table->char('currency', 3)->nullable();
            $table->foreignUuid('wallet_id')->nullable()->constrained('wallets')->nullOnDelete();
            $table->smallInteger('manual_progress')->default(0);
            $table->date('starts_on');
            $table->date('target_date')->nullable();
            $table->timestampTz('completed_at')->nullable();
            $table->string('icon', 40)->nullable();
            $table->string('color', 9)->nullable();
            Syncable::columns($table);

            $table->index(['user_id', 'status']);
        });
        Constraint::in('goals', 'type', ['financial', 'habit', 'learning', 'general']);
        Constraint::in('goals', 'status', ['active', 'completed', 'archived', 'cancelled']);
        Constraint::in('goals', 'progress_mode', ['amount', 'milestones', 'manual']);
        Constraint::check('goals', 'goals_amount_mode_check', "progress_mode <> 'amount' OR (target_amount_minor > 0 AND currency IS NOT NULL)");
        Constraint::check('goals', 'goals_manual_progress_check', 'manual_progress BETWEEN 0 AND 100');
        Constraint::check('goals', 'goals_dates_check', 'target_date IS NULL OR target_date >= starts_on');
        Syncable::attachRevisionTrigger('goals');

        Schema::create('goal_milestones', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('goal_id')->constrained()->cascadeOnDelete();
            $table->string('title', 150);
            $table->date('target_date')->nullable();
            $table->boolean('is_completed')->default(false);
            $table->timestampTz('completed_at')->nullable();
            $table->integer('sort_order')->default(0);
            Syncable::columns($table);

            $table->index(['goal_id', 'sort_order']);
        });
        Syncable::attachRevisionTrigger('goal_milestones');
    }

    public function down(): void
    {
        Schema::dropIfExists('goal_milestones');
        Schema::dropIfExists('goals');
    }
};
