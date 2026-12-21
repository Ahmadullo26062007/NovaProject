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
        Schema::create('habits', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('name', 100);
            $table->string('description', 500)->nullable();
            $table->string('icon', 40)->nullable();
            $table->string('color', 9)->nullable();
            $table->string('frequency', 10)->default('daily');
            $table->jsonb('weekdays')->nullable();
            $table->smallInteger('target_per_day')->default(1);
            $table->time('reminder_time')->nullable();
            $table->integer('current_streak')->default(0);
            $table->integer('longest_streak')->default(0);
            $table->boolean('is_archived')->default(false);
            Syncable::columns($table);
        });
        Constraint::in('habits', 'frequency', ['daily', 'weekly']);
        Constraint::check('habits', 'habits_target_check', 'target_per_day BETWEEN 1 AND 100');
        Syncable::attachRevisionTrigger('habits');

        Schema::create('habit_logs', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('habit_id')->constrained()->cascadeOnDelete();
            $table->date('logged_on');
            $table->smallInteger('count')->default(1);
            $table->string('note', 255)->nullable();
            Syncable::columns($table);

            $table->unique(['habit_id', 'logged_on']);
        });
        Constraint::check('habit_logs', 'habit_logs_count_check', 'count > 0');
        Syncable::attachRevisionTrigger('habit_logs');
    }

    public function down(): void
    {
        Schema::dropIfExists('habit_logs');
        Schema::dropIfExists('habits');
    }
};
