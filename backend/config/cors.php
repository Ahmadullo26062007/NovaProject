<?php

/*
 * CORS for browsers. The mobile apps do not use it; the web app is served from the API's own
 * domain in production (infra/deploy/nginx), so production allows no other origin unless
 * NOVA_CORS_ORIGINS lists it. Locally `flutter run -d chrome` picks a random port: any origin.
 *
 * Auth is a bearer token (no cookies), so credentials are never allowed.
 */
$origins = env('NOVA_CORS_ORIGINS', env('APP_ENV') === 'production' ? '' : '*');

return [

    'paths' => ['api/*'],

    'allowed_methods' => ['*'],

    'allowed_origins' => array_values(array_filter(array_map('trim', explode(',', (string) $origins)))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => ['X-Request-Id', 'Retry-After'],

    'max_age' => 3600,

    'supports_credentials' => false,

];
