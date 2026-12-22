<?php

declare(strict_types=1);

namespace App\Support\Http\Routing;

use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Str;

/**
 * Route model binding that only ever looks inside the authenticated user's data.
 * A foreign id, a missing id and a malformed id all produce the same 404 (docs/API.md §3).
 *
 *   OwnedBinding::register('wallet', Wallet::class);   // {wallet} in routes
 */
final class OwnedBinding
{
    /** @var array<string, class-string<Model>> parameter => model; read by the API surface test */
    private static array $registered = [];

    /**
     * @param  class-string<Model>  $model
     */
    public static function register(string $parameter, string $model): void
    {
        self::$registered[$parameter] = $model;
        Route::bind($parameter, static function (string $value) use ($model): Model {
            $user = request()->user();

            if ($user === null || ! Str::isUuid($value)) {
                throw new ApiException(ErrorCode::NotFound);
            }

            return $model::query()
                ->where('user_id', $user->getAuthIdentifier())
                ->whereKey($value)
                ->first() ?? throw new ApiException(ErrorCode::NotFound);
        });
    }

    /**
     * @return array<string, class-string<Model>>
     */
    public static function registered(): array
    {
        return self::$registered;
    }
}
