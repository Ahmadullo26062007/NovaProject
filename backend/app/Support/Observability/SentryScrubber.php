<?php

declare(strict_types=1);

namespace App\Support\Observability;

use Sentry\Event;
use Sentry\EventHint;

/**
 * Last line of defence before an error leaves for Sentry: no request bodies (money, notes, passwords),
 * no cookies or auth headers, no query strings (search terms), no user identity beyond nothing.
 */
final class SentryScrubber
{
    private const SAFE_HEADERS = ['accept', 'accept-language', 'content-type', 'user-agent', 'x-request-id'];

    public static function beforeSend(Event $event, ?EventHint $hint = null): Event
    {
        $request = $event->getRequest();
        if ($request !== []) {
            unset($request['data'], $request['cookies'], $request['query_string'], $request['env']);
            if (isset($request['headers']) && is_array($request['headers'])) {
                $request['headers'] = array_filter(
                    $request['headers'],
                    fn ($_, $name) => in_array(strtolower((string) $name), self::SAFE_HEADERS, true),
                    ARRAY_FILTER_USE_BOTH,
                );
            }
            if (isset($request['url']) && is_string($request['url'])) {
                $request['url'] = strtok($request['url'], '?');
            }
            $event->setRequest($request);
        }
        $event->setUser(null);

        return $event;
    }
}
