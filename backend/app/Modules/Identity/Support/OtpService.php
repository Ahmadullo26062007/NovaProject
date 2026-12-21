<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Enums\OtpPurpose;
use App\Modules\Identity\Jobs\DeliverOtp;
use App\Modules\Identity\Models\OtpCode;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Support\Facades\DB;

/**
 * Issues and verifies one-time codes.
 *
 * - The code is stored only as an HMAC; the identifier only as an HMAC.
 * - One active code per identifier + purpose; issuing a new one invalidates the previous.
 * - Resend cooldown and a sliding window limit per identifier.
 * - Limited attempts per code; failed attempts are persisted even though verification throws.
 */
final class OtpService
{
    public function issue(Identifier $identifier, OtpPurpose $purpose, string $locale): OtpTicket
    {
        $config = config('nova.otp');
        $hash = $identifier->hash();

        $latest = OtpCode::query()
            ->where('identifier_hash', $hash)
            ->where('purpose', $purpose)
            ->latest('created_at')
            ->first();

        if ($latest !== null) {
            $wait = (int) $config['resend_seconds'] - (int) $latest->created_at->diffInSeconds(now());

            if ($wait > 0) {
                throw new ApiException(
                    ErrorCode::TooManyRequests,
                    __('identity.otp.resend_wait', ['seconds' => $wait]),
                    details: ['retry_after' => $wait],
                    headers: ['Retry-After' => (string) $wait],
                );
            }
        }

        $sentInWindow = OtpCode::query()
            ->where('identifier_hash', $hash)
            ->where('created_at', '>', now()->subMinutes((int) $config['window_minutes']))
            ->count();

        if ($sentInWindow >= (int) $config['max_sends_per_window']) {
            $retry = (int) $config['window_minutes'] * 60;

            throw new ApiException(ErrorCode::TooManyRequests, details: ['retry_after' => $retry], headers: ['Retry-After' => (string) $retry]);
        }

        $code = str_pad((string) random_int(0, 10 ** $config['length'] - 1), (int) $config['length'], '0', STR_PAD_LEFT);
        $minutes = (int) $config['ttl_minutes'];

        DB::transaction(function () use ($hash, $purpose, $code, $minutes, $identifier, $locale) {
            OtpCode::query()
                ->where('identifier_hash', $hash)
                ->where('purpose', $purpose)
                ->whereNull('consumed_at')
                ->update(['consumed_at' => now()]);

            OtpCode::query()->create([
                'identifier_hash' => $hash,
                'purpose' => $purpose,
                'code_hash' => $this->hashCode($hash, $code),
                'expires_at' => now()->addMinutes($minutes),
            ]);

            DeliverOtp::dispatch($identifier->type, $identifier->value, $code, $minutes, $locale);
        });

        return new OtpTicket($identifier, $minutes * 60, (int) $config['resend_seconds']);
    }

    /**
     * Consumes the code or throws INVALID_OTP (with details.reason: invalid | expired | too_many_attempts).
     */
    public function verify(Identifier $identifier, OtpPurpose $purpose, string $code): void
    {
        $hash = $identifier->hash();
        $maxAttempts = (int) config('nova.otp.max_attempts');

        // The transaction commits attempt counters before we throw.
        $reason = DB::transaction(function () use ($hash, $purpose, $code, $maxAttempts): ?string {
            $otp = OtpCode::query()
                ->where('identifier_hash', $hash)
                ->where('purpose', $purpose)
                ->whereNull('consumed_at')
                ->latest('created_at')
                ->lockForUpdate()
                ->first();

            if ($otp === null) {
                return 'invalid';
            }

            if ($otp->expires_at->isPast()) {
                return 'expired';
            }

            if ($otp->attempts >= $maxAttempts) {
                return 'too_many_attempts';
            }

            if (! hash_equals($otp->code_hash, $this->hashCode($hash, $code))) {
                $otp->increment('attempts');

                return $otp->attempts >= $maxAttempts ? 'too_many_attempts' : 'invalid';
            }

            $otp->forceFill(['consumed_at' => now()])->save();

            return null;
        });

        if ($reason !== null) {
            $message = match ($reason) {
                'expired' => __('identity.otp.expired'),
                'too_many_attempts' => __('identity.otp.too_many_attempts'),
                default => null,
            };

            throw new ApiException(ErrorCode::InvalidOtp, $message, details: ['reason' => $reason]);
        }
    }

    private function hashCode(string $identifierHash, string $code): string
    {
        return hash_hmac('sha256', $identifierHash.':'.$code, (string) config('app.key'));
    }
}
