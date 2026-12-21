<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * The provider's own content blocks of an assistant turn (e.g. Anthropic thinking + tool_use blocks).
 * They are replayed unchanged on the next request of the same provider, which keeps the
 * conversation prefix byte-identical (prompt cache) and preserves the model's reasoning.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('ai_messages', function (Blueprint $table) {
            $table->jsonb('provider_content')->nullable()->after('tool_calls');
        });
    }

    public function down(): void
    {
        Schema::table('ai_messages', function (Blueprint $table) {
            $table->dropColumn('provider_content');
        });
    }
};
