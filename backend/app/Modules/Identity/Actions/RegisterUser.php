<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\Identifier;
use App\Modules\Identity\Support\OtpService;
use App\Modules\Identity\Support\OtpTicket;
use App\Support\Audit\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Creates an unverified account and sends a verification code.
 * Registering again with an e-mail/phone that was never verified replaces the
 * pending registration (the owner still has to prove control via the code).
 */
final class RegisterUser
{
    public function __construct(
        private readonly OtpService $otp,
        private readonly AuditLogger $audit,
    ) {}

    public function __invoke(Identifier $identifier, string $name, string $password, string $locale): OtpTicket
    {
        $field = $identifier->type->value;

        $user = DB::transaction(function () use ($identifier, $field, $name, $password, $locale) {
            /** @var User|null $existing */
            $existing = User::query()->where($field, $identifier->value)->lockForUpdate()->first();

            if ($existing !== null && $existing->isVerified()) {
                throw ValidationException::withMessages([
                    $field => __('identity.identifier_taken', ['attribute' => __("validation.attributes.{$field}")]),
                ]);
            }

            $user = $existing ?? new User;
            $user->fill([
                'name' => $name,
                $field => $identifier->value,
                'password' => $password,
                'locale' => $locale,
            ])->save();

            if ($existing === null) {
                // Settings, default categories, free plan … (listeners in each module, same transaction).
                UserRegistered::dispatch($user);
            }

            $this->audit->record('auth.registered', userId: $user->id, subject: $user);

            return $user;
        });

        return $this->otp->issue($identifier, OtpPurpose::Register, $user->locale);
    }
}
