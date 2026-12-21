<?php

declare(strict_types=1);

use App\Modules\Goals\Http\Controllers\GoalController;
use App\Modules\Goals\Http\Controllers\MilestoneController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::apiResource('goals', GoalController::class);
    Route::get('goals/{goal}/progress', [GoalController::class, 'progress'])->name('goals.progress');
    Route::post('goals/{goal}/contribute', [GoalController::class, 'contribute'])->name('goals.contribute');

    Route::put('goals/{goal}/milestones/reorder', [MilestoneController::class, 'reorder'])->name('goals.milestones.reorder');
    Route::get('goals/{goal}/milestones', [MilestoneController::class, 'index'])->name('goals.milestones.index');
    Route::post('goals/{goal}/milestones', [MilestoneController::class, 'store'])->name('goals.milestones.store');
    Route::patch('goals/{goal}/milestones/{milestone}', [MilestoneController::class, 'update'])->name('goals.milestones.update');
    Route::delete('goals/{goal}/milestones/{milestone}', [MilestoneController::class, 'destroy'])->name('goals.milestones.destroy');
});
