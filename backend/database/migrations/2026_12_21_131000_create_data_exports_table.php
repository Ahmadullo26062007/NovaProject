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
        Schema::create('data_exports', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('status', 12)->default('queued');
            $table->string('file_path')->nullable();
            $table->bigInteger('size_bytes')->nullable();
            $table->timestampTz('expires_at')->nullable();
            $table->timestampsTz();

            $table->index(['user_id', 'created_at']);
        });
        Constraint::in('data_exports', 'status', ['queued', 'processing', 'ready', 'failed', 'expired']);
    }

    public function down(): void
    {
        Schema::dropIfExists('data_exports');
    }
};
