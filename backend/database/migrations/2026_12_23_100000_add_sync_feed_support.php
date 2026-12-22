<?php

declare(strict_types=1);

use App\Support\Database\Syncable;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Change feed (stage 17, ADR-004 "known limitation"):
 *  - every syncable row also records the id of the transaction that last wrote it
 *    (`revision_xid`); the feed only returns rows written by transactions older than the
 *    oldest one still running, so a slow transaction can never be skipped by the cursor;
 *  - `sync_mutations` stores the outcome of every pushed offline mutation (replays get it back).
 */
return new class extends Migration
{
    public function up(): void
    {
        foreach (Syncable::TABLES as $table) {
            // Tables created after Syncable::columns() learned about revision_xid already have it.
            if (! Schema::hasColumn($table, 'revision_xid')) {
                Schema::table($table, function (Blueprint $t) {
                    $t->bigInteger('revision_xid')->default(0);
                });
            }
            DB::statement("CREATE INDEX IF NOT EXISTS {$table}_user_feed_index ON {$table} (user_id, revision_xid, revision)");
        }

        DB::statement(sprintf(<<<'SQL'
            CREATE OR REPLACE FUNCTION %s() RETURNS trigger
            LANGUAGE plpgsql AS $$
            BEGIN
                NEW.revision := nextval('%s');
                NEW.revision_xid := pg_current_xact_id()::text::bigint;
                RETURN NEW;
            END;
            $$
            SQL, Syncable::FUNCTION, Syncable::SEQUENCE));

        Schema::create('sync_mutations', function (Blueprint $table) {
            $table->uuid('id');
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('entity', 40);
            $table->string('op', 10);
            $table->uuid('record_id');
            $table->string('status', 12);
            $table->jsonb('result');
            $table->timestampTz('created_at')->useCurrent();

            $table->primary(['user_id', 'id']);
            $table->index('created_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sync_mutations');

        DB::statement(sprintf(<<<'SQL'
            CREATE OR REPLACE FUNCTION %s() RETURNS trigger
            LANGUAGE plpgsql AS $$
            BEGIN
                NEW.revision := nextval('%s');
                RETURN NEW;
            END;
            $$
            SQL, Syncable::FUNCTION, Syncable::SEQUENCE));

        foreach (Syncable::TABLES as $table) {
            DB::statement("DROP INDEX IF EXISTS {$table}_user_feed_index");
            Schema::table($table, fn (Blueprint $t) => $t->dropColumn('revision_xid'));
        }
    }
};
