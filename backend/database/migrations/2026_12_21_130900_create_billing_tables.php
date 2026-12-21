<?php

declare(strict_types=1);

use App\Support\Database\Constraint;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('plans', function (Blueprint $table) {
            $table->string('code', 20)->primary();
            $table->string('name', 50);
            $table->bigInteger('price_minor')->default(0);
            $table->char('currency', 3)->default('UZS');
            $table->string('interval', 10)->default('month');
            $table->jsonb('limits');
            $table->jsonb('features');
            $table->boolean('is_active')->default(true);
            $table->smallInteger('sort_order')->default(0);
            $table->timestampsTz();
        });
        Constraint::check('plans', 'plans_price_check', 'price_minor >= 0');

        // Reference data required in every environment (docs/PRD.md §3.11). null = unlimited.
        $now = now();
        DB::table('plans')->insert([
            [
                'code' => 'free', 'name' => 'Free', 'price_minor' => 0, 'sort_order' => 1,
                'limits' => json_encode(['ai_messages_per_day' => 5, 'active_goals' => 3, 'analytics_months' => 3]),
                'features' => json_encode(['money' => true, 'planner' => true, 'goals' => true, 'advanced_analytics' => false, 'habits' => false, 'memory' => false, 'voice' => false, 'export' => true]),
            ],
            [
                'code' => 'plus', 'name' => 'Plus', 'price_minor' => 4_900_000, 'sort_order' => 2,
                'limits' => json_encode(['ai_messages_per_day' => 100, 'active_goals' => null, 'analytics_months' => 24]),
                'features' => json_encode(['money' => true, 'planner' => true, 'goals' => true, 'advanced_analytics' => true, 'habits' => true, 'memory' => false, 'voice' => false, 'export' => true]),
            ],
            [
                'code' => 'pro', 'name' => 'Pro', 'price_minor' => 9_900_000, 'sort_order' => 3,
                'limits' => json_encode(['ai_messages_per_day' => 500, 'active_goals' => null, 'analytics_months' => 24]),
                'features' => json_encode(['money' => true, 'planner' => true, 'goals' => true, 'advanced_analytics' => true, 'habits' => true, 'memory' => true, 'voice' => true, 'export' => true]),
            ],
        ]);
        DB::table('plans')->update(['created_at' => $now, 'updated_at' => $now]);

        Schema::create('subscriptions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('plan_code', 20);
            $table->foreign('plan_code')->references('code')->on('plans')->restrictOnDelete();
            $table->string('status', 15)->default('active');
            $table->string('provider', 15)->default('system');
            $table->string('provider_reference')->nullable();
            $table->timestampTz('current_period_start')->nullable();
            $table->timestampTz('current_period_end')->nullable();
            $table->boolean('cancel_at_period_end')->default(false);
            $table->timestampTz('cancelled_at')->nullable();
            $table->timestampsTz();

            $table->index(['status', 'current_period_end']);
        });
        Constraint::in('subscriptions', 'status', ['active', 'trialing', 'past_due', 'cancelled', 'expired']);
        Constraint::in('subscriptions', 'provider', ['system', 'click', 'payme', 'manual']);
        DB::statement("CREATE UNIQUE INDEX subscriptions_one_live_per_user ON subscriptions (user_id) WHERE status IN ('active', 'trialing', 'past_due')");
    }

    public function down(): void
    {
        Schema::dropIfExists('subscriptions');
        Schema::dropIfExists('plans');
    }
};
