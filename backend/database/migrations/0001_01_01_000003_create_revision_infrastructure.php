<?php

declare(strict_types=1);

use App\Support\Database\Syncable;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Global revision sequence + trigger function used by every syncable table (ADR-004).
 * Each INSERT/UPDATE receives a new, strictly increasing revision, regardless of what
 * the application sends — bulk updates included.
 */
return new class extends Migration
{
    public function up(): void
    {
        DB::statement('CREATE SEQUENCE IF NOT EXISTS '.Syncable::SEQUENCE.' AS bigint START 1');

        DB::statement(sprintf(<<<'SQL'
            CREATE OR REPLACE FUNCTION %s() RETURNS trigger
            LANGUAGE plpgsql AS $$
            BEGIN
                NEW.revision := nextval('%s');
                RETURN NEW;
            END;
            $$
            SQL, Syncable::FUNCTION, Syncable::SEQUENCE));
    }

    public function down(): void
    {
        DB::statement('DROP FUNCTION IF EXISTS '.Syncable::FUNCTION.'() CASCADE');
        DB::statement('DROP SEQUENCE IF EXISTS '.Syncable::SEQUENCE);
    }
};
