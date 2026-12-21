<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\DeviceData;
use App\Modules\Identity\Support\Identifier;
use App\Modules\Identity\Support\IssuedToken;
use App\Modules\Identity\Support\OtpService;
use App\Support\Audit\AuditLogger;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;

final class VerifyRegistration
{
    public function __construct(
        private readonly OtpService $otp,
        private readonly IssueDeviceToken $issueToken,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(Identifier $identifier, string $code, DeviceData $device): IssuedToken
    {
        $this->otp->verify($identifier, OtpPurpose::Register, $code);

        $user = User::query()->where($identifier->type->value, $identifier->value)->first()
            ?? throw new ApiException(ErrorCode::InvalidOtp);

        $user->markIdentifierVerified($identifier);
        $user->last_login_at = now();
        $user->save();

        $this->audit->record('auth.verified', userId: $user->id, subject: $user, changes: ['channel' => $identifier->type->value]);

        return ($this->issueToken)($user, $device);
    }
}
