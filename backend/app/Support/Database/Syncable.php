<?php

declare(strict_types=1);

namespace App\Support\Database;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;

/**
 * Schema helpers for tables that are synchronised to offline clients (docs/DATABASE.md §1.1, ADR-004).
 *
 *   Schema::create('wallets', function (Blueprint $t) { …; Syncable::columns($t); });
 *   Syncable::attachRevisionTrigger('wallets');
 */
final class Syncable
{
    public const SEQUENCE = 'nova_revision_seq';

    public const FUNCTION = 'nova_set_revision';

    /**
     * Adds revision, timestamps (timestamptz) and soft-delete columns plus the change-feed index.
     */
    public static function columns(Blueprint $table): void
    {
        $table->bigInteger('revision');
        $table->timestampsTz();
        $table->softDeletesTz();
        $table->index(['user_id', 'revision']);
    }

    public static function attachRevisionTrigger(string $table): void
    {
        $trigger = self::triggerName($table);

        DB::statement("DROP TRIGGER IF EXISTS {$trigger} ON {$table}");
        DB::statement(sprintf(
            'CREATE TRIGGER %s BEFORE INSERT OR UPDATE ON %s FOR EACH ROW EXECUTE FUNCTION %s()',
            $trigger, $table, self::FUNCTION,
        ));
    }

    public static function dropRevisionTrigger(string $table): void
    {
        DB::statement(sprintf('DROP TRIGGER IF EXISTS %s ON %s', self::triggerName($table), $table));
    }

    private static function triggerName(string $table): string
    {
        return "trg_{$table}_revision";
    }
}
