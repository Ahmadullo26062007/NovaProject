<?php

declare(strict_types=1);

use App\Modules\Identity\Http\Controllers\AccountController;
use App\Modules\Identity\Http\Controllers\AuthController;
use App\Modules\Identity\Http\Controllers\ProfileController;
use App\Modules\Identity\Http\Controllers\SessionController;
use App\Modules\Identity\Http\Controllers\SettingsController;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->name('auth.')->group(function () {
    Route::middleware('throttle:auth')->group(function () {
        Route::post('register', [AuthController::class, 'register'])->name('register');
        Route::post('otp/verify', [AuthController::class, 'verifyOtp'])->name('otp.verify');
        Route::post('login', [AuthController::class, 'login'])->name('login');
        Route::post('password/forgot', [AuthController::class, 'forgotPassword'])->name('password.forgot');
        Route::post('password/reset', [AuthController::class, 'resetPassword'])->name('password.reset');
    });

    Route::post('otp/send', [AuthController::class, 'sendOtp'])->middleware('throttle:otp')->name('otp.send');

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me'])->name('me');
        Route::post('logout', [AuthController::class, 'logout'])->name('logout');
        Route::post('logout-all', [AuthController::class, 'logoutAll'])->name('logout-all');
    });
});

Route::middleware('auth:sanctum')->group(function () {
    Route::get('profile', [ProfileController::class, 'show'])->name('profile.show');
    Route::patch('profile', [ProfileController::class, 'update'])->name('profile.update');
    Route::post('profile/avatar', [ProfileController::class, 'updateAvatar'])->middleware('throttle:10,1')->name('profile.avatar.update');
    Route::delete('profile/avatar', [ProfileController::class, 'destroyAvatar'])->name('profile.avatar.destroy');
    Route::put('profile/password', [ProfileController::class, 'changePassword'])->middleware('throttle:auth')->name('profile.password');

    Route::get('settings', [SettingsController::class, 'show'])->name('settings.show');
    Route::patch('settings', [SettingsController::class, 'update'])->name('settings.update');

    Route::get('sessions', [SessionController::class, 'index'])->name('sessions.index');
    Route::delete('sessions/{device}', [SessionController::class, 'destroy'])->whereUuid('device')->name('sessions.destroy');

    Route::delete('account', [AccountController::class, 'destroy'])->middleware('throttle:auth')->name('account.destroy');
    Route::post('account/restore', [AccountController::class, 'restore'])->name('account.restore');
    Route::post('account/export', [AccountController::class, 'requestExport'])->middleware('throttle:export')->name('account.export');
    Route::get('account/exports/{export}', [AccountController::class, 'showExport'])->whereUuid('export')->name('account.exports.show');
});

Route::get('account/exports/{export}/download', [AccountController::class, 'download'])
    ->whereUuid('export')
    ->middleware(['signed', 'throttle:30,1'])
    ->name('account.exports.download');
