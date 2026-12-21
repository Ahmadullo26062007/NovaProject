<?php

declare(strict_types=1);

namespace App\Support\Http\Middleware;

use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use App\Support\Idempotency\IdempotencyKey;
use Closure;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Symfony\Component\HttpFoundation\Response;

/**
 * Makes unsafe requests safe to retry (offline sync, flaky mobile networks).
 *
 * Same user + same key + same request → the stored response is replayed and the
 * action is NOT executed again. Same key with a different request → 409.
 * Only successful (2xx) responses are stored, so a request that failed validation
 * can be corrected and retried with the same key.
 *
 * Must run after authentication: keys are scoped per user.
 */
final class EnsureIdempotency
{
    public const HEADER = 'Idempotency-Key';

    public const REPLAY_HEADER = 'Idempotent-Replayed';

    public function handle(Request $request, Closure $next): Response
    {
        $key = $request->headers->get(self::HEADER);
        $user = $request->user();

        if ($key === null || $user === null || $request->isMethodSafe()) {
            return $next($request);
        }

        $this->assertValidKey($key);

        $userId = (string) $user->getAuthIdentifier();
        $hash = $this->fingerprint($request);

        if ($stored = $this->find($userId, $key)) {
            return $this->replay($stored, $hash);
        }

        $lock = Cache::lock("idempotency:{$userId}:{$key}", (int) config('nova.idempotency.lock_seconds'));

        if (! $lock->get()) {
            throw new ApiException(ErrorCode::IdempotencyKeyInProgress);
        }

        try {
            // Another request with this key may have finished while we waited for the lock.
            if ($stored = $this->find($userId, $key)) {
                return $this->replay($stored, $hash);
            }

            $response = $next($request);

            if ($response instanceof JsonResponse && $response->isSuccessful()) {
                $this->store($userId, $key, $hash, $response);
            }

            return $response;
        } finally {
            $lock->release();
        }
    }

    private function assertValidKey(string $key): void
    {
        $max = (int) config('nova.idempotency.max_key_length');

        if (preg_match('/^[A-Za-z0-9_\-:.]{8,'.$max.'}$/', $key) !== 1) {
            throw new ApiException(ErrorCode::BadRequest, __('errors.invalid_idempotency_key'));
        }
    }

    private function fingerprint(Request $request): string
    {
        return hash('sha256', implode('|', [
            $request->method(),
            $request->path(),
            $request->getContent(),
        ]));
    }

    private function find(string $userId, string $key): ?IdempotencyKey
    {
        return IdempotencyKey::query()
            ->where('user_id', $userId)
            ->where('key', $key)
            ->where('expires_at', '>', now())
            ->first();
    }

    private function replay(IdempotencyKey $stored, string $hash): JsonResponse
    {
        if (! hash_equals($stored->request_hash, $hash)) {
            throw new ApiException(ErrorCode::IdempotencyKeyReused);
        }

        return new JsonResponse($stored->response, $stored->status_code, [self::REPLAY_HEADER => 'true'], json: true);
    }

    private function store(string $userId, string $key, string $hash, JsonResponse $response): void
    {
        // Expired leftovers would block the insert; they carry no value anymore.
        IdempotencyKey::query()->where('user_id', $userId)->where('key', $key)->delete();

        try {
            IdempotencyKey::query()->insert([
                'user_id' => $userId,
                'key' => $key,
                'request_hash' => $hash,
                'status_code' => $response->getStatusCode(),
                'response' => $response->getContent(),
                'created_at' => now(),
                'expires_at' => now()->addHours((int) config('nova.idempotency.ttl_hours')),
            ]);
        } catch (UniqueConstraintViolationException) {
            // Lost a race after lock expiry: the first stored result stays authoritative.
        }
    }
}
