<?php

declare(strict_types=1);

use App\Modules\Memory\Http\Controllers\NoteController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::get('notes/search', [NoteController::class, 'search'])->middleware('throttle:memory-search')->name('notes.search');
    Route::get('notes/tags', [NoteController::class, 'tags'])->name('notes.tags');
    Route::apiResource('notes', NoteController::class);
});
