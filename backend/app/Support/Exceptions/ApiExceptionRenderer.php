<?php

declare(strict_types=1);

namespace App\Support\Exceptions;

use App\Support\Http\ApiResponse;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Database\RecordsNotFoundException;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\Exceptions\PostTooLargeException;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\BadRequestHttpException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\MethodNotAllowedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Throwable;

/**
 * Converts every exception into the unified error envelope (docs/API.md §1.2–1.3).
 * Internal details never reach the client in production; they stay in the logs.
 */
final class ApiExceptionRenderer
{
    /**
     * Returns null only for exceptions that already carry a ready-made response.
     */
    public function render(Throwable $e, Request $request): ?JsonResponse
    {
        if ($e instanceof HttpResponseException) {
            return null;
        }

        return match (true) {
            $e instanceof ApiException => ApiResponse::error(
                $e->errorCode, $e->getMessage(), details: $e->details, headers: $e->headers,
            ),

            $e instanceof ValidationException => ApiResponse::error(
                ErrorCode::ValidationFailed, fields: $e->errors(),
            ),

            $e instanceof AuthenticationException => ApiResponse::error(ErrorCode::Unauthenticated),

            $e instanceof AuthorizationException, $e instanceof AccessDeniedHttpException => ApiResponse::error(ErrorCode::Forbidden),

            // A foreign resource is reported exactly like a missing one: existence is never leaked.
            $e instanceof ModelNotFoundException,
            $e instanceof RecordsNotFoundException,
            $e instanceof NotFoundHttpException => ApiResponse::error(ErrorCode::NotFound),

            $e instanceof MethodNotAllowedHttpException => ApiResponse::error(
                ErrorCode::MethodNotAllowed, headers: $e->getHeaders(),
            ),

            $e instanceof ThrottleRequestsException => ApiResponse::error(
                ErrorCode::TooManyRequests,
                details: ['retry_after' => (int) ($e->getHeaders()['Retry-After'] ?? 60)],
                headers: $e->getHeaders(),
            ),

            $e instanceof PostTooLargeException => ApiResponse::error(ErrorCode::PayloadTooLarge),

            $e instanceof BadRequestHttpException => ApiResponse::error(ErrorCode::BadRequest),

            $e instanceof HttpExceptionInterface => $this->fromHttpStatus($e),

            default => $this->serverError($e),
        };
    }

    private function fromHttpStatus(HttpExceptionInterface $e): JsonResponse
    {
        $code = match ($e->getStatusCode()) {
            400 => ErrorCode::BadRequest,
            401 => ErrorCode::Unauthenticated,
            403 => ErrorCode::Forbidden,
            404 => ErrorCode::NotFound,
            409 => ErrorCode::Conflict,
            413 => ErrorCode::PayloadTooLarge,
            429 => ErrorCode::TooManyRequests,
            501 => ErrorCode::NotImplemented,
            503 => ErrorCode::ServiceUnavailable,
            default => $e->getStatusCode() >= 500 ? ErrorCode::ServerError : ErrorCode::BadRequest,
        };

        return ApiResponse::error($code, status: $e->getStatusCode(), headers: $e->getHeaders());
    }

    private function serverError(Throwable $e): JsonResponse
    {
        $details = config('app.debug')
            ? ['exception' => $e::class, 'debug_message' => $e->getMessage()]
            : [];

        return ApiResponse::error(ErrorCode::ServerError, details: $details);
    }
}
