<?php

declare(strict_types=1);

use App\Modules\Memory\Http\Controllers\NoteController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::get('notes/search', [NoteController::class, 'search'])->middleware('throttle:memory-search')->name('notes.search');
    Route::get('notes/tags', [NoteController::class, 'tags'])->name('notes.tags');
    Route::post('notes/files', [NoteController::class, 'storeFile'])->middleware('throttle:memory-upload')->name('notes.files.store');
    Route::get('notes/{note}/file', [NoteController::class, 'file'])->name('notes.file');
    Route::apiResource('notes', NoteController::class);
});

// Reached only through the short-lived signed URL from GET /notes/{note}/file (players and
// viewers cannot send the bearer token).
// {noteId}, not {note}: the {note} binding is scoped to the signed-in user, and there is none here.
Route::get('notes/{noteId}/file/download', [NoteController::class, 'download'])
    ->whereUuid('noteId')
    ->middleware(['signed', 'throttle:60,1'])
    ->name('notes.file.download');
