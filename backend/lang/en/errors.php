<?php

return [
    'bad_request' => 'The request is malformed.',
    'unauthenticated' => 'Please sign in first.',
    'forbidden' => 'You are not allowed to perform this action.',
    'plan_limit_reached' => 'You have reached the limit of your plan.',
    'not_found' => 'The requested data was not found.',
    'method_not_allowed' => 'This request method is not supported for this endpoint.',
    'conflict' => 'The data was changed elsewhere. Refresh and try again.',
    'idempotency_key_reused' => 'This Idempotency-Key was already used for a different request.',
    'idempotency_key_in_progress' => 'A request with this key is still in progress. Try again shortly.',
    'invalid_idempotency_key' => 'Invalid Idempotency-Key format (8–100 chars: letters, digits, - _ : .).',
    'action_expired' => 'This action has expired.',
    'payload_too_large' => 'The request payload is too large.',
    'validation_failed' => 'The given data is invalid.',
    'upgrade_required' => 'Please update the app.',
    'too_many_requests' => 'Too many requests. Try again shortly.',
    'server_error' => 'An unexpected error occurred. We have been notified.',
    'not_implemented' => 'This feature is not available yet.',
    'service_unavailable' => 'The service is temporarily unavailable. Try again shortly.',
];
