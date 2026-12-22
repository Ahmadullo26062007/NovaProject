<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Memory search (stage 19).
 *  - content_hash: HMAC of the plaintext (never the text itself), so unchanged notes are not
 *    re-embedded; embedded_at: when the vector was made.
 *  - embedding vector(1024) + HNSW cosine index — only where pgvector is installed
 *    (docker image pgvector/pgvector:pg17). Without it the app falls back to keyword search.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('notes', function (Blueprint $table) {
            $table->char('content_hash', 64)->nullable();
            $table->timestampTz('embedded_at')->nullable();
        });

        if (self::vectorAvailable()) {
            DB::statement('CREATE EXTENSION IF NOT EXISTS vector');
            DB::statement('ALTER TABLE notes ADD COLUMN embedding vector(1024)');
            DB::statement('CREATE INDEX notes_embedding_hnsw ON notes USING hnsw (embedding vector_cosine_ops)');
        }
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS notes_embedding_hnsw');
        DB::statement('ALTER TABLE notes DROP COLUMN IF EXISTS embedding');
        Schema::table('notes', function (Blueprint $table) {
            $table->dropColumn(['content_hash', 'embedded_at']);
        });
    }

    private static function vectorAvailable(): bool
    {
        return DB::selectOne("SELECT count(*) AS n FROM pg_available_extensions WHERE name = 'vector'")->n > 0;
    }
};
