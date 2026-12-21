<?php

declare(strict_types=1);

namespace App\Support\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Locale priority: Accept-Language header → authenticated user's locale → default (uz).
 */
final class SetLocale
{
    public function handle(Request $request, Closure $next): Response
    {
        /** @var list<string> $supported */
        $supported = config('nova.locales');

        app()->setLocale($this->resolve($request, $supported));

        $response = $next($request);
        $response->headers->set('Content-Language', app()->getLocale());

        return $response;
    }

    /**
     * @param  list<string>  $supported
     */
    private function resolve(Request $request, array $supported): string
    {
        // getLanguages() is ordered by q-value; "uz-Latn-UZ" and "ru_RU" match by primary subtag.
        foreach ($request->getLanguages() as $language) {
            $primary = strtolower(strtok($language, '-_') ?: '');

            if (in_array($primary, $supported, true)) {
                return $primary;
            }
        }

        $userLocale = $request->bearerToken() !== null ? $request->user('sanctum')?->locale : null;

        return in_array($userLocale, $supported, true) ? $userLocale : config('nova.default_locale');
    }
}
