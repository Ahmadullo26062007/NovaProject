<?php

declare(strict_types=1);

use App\Modules\Planner\Http\Controllers\PlannerController;
use App\Modules\Planner\Http\Controllers\ReminderController;
use App\Modules\Planner\Http\Controllers\TaskController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::apiResource('tasks', TaskController::class);
    Route::post('tasks/{task}/complete', [TaskController::class, 'complete'])->name('tasks.complete');
    Route::post('tasks/{task}/reopen', [TaskController::class, 'reopen'])->name('tasks.reopen');

    Route::get('planner/day', [PlannerController::class, 'day'])->name('planner.day');
    Route::get('planner/week', [PlannerController::class, 'week'])->name('planner.week');
    Route::get('calendar', [PlannerController::class, 'calendar'])->name('planner.calendar');

    Route::apiResource('reminders', ReminderController::class)->except('show');
});
