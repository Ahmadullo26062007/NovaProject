<?php

declare(strict_types=1);

use App\Modules\Habits\Http\Controllers\HabitController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::apiResource('habits', HabitController::class);
    Route::get('habits/{habit}/logs', [HabitController::class, 'logs'])->name('habits.logs');
    Route::put('habits/{habit}/logs/{date}', [HabitController::class, 'log'])->name('habits.log');
});
