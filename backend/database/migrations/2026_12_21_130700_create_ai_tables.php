<?php

declare(strict_types=1);

use App\Support\Database\Constraint;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('ai_conversations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('title', 150)->nullable();
            $table->timestampTz('last_message_at')->nullable();
            $table->timestampsTz();
            $table->softDeletesTz();

            $table->index(['user_id', 'last_message_at']);
        });

        Schema::create('ai_messages', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('conversation_id')->constrained('ai_conversations')->cascadeOnDelete();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('role', 10);
            $table->text('content')->nullable();
            $table->jsonb('tool_calls')->nullable();
            $table->string('tool_call_id', 100)->nullable();
            $table->string('tool_name', 60)->nullable();
            $table->string('provider', 30)->nullable();
            $table->string('model', 60)->nullable();
            $table->integer('input_tokens')->nullable();
            $table->integer('output_tokens')->nullable();
            $table->timestampTz('created_at')->useCurrent();

            $table->index(['conversation_id', 'created_at']);
        });
        Constraint::in('ai_messages', 'role', ['user', 'assistant', 'tool']);

        Schema::create('ai_pending_actions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('conversation_id')->constrained('ai_conversations')->cascadeOnDelete();
            $table->foreignUuid('message_id')->nullable()->constrained('ai_messages')->nullOnDelete();
            $table->string('tool_name', 60);
            $table->jsonb('payload');
            $table->string('summary', 500);
            $table->string('status', 10)->default('pending');
            $table->jsonb('result')->nullable();
            $table->string('error', 500)->nullable();
            $table->timestampTz('expires_at');
            $table->timestampTz('decided_at')->nullable();
            $table->timestampTz('executed_at')->nullable();
            $table->timestampsTz();

            $table->index(['user_id', 'status', 'created_at']);
        });
        Constraint::in('ai_pending_actions', 'status', ['pending', 'confirmed', 'rejected', 'expired', 'executed', 'failed']);

        Schema::create('ai_usage_daily', function (Blueprint $table) {
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->date('usage_date');
            $table->integer('messages')->default(0);
            $table->bigInteger('input_tokens')->default(0);
            $table->bigInteger('output_tokens')->default(0);

            $table->primary(['user_id', 'usage_date']);
        });
    }

    public function down(): void
    {
        foreach (['ai_usage_daily', 'ai_pending_actions', 'ai_messages', 'ai_conversations'] as $table) {
            Schema::dropIfExists($table);
        }
    }
};
