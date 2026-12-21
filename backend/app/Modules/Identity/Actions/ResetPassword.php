<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\Identifier;
use App\Modules\Identity\Support\OtpService;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Sets a new password after OTP verification and signs the user out everywhere.
 */
final class ResetPassword
{
    public function __construct(
        private readonly OtpService $otp,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(Identifier $identifier, string $code, string $password): void
    {
        $this->otp->verify($identifier, OtpPurpose::ResetPassword, $code);

        /** @var User $user */
        $user = User::query()->where($identifier->type->value, $identifier->value)->first()
            ?? throw new ApiException(ErrorCode::InvalidOtp);

        DB::transaction(function () use ($user, $password) {
            $user->password = $password;
            $user->save();
            $user->tokens()->delete();

            $this->audit->record('auth.password_reset', userId: $user->id, subject: $user);
        });

        RateLimiter::clear('login-failures:'.$identifier->hash());
    }
}
