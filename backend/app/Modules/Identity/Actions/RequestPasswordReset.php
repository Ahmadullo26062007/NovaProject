<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\Identifier;
use App\Modules\Identity\Support\OtpService;
use App\Support\Exceptions\ApiException;

/**
 * Always behaves the same from the outside: account existence is never revealed.
 */
final class RequestPasswordReset
{
    public function __construct(private readonly OtpService $otp) {}

    public function __invoke(Identifier $identifier): void
    {
        /** @var User|null $user */
        $user = User::query()->where($identifier->type->value, $identifier->value)->first();

        if ($user === null || ! $user->isVerified()) {
            return;
        }

        try {
            $this->otp->issue($identifier, OtpPurpose::ResetPassword, $user->locale);
        } catch (ApiException) {
            // Cooldown/limit reached: stay silent to avoid an existence oracle.
        }
    }
}
