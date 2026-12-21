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
        Schema::create('notifications', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('type', 60);
            $table->string('title', 200);
            $table->string('body', 1000)->nullable();
            $table->jsonb('data')->nullable();
            $table->string('channel', 10)->default('push');
            $table->timestampTz('read_at')->nullable();
            $table->timestampTz('sent_at')->nullable();
            $table->timestampTz('created_at')->useCurrent();

            $table->index(['user_id', 'read_at', 'created_at']);
        });
        Constraint::in('notifications', 'channel', ['push', 'in_app']);
    }

    public function down(): void
    {
        Schema::dropIfExists('notifications');
    }
};
