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
    | Central AI assistant (docs/DEVELOPMENT.md §7, ADR-005).
    | Providers: "anthropic" (default), "fake" (tests / local demo without a key).
    */
    'ai' => [
        'provider' => env('NOVA_AI_PROVIDER', 'anthropic'),
        'max_input_chars' => 4000,
        'history_messages' => 200, // large and append-only: sliding the window would change the cached prefix
        'max_tool_rounds' => 6,
        'max_pending_per_turn' => 5,
        'pending_ttl_hours' => 24,
        'rate_per_minute' => (int) env('NOVA_AI_RATE_PER_MINUTE', 20),

        'anthropic' => [
            'api_key' => env('ANTHROPIC_API_KEY'),
            'model' => env('NOVA_AI_MODEL', 'claude-opus-5-5'),
            // Opus 5.5 defaults to "medium"; set explicitly so a model change does not shift it silently.
            'effort' => env('NOVA_AI_EFFORT', 'medium'),
            'max_tokens' => 16000,
            'timeout' => 120,
            'max_retries' => 2,
            // Server-side refusal fallback (beta server-side-fallback-2026-07-01).
            'fallbacks' => (bool) env('NOVA_AI_FALLBACKS', true),
        ],
    ],

    /*
    | Push notifications (stage 16). Driver: fcm | none. Without a readable service-account
    | file the app falls back to "none": notifications stay in the in-app history only.
    */
    'push' => [
        'driver' => env('NOVA_PUSH_DRIVER', 'none'),
        'fcm' => [
            'credentials' => env('FCM_CREDENTIALS'), // absolute path to the service-account JSON
            'timeout' => 10,
            'android_channel' => 'nova_default',
        ],
    ],

    /*
    | Memory (stage 19). Semantic search needs both pgvector in PostgreSQL (the notes.embedding
    | column exists) and an embeddings provider; otherwise keyword search is used.
    | Note text is sent to the provider only when it is configured (privacy: docs/DEVELOPMENT.md §7.4).
    */
    'memory' => [
        'embeddings' => [
            'driver' => env('NOVA_EMBEDDINGS_DRIVER', 'none'), // none | voyage
            'voyage' => [
                'api_key' => env('VOYAGE_API_KEY'),
                'model' => env('VOYAGE_MODEL', 'voyage-3.5'),
                'url' => 'https://api.voyageai.com/v1/embeddings',
                'timeout' => 10,
            ],
            'dimensions' => 1024,
        ],
        'min_similarity' => 0.35,
        'keyword_scan_limit' => 2000,
        'max_content' => 20000,
        // Voice and document notes: one private file per note, served only through short-lived signed URLs.
        'files' => [
            'disk' => env('NOVA_MEMORY_DISK', 'local'),
            'max_kb' => (int) env('NOVA_MEMORY_MAX_FILE_KB', 20480),
            'quota_mb' => (int) env('NOVA_MEMORY_QUOTA_MB', 1024), // per user, all files together
            'url_minutes' => 15,
            // Detected from the content, never from the client's name or header.
            'voice' => ['audio/mp4', 'audio/x-m4a', 'audio/m4a', 'audio/aac', 'audio/mpeg', 'audio/ogg', 'audio/opus', 'audio/wav', 'audio/x-wav', 'audio/webm', 'video/webm'],
            'document' => [
                'application/pdf', 'text/plain', 'text/csv', 'text/markdown',
                'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                'application/vnd.oasis.opendocument.text', 'application/vnd.oasis.opendocument.spreadsheet',
                'image/jpeg', 'image/png', 'image/webp', 'image/heic',
            ],
        ],
    ],

    'notifications' => [
        // A reminder found later than this (scheduler was down) goes to history without a push.
        'stale_after_minutes' => 360,
        // Local hour from which "due today / tomorrow" notices go out.
        'digest_hour' => 9,
    ],

    /*
    | Keys whose values are masked in logs and audit records.
    | Matching is case-insensitive and also applies to nested arrays.
    */
    'sensitive_keys' => [
        'password', 'password_confirmation', 'current_password', 'new_password',
        'token', 'access_token', 'refresh_token', 'api_key', 'secret',
        'authorization', 'cookie', 'code', 'otp', 'fcm_token', 'private_key', 'card_number', 'cvv',
    ],

];
