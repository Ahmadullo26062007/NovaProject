<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Links a debt to the wallet movement made when it was issued (money lent out / borrowed in),
 * so editing or deleting the debt keeps wallet balances correct.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('debts', function (Blueprint $table) {
            $table->foreignUuid('initial_transaction_id')->nullable()->unique()->after('wallet_id')
                ->constrained('transactions')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('debts', function (Blueprint $table) {
            $table->dropConstrainedForeignId('initial_transaction_id');
        });
    }
};
