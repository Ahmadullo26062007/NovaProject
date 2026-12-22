<?php

declare(strict_types=1);

use App\Modules\Assistant\Http\Controllers\ConversationController;
use App\Modules\Assistant\Http\Controllers\PendingActionController;
use App\Modules\Assistant\Http\Controllers\UsageController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->prefix('ai')->name('ai.')->group(function () {
    Route::get('usage', UsageController::class)->name('usage');

    Route::apiResource('conversations', ConversationController::class);
    Route::get('conversations/{conversation}/messages', [ConversationController::class, 'messages'])->name('conversations.messages');
    Route::post('conversations/{conversation}/messages', [ConversationController::class, 'send'])
        ->middleware('throttle:ai')->name('conversations.send');
    // Not replayable by Idempotency-Key (only JSON answers are stored); the key still blocks a parallel duplicate.
    Route::post('conversations/{conversation}/messages/stream', [ConversationController::class, 'stream'])
        ->middleware('throttle:ai')->name('conversations.stream');

    Route::get('pending-actions', [PendingActionController::class, 'index'])->name('pending-actions.index');
    Route::get('pending-actions/{action}', [PendingActionController::class, 'show'])->name('pending-actions.show');
    Route::post('pending-actions/{action}/confirm', [PendingActionController::class, 'confirm'])->name('pending-actions.confirm');
    Route::post('pending-actions/{action}/reject', [PendingActionController::class, 'reject'])->name('pending-actions.reject');
});
