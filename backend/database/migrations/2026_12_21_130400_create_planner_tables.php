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
        Schema::create('tasks', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('goal_id')->nullable()->constrained()->nullOnDelete();
            $table->string('title', 200);
            $table->text('description')->nullable();
            $table->string('status', 15)->default('pending');
            $table->string('priority', 10)->default('medium');
            $table->date('scheduled_for')->nullable();
            $table->timestampTz('due_at')->nullable();
            $table->boolean('all_day')->default(true);
            $table->timestampTz('completed_at')->nullable();
            $table->string('recurrence_rule', 255)->nullable();
            $table->uuid('recurrence_parent_id')->nullable();
            $table->integer('sort_order')->default(0);
            $table->string('source', 10)->default('manual');
            Syncable::columns($table);

            $table->index(['user_id', 'scheduled_for']);
            $table->index(['user_id', 'status', 'due_at']);
            $table->index(['user_id', 'goal_id']);
            $table->unique(['recurrence_parent_id', 'scheduled_for']);
        });
        Schema::table('tasks', fn (Blueprint $table) => $table->foreign('recurrence_parent_id')->references('id')->on('tasks')->cascadeOnDelete());
        Constraint::in('tasks', 'status', ['pending', 'in_progress', 'completed', 'cancelled']);
        Constraint::in('tasks', 'priority', ['low', 'medium', 'high', 'urgent']);
        Constraint::in('tasks', 'source', ['manual', 'ai', 'recurring']);
        Constraint::check('tasks', 'tasks_completed_check', "(status = 'completed') = (completed_at IS NOT NULL)");
        Syncable::attachRevisionTrigger('tasks');

        Schema::create('reminders', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->nullableUuidMorphs('remindable');
            $table->string('title', 200);
            $table->string('body', 500)->nullable();
            $table->timestampTz('remind_at');
            $table->string('status', 10)->default('scheduled');
            $table->timestampTz('sent_at')->nullable();
            Syncable::columns($table);

            $table->index(['status', 'remind_at']);
        });
        Constraint::in('reminders', 'status', ['scheduled', 'sent', 'cancelled', 'failed']);
        Syncable::attachRevisionTrigger('reminders');
    }

    public function down(): void
    {
        Schema::dropIfExists('reminders');
        Schema::dropIfExists('tasks');
    }
};
