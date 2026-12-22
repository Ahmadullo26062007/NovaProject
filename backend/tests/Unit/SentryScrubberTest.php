<?php

declare(strict_types=1);

namespace Tests\Unit;

use App\Support\Observability\SentryScrubber;
use PHPUnit\Framework\TestCase;
use Sentry\Event;
use Sentry\UserDataBag;

final class SentryScrubberTest extends TestCase
{
    public function test_strips_personal_and_secret_data(): void
    {
        $event = Event::createEvent();
        $event->setUser(UserDataBag::createFromUserIdentifier('user-1'));
        $event->setRequest([
            'url' => 'https://api.nova.uz/api/v1/notes/search?q=pasport',
            'method' => 'POST',
            'query_string' => 'q=pasport',
            'data' => ['amount' => '100.00', 'password' => 'x'],
            'cookies' => ['s' => 'y'],
            'headers' => ['Authorization' => 'Bearer 1|t', 'Accept-Language' => 'uz', 'Cookie' => 'a', 'X-Request-Id' => 'r1'],
        ]);

        $out = SentryScrubber::beforeSend($event);

        $this->assertNull($out->getUser());
        $this->assertSame([
            'url' => 'https://api.nova.uz/api/v1/notes/search',
            'method' => 'POST',
            'headers' => ['Accept-Language' => 'uz', 'X-Request-Id' => 'r1'],
        ], $out->getRequest());
    }
}
