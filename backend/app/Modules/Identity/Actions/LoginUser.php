<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Enums\UserStatus;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\DeviceData;
use App\Modules\Identity\Support\Identifier;
use App\Modules\Identity\Support\IssuedToken;
use App\Modules\Identity\Support\OtpService;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Password login with per-identifier lockout. Unknown identifiers and wrong
 * passwords are indistinguishable (same error, same hashing work).
 */
final class LoginUser
{
    public function __construct(
        private readonly OtpService $otp,
        private readonly IssueDeviceToken $issueToken,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(Identifier $identifier, string $password, DeviceData $device): IssuedToken
    {
        $lockKey = 'login-failures:'.$identifier->hash();
        $maxFailures = (int) config('nova.login.max_failures');
        $lockoutSeconds = (int) config('nova.login.lockout_minutes') * 60;

        if (RateLimiter::tooManyAttempts($lockKey, $maxFailures)) {
            $retry = RateLimiter::availableIn($lockKey);

            throw new ApiException(
                ErrorCode::TooManyRequests,
                __('identity.login_locked', ['minutes' => (int) ceil($retry / 60)]),
                details: ['retry_after' => $retry],
                headers: ['Retry-After' => (string) $retry],
            );
        }

        /** @var User|null $user */
        $user = User::query()->where($identifier->type->value, $identifier->value)->first();

        // Hash a dummy value for unknown users so response time does not reveal existence.
        $hash = $user === null ? $this->dummyHash() : $user->password;
        $valid = Hash::check($password, $hash) && $user !== null;

        if (! $valid) {
            RateLimiter::hit($lockKey, $lockoutSeconds);
            $this->audit->record('auth.login_failed', userId: $user?->id, changes: ['identifier' => $identifier->masked()]);

            throw new ApiException(ErrorCode::InvalidCredentials);
        }

        RateLimiter::clear($lockKey);

        if ($user->status === UserStatus::Suspended) {
            throw new ApiException(ErrorCode::AccountSuspended);
        }

        if (! $user->isVerified()) {
            $details = [];

            try {
                $details['otp'] = $this->otp->issue($identifier, OtpPurpose::Register, $user->locale)->toArray();
            } catch (ApiException) {
                // A code was sent moments ago; the client can use it.
            }

            throw new ApiException(ErrorCode::AccountNotVerified, details: $details);
        }

        if (Hash::needsRehash($user->password)) {
            $user->password = $password;
        }

        $user->last_login_at = now();
        $user->save();

        $this->audit->record('auth.login', userId: $user->id, subject: $user, changes: ['device' => $device->platform->value]);

        return ($this->issueToken)($user, $device);
    }

    private function dummyHash(): string
    {
        static $hash = null;

        return $hash ??= Hash::make('nova-dummy-password');
    }
}
