<?php

declare(strict_types=1);

use App\Modules\Money\Http\Controllers\AnalyticsController;
use App\Modules\Money\Http\Controllers\BudgetController;
use App\Modules\Money\Http\Controllers\CategoryController;
use App\Modules\Money\Http\Controllers\DebtController;
use App\Modules\Money\Http\Controllers\RecurringTransactionController;
use App\Modules\Money\Http\Controllers\TransactionController;
use App\Modules\Money\Http\Controllers\WalletController;
use Illuminate\Support\Facades\Route;

// {wallet}, {category}, … are resolved only inside the caller's own data (OwnedBinding) → foreign id = 404.
Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::apiResource('wallets', WalletController::class);
    Route::apiResource('categories', CategoryController::class)->except('show');
    Route::apiResource('transactions', TransactionController::class);
    Route::apiResource('budgets', BudgetController::class)->except('show');
    Route::apiResource('debts', DebtController::class);
    Route::get('debts/{debt}/payments', [DebtController::class, 'payments'])->name('debts.payments.index');
    Route::post('debts/{debt}/payments', [DebtController::class, 'addPayment'])->name('debts.payments.store');
    Route::delete('debts/{debt}/payments/{payment}', [DebtController::class, 'deletePayment'])->name('debts.payments.destroy');
    Route::apiResource('recurring-transactions', RecurringTransactionController::class)
        ->parameters(['recurring-transactions' => 'recurringTransaction'])
        ->except('show');

    Route::prefix('analytics')->name('analytics.')->controller(AnalyticsController::class)->group(function () {
        Route::get('summary', 'summary')->name('summary');
        Route::get('by-category', 'byCategory')->name('by-category');
        Route::get('trend', 'trend')->name('trend');
    });
});
