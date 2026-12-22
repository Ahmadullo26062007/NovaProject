<?php

declare(strict_types=1);

use App\Modules\Sync\Http\Controllers\SyncController;
use Illuminate\Support\Facades\Route;

// No `idempotent` middleware: every mutation carries its own id (sync_mutations).
Route::middleware(['auth:sanctum', 'throttle:sync'])->prefix('sync')->name('sync.')->group(function () {
    Route::get('changes', [SyncController::class, 'changes'])->name('changes');
    Route::post('push', [SyncController::class, 'push'])->name('push');
});
