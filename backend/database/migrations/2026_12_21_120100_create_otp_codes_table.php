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
        Schema::create('otp_codes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            // HMAC of the normalized identifier: the e-mail/phone itself is not stored here.
            $table->char('identifier_hash', 64);
            $table->string('purpose', 20);
            $table->char('code_hash', 64);
            $table->smallInteger('attempts')->default(0);
            $table->timestampTz('expires_at');
            $table->timestampTz('consumed_at')->nullable();
            $table->timestampTz('created_at')->useCurrent();

            $table->index(['identifier_hash', 'purpose', 'created_at']);
            $table->index('expires_at');
        });

        DB::statement("ALTER TABLE otp_codes ADD CONSTRAINT otp_codes_purpose_check CHECK (purpose IN ('register', 'login', 'reset_password', 'change_contact'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('otp_codes');
    }
};
