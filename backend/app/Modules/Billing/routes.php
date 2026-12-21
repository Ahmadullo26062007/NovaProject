<?php

declare(strict_types=1);

use App\Modules\Billing\Http\Controllers\BillingController;
use Illuminate\Support\Facades\Route;

Route::get('plans', [BillingController::class, 'plans'])->name('billing.plans');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('subscription', [BillingController::class, 'subscription'])->name('billing.subscription');
    Route::post('subscription/checkout', [BillingController::class, 'checkout'])->name('billing.checkout');
});
