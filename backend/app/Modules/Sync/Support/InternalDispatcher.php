<?php

declare(strict_types=1);

namespace App\Modules\Sync\Support;

use Illuminate\Contracts\Container\Container;
use Illuminate\Http\Request;
use Illuminate\Routing\Router;
use Illuminate\Support\Facades\Facade;
use Symfony\Component\HttpFoundation\Response;

/**
 * Applies a mutation through the very REST route a client would call online: same
 * FormRequest validation, same Action, same audit and ownership checks. Runs inside the
 * current request with the caller's own credentials (never another user's).
 */
final class InternalDispatcher
{
    public const ATTRIBUTE = 'nova.sync_internal';

    public function __construct(
        private readonly Router $router,
        private readonly Container $app,
    ) {}

    /**
     * @param  array<string, mixed>  $body
     * @return array{0: int, 1: array<string, mixed>} [status, decoded JSON]
     */
    public function dispatch(Request $origin, string $method, string $path, array $body = []): array
    {
        $sub = Request::create('/api/v1/'.ltrim($path, '/'), $method, [], [], [], [
            'HTTP_ACCEPT' => 'application/json',
            'CONTENT_TYPE' => 'application/json',
            'REMOTE_ADDR' => $origin->ip(),
        ], $body === [] ? null : (string) json_encode($body));
        foreach (['Authorization', 'Accept-Language'] as $header) {
            if ($origin->headers->has($header)) {
                $sub->headers->set($header, (string) $origin->headers->get($header));
            }
        }
        $sub->attributes->set(self::ATTRIBUTE, true);
        $sub->setUserResolver($origin->getUserResolver());

        // FormRequests and helpers resolve the request from the container: point it at the sub-request.
        $this->app->instance('request', $sub);
        Facade::clearResolvedInstance('request');

        try {
            /** @var Response $response */
            $response = $this->router->dispatch($sub);
        } finally {
            $this->app->instance('request', $origin);
            Facade::clearResolvedInstance('request');
        }

        $decoded = json_decode((string) $response->getContent(), true);

        return [$response->getStatusCode(), is_array($decoded) ? $decoded : []];
    }
}
