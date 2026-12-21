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
        Schema::create('wallets', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('name', 60);
            $table->string('type', 20);
            $table->char('currency', 3);
            $table->bigInteger('initial_balance_minor')->default(0);
            $table->bigInteger('balance_minor')->default(0);
            $table->boolean('include_in_total')->default(true);
            $table->boolean('is_archived')->default(false);
            $table->string('color', 9)->nullable();
            $table->string('icon', 40)->nullable();
            $table->integer('sort_order')->default(0);
            Syncable::columns($table);

            $table->index(['user_id', 'is_archived']);
        });
        Constraint::in('wallets', 'type', ['cash', 'card', 'bank', 'savings', 'other']);
        DB::statement('CREATE UNIQUE INDEX wallets_user_name_unique ON wallets (user_id, lower(name)) WHERE deleted_at IS NULL');
        Syncable::attachRevisionTrigger('wallets');

        Schema::create('categories', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('parent_id')->nullable();
            $table->string('type', 10);
            $table->string('name', 60);
            $table->string('system_key', 40)->nullable();
            $table->string('icon', 40)->nullable();
            $table->string('color', 9)->nullable();
            $table->boolean('is_archived')->default(false);
            $table->integer('sort_order')->default(0);
            Syncable::columns($table);
        });
        // Self-reference is added after the primary key exists.
        Schema::table('categories', fn (Blueprint $table) => $table->foreign('parent_id')->references('id')->on('categories')->nullOnDelete());
        Constraint::in('categories', 'type', ['income', 'expense']);
        Constraint::check('categories', 'categories_not_own_parent_check', 'parent_id IS NULL OR parent_id <> id');
        DB::statement('CREATE UNIQUE INDEX categories_user_type_name_unique ON categories (user_id, type, lower(name)) WHERE deleted_at IS NULL');
        DB::statement('CREATE UNIQUE INDEX categories_user_system_key_unique ON categories (user_id, system_key) WHERE system_key IS NOT NULL');
        Syncable::attachRevisionTrigger('categories');
    }

    public function down(): void
    {
        Schema::dropIfExists('categories');
        Schema::dropIfExists('wallets');
    }
};
