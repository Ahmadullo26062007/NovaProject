<?php

declare(strict_types=1);

return [

    /*
    | Public API version reported by /api/v1/health.
    */
    'version' => env('NOVA_VERSION', '0.1.0'),

    /*
    | Supported interface locales. The first one is the default.
    */
    'locales' => ['uz', 'ru', 'en'],

    'default_locale' => 'uz',

    'default_currency' => 'UZS',

    'default_timezone' => 'Asia/Tashkent',

    /*
    | Currencies a user may pick as base/wallet currency (UZS first). ISO 4217.
    */
    'currencies' => ['UZS', 'USD', 'EUR', 'RUB'],

    'account' => [
        'deletion_grace_days' => 30,
        'avatar_disk' => env('NOVA_AVATAR_DISK', 'public'),
        'export_disk' => env('NOVA_EXPORT_DISK', 'local'),
        'export_ttl_hours' => 24,
    ],

    /*
    | Idempotency-Key handling (see docs/API.md §1.1).
    */
    'idempotency' => [
        'ttl_hours' => 24,
        'lock_seconds' => 10,
        'max_key_length' => 100,
    ],

    /*
    | One-time codes (registration, password reset).
    */
    'otp' => [
        'length' => 6,
        'ttl_minutes' => 5,
        'max_attempts' => 5,
        'resend_seconds' => 60,
        'max_sends_per_window' => 5,
        'window_minutes' => 30,
    ],

    /*
    | Brute-force protection of password login, per identifier.
    */
    'login' => [
        'max_failures' => 10,
        'lockout_minutes' => 15,
    ],

    /*
    | SMS delivery. Drivers: "log" (development only). Real providers are added when credentials exist.
    */
    'sms' => [
        'driver' => env('NOVA_SMS_DRIVER', 'log'),
        'log_channel' => env('NOVA_SMS_LOG_CHANNEL', 'single'),
    ],

    /*
    | Rate limits (requests per minute).
    */
    'rate_limits' => [
        'api' => (int) env('NOVA_RATE_LIMIT_API', 120),
    ],

    /*
    | Keys whose values are masked in logs and audit records.
    | Matching is case-insensitive and also applies to nested arrays.
    */
    'sensitive_keys' => [
        'password', 'password_confirmation', 'current_password', 'new_password',
        'token', 'access_token', 'refresh_token', 'api_key', 'secret',
        'authorization', 'cookie', 'code', 'otp', 'fcm_token', 'card_number', 'cvv',
    ],

];
