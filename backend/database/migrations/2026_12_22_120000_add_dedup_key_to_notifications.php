<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Scheduler runs may overlap or repeat: a dedup key ("reminder:{id}:{at}", "budget:{id}:{month}:{pct}")
 * makes every system notification happen at most once per user.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('notifications', function (Blueprint $table) {
            $table->string('dedup_key', 150)->nullable()->after('channel');
        });
        DB::statement('CREATE UNIQUE INDEX notifications_user_dedup_unique ON notifications (user_id, dedup_key) WHERE dedup_key IS NOT NULL');
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS notifications_user_dedup_unique');
        Schema::table('notifications', function (Blueprint $table) {
            $table->dropColumn('dedup_key');
        });
    }
};
