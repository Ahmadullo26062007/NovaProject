<?php

declare(strict_types=1);

use App\Modules\Notifications\Http\Controllers\DeviceController;
use App\Modules\Notifications\Http\Controllers\NotificationController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'idempotent'])->group(function () {
    Route::post('devices', [DeviceController::class, 'store'])->name('devices.store');
    Route::delete('devices/{device}', [DeviceController::class, 'destroy'])->name('devices.destroy');

    Route::get('notifications', [NotificationController::class, 'index'])->name('notifications.index');
    // Declared before {notification} so "read-all" is not taken for an id.
    Route::post('notifications/read-all', [NotificationController::class, 'readAll'])->name('notifications.read-all');
    Route::post('notifications/{notification}/read', [NotificationController::class, 'read'])->name('notifications.read');
});
