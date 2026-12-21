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
        Schema::create('notes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('type', 10)->default('text');
            $table->string('title', 200)->nullable();
            $table->text('content')->nullable(); // encrypted at rest
            $table->string('url', 2048)->nullable();
            $table->string('file_path')->nullable();
            $table->string('mime_type', 100)->nullable();
            $table->bigInteger('size_bytes')->nullable();
            $table->jsonb('tags')->default('[]');
            $table->boolean('is_pinned')->default(false);
            Syncable::columns($table);
        });
        Constraint::in('notes', 'type', ['text', 'voice', 'document', 'link']);
        DB::statement('CREATE INDEX notes_tags_gin ON notes USING gin (tags)');
        Syncable::attachRevisionTrigger('notes');
    }

    public function down(): void
    {
        Schema::dropIfExists('notes');
    }
};
