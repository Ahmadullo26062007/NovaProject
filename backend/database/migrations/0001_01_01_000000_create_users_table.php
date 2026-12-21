<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('CREATE EXTENSION IF NOT EXISTS citext');

        Schema::create('users', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('name', 100);
            $table->string('email')->nullable()->unique();
            $table->string('phone', 20)->nullable()->unique();
            $table->timestampTz('email_verified_at')->nullable();
            $table->timestampTz('phone_verified_at')->nullable();
            $table->string('password');
            $table->string('avatar_path')->nullable();
            $table->string('locale', 5)->default('uz');
            $table->string('timezone', 64)->default('Asia/Tashkent');
            $table->char('base_currency', 3)->default('UZS');
            $table->string('status', 20)->default('active');
            $table->timestampTz('deletion_requested_at')->nullable();
            $table->timestampTz('last_login_at')->nullable();
            $table->timestampsTz();
        });

        // Case-insensitive email uniqueness (Ali@x.uz == ali@x.uz).
        DB::statement('ALTER TABLE users ALTER COLUMN email TYPE citext');
        DB::statement('ALTER TABLE users ADD CONSTRAINT users_contact_check CHECK (email IS NOT NULL OR phone IS NOT NULL)');
        DB::statement("ALTER TABLE users ADD CONSTRAINT users_locale_check CHECK (locale IN ('uz', 'ru', 'en'))");
        DB::statement("ALTER TABLE users ADD CONSTRAINT users_status_check CHECK (status IN ('active', 'pending_deletion', 'suspended'))");
        DB::statement("ALTER TABLE users ADD CONSTRAINT users_phone_format_check CHECK (phone IS NULL OR phone ~ '^\\+[1-9][0-9]{7,14}$')");
    }

    public function down(): void
    {
        Schema::dropIfExists('users');
    }
};
