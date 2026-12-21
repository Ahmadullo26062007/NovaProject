<?php

declare(strict_types=1);

namespace App\Support\Exceptions;

/**
 * Machine-readable error codes of the public API (docs/API.md §1.3).
 */
enum ErrorCode: string
{
    case BadRequest = 'BAD_REQUEST';
    case Unauthenticated = 'UNAUTHENTICATED';
    case InvalidCredentials = 'INVALID_CREDENTIALS';
    case AccountNotVerified = 'ACCOUNT_NOT_VERIFIED';
    case AccountSuspended = 'ACCOUNT_SUSPENDED';
    case InvalidOtp = 'INVALID_OTP';
    case Forbidden = 'FORBIDDEN';
    case PlanLimitReached = 'PLAN_LIMIT_REACHED';
    case NotFound = 'NOT_FOUND';
    case MethodNotAllowed = 'METHOD_NOT_ALLOWED';
    case Conflict = 'CONFLICT';
    case IdempotencyKeyReused = 'IDEMPOTENCY_KEY_REUSED';
    case IdempotencyKeyInProgress = 'IDEMPOTENCY_KEY_IN_PROGRESS';
    case ActionExpired = 'ACTION_EXPIRED';
    case PayloadTooLarge = 'PAYLOAD_TOO_LARGE';
    case ValidationFailed = 'VALIDATION_FAILED';
    case UpgradeRequired = 'UPGRADE_REQUIRED';
    case TooManyRequests = 'TOO_MANY_REQUESTS';
    case ServerError = 'SERVER_ERROR';
    case NotImplemented = 'NOT_IMPLEMENTED';
    case ServiceUnavailable = 'SERVICE_UNAVAILABLE';

    public function httpStatus(): int
    {
        return match ($this) {
            self::BadRequest => 400,
            self::Unauthenticated, self::InvalidCredentials => 401,
            self::Forbidden, self::PlanLimitReached, self::AccountNotVerified, self::AccountSuspended => 403,
            self::NotFound => 404,
            self::MethodNotAllowed => 405,
            self::Conflict, self::IdempotencyKeyReused, self::IdempotencyKeyInProgress => 409,
            self::ActionExpired => 410,
            self::PayloadTooLarge => 413,
            self::ValidationFailed, self::InvalidOtp => 422,
            self::UpgradeRequired => 426,
            self::TooManyRequests => 429,
            self::ServerError => 500,
            self::NotImplemented => 501,
            self::ServiceUnavailable => 503,
        };
    }

    /**
     * Translation key of the default human-readable message (lang/{locale}/errors.php).
     */
    public function messageKey(): string
    {
        return 'errors.'.strtolower($this->value);
    }
}
