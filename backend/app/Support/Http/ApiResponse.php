<?php

declare(strict_types=1);

namespace App\Support\Http;

use App\Support\Exceptions\ErrorCode;
use Illuminate\Contracts\Pagination\CursorPaginator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Http\Resources\Json\ResourceCollection;

/**
 * Builds every JSON body of the API in the single envelope described in docs/API.md §1.2.
 */
final class ApiResponse
{
    /**
     * @param  array<string, mixed>  $meta
     * @param  array<string, string>  $headers
     */
    public static function success(mixed $data = null, int $status = 200, array $meta = [], array $headers = []): JsonResponse
    {
        if ($data instanceof ResourceCollection && $data->resource instanceof CursorPaginator) {
            return self::paginated($data, $data->resource, $meta, $status, $headers);
        }

        return self::make([
            'success' => true,
            'data' => self::resolve($data),
            'meta' => self::meta($meta),
        ], $status, $headers);
    }

    public static function created(mixed $data = null): JsonResponse
    {
        return self::success($data, 201);
    }

    public static function noContent(): JsonResponse
    {
        return self::success(null);
    }

    /**
     * @param  CursorPaginator<array-key, mixed>  $paginator
     * @param  array<string, mixed>  $meta
     * @param  array<string, string>  $headers
     */
    public static function paginated(mixed $items, CursorPaginator $paginator, array $meta = [], int $status = 200, array $headers = []): JsonResponse
    {
        $meta['pagination'] = [
            'next_cursor' => $paginator->nextCursor()?->encode(),
            'prev_cursor' => $paginator->previousCursor()?->encode(),
            'per_page' => $paginator->perPage(),
            'has_more' => $paginator->hasMorePages(),
        ];

        return self::make([
            'success' => true,
            'data' => self::resolve($items),
            'meta' => self::meta($meta),
        ], $status, $headers);
    }

    /**
     * @param  array<string, list<string>>  $fields  Validation messages per field.
     * @param  array<string, mixed>  $details
     * @param  array<string, string>  $headers
     */
    public static function error(
        ErrorCode $code,
        ?string $message = null,
        array $fields = [],
        array $details = [],
        ?int $status = null,
        array $headers = [],
    ): JsonResponse {
        $error = [
            'code' => $code->value,
            'message' => $message ?? __($code->messageKey()),
        ];

        if ($fields !== []) {
            $error['fields'] = $fields;
        }

        if ($details !== []) {
            $error['details'] = $details;
        }

        return self::make([
            'success' => false,
            'error' => $error,
            'meta' => self::meta(),
        ], $status ?? $code->httpStatus(), $headers);
    }

    /**
     * @param  array<string, mixed>  $extra
     * @return array<string, mixed>
     */
    private static function meta(array $extra = []): array
    {
        return ['request_id' => RequestId::current()] + $extra;
    }

    private static function resolve(mixed $data): mixed
    {
        if ($data instanceof JsonResource) {
            return $data->resolve(request());
        }

        return $data;
    }

    /**
     * @param  array<string, mixed>  $body
     * @param  array<string, string>  $headers
     */
    private static function make(array $body, int $status, array $headers): JsonResponse
    {
        return new JsonResponse($body, $status, $headers, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRESERVE_ZERO_FRACTION);
    }
}
