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
        Schema::create('user_settings', function (Blueprint $table) {
            $table->foreignUuid('user_id')->primary()->constrained()->cascadeOnDelete();
            $table->string('theme', 10)->default('system');
            $table->smallInteger('week_starts_on')->default(1);
            $table->boolean('notifications_enabled')->default(true);
            $table->time('quiet_hours_start')->nullable();
            $table->time('quiet_hours_end')->nullable();
            $table->jsonb('dashboard_widgets')->nullable();
            $table->jsonb('ai_preferences')->default('{}');
            $table->boolean('biometric_lock')->default(false);
            $table->timestampsTz();
        });

        Constraint::in('user_settings', 'theme', ['light', 'dark', 'system']);
        Constraint::check('user_settings', 'user_settings_week_starts_on_check', 'week_starts_on BETWEEN 1 AND 7');
    }

    public function down(): void
    {
        Schema::dropIfExists('user_settings');
    }
};
