<?php

return [
    'otp' => [
        'sms' => 'Kunim: your verification code is :code. It is valid for :minutes minutes. Never share it.',
        'mail_subject' => 'Kunim verification code: :code',
        'mail_body' => 'Your verification code is :code. It is valid for :minutes minutes. If you did not request it, ignore this e-mail.',
        'expired' => 'The code has expired. Request a new one.',
        'too_many_attempts' => 'No attempts left. Request a new code.',
        'resend_wait' => 'You can request a new code in :seconds seconds.',
    ],
    'password' => [
        'changed' => 'Password changed. Other devices have been signed out.',
        'reset_requested' => 'If an account with these details exists, a verification code has been sent.',
        'reset_done' => 'Password updated. You have been signed out on all devices.',
    ],
    'identifier_taken' => 'An account with this :attribute already exists.',
    'invalid_identifier' => 'Invalid e-mail or phone number.',
    'login_locked' => 'Too many failed attempts. Try again in :minutes minutes.',
    'logged_out' => 'Signed out.',
];
