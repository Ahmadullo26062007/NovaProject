<?php

declare(strict_types=1);

namespace App\Support\Database;

use Illuminate\Support\Facades\DB;

/**
 * CHECK constraints (enums are varchar + CHECK, see docs/DATABASE.md §1).
 */
final class Constraint
{
    /**
     * @param  list<string>  $values
     */
    public static function in(string $table, string $column, array $values): void
    {
        $list = implode(', ', array_map(static fn (string $v) => "'".str_replace("'", "''", $v)."'", $values));

        self::check($table, "{$table}_{$column}_check", "{$column} IN ({$list})");
    }

    public static function check(string $table, string $name, string $expression): void
    {
        DB::statement("ALTER TABLE {$table} ADD CONSTRAINT {$name} CHECK ({$expression})");
    }
}
