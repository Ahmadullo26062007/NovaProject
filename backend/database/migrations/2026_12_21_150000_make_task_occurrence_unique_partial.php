<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Recurring task occurrences: one live occurrence per series and day. Soft-deleted occurrences
 * (removed when a series is edited) must not block regenerating that day.
 */
return new class extends Migration
{
    public function up(): void
    {
        DB::statement('ALTER TABLE tasks DROP CONSTRAINT IF EXISTS tasks_recurrence_parent_id_scheduled_for_unique');
        DB::statement('DROP INDEX IF EXISTS tasks_recurrence_parent_id_scheduled_for_unique');
        DB::statement('CREATE UNIQUE INDEX tasks_occurrence_unique ON tasks (recurrence_parent_id, scheduled_for) WHERE deleted_at IS NULL AND recurrence_parent_id IS NOT NULL');
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS tasks_occurrence_unique');
        DB::statement('ALTER TABLE tasks ADD CONSTRAINT tasks_recurrence_parent_id_scheduled_for_unique UNIQUE (recurrence_parent_id, scheduled_for)');
    }
};
