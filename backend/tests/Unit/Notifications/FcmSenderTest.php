<?php

declare(strict_types=1);

namespace Tests\Unit\Notifications;

use App\Modules\Notifications\Push\FcmSender;
use App\Modules\Notifications\Push\PushMessage;
use App\Modules\Notifications\Push\PushUnavailable;
use GuzzleHttp\Client;
use GuzzleHttp\Handler\MockHandler;
use GuzzleHttp\HandlerStack;
use GuzzleHttp\Middleware;
use GuzzleHttp\Psr7\Response;
use Illuminate\Cache\ArrayStore;
use Illuminate\Cache\Repository;
use InvalidArgumentException;
use PHPUnit\Framework\TestCase;
use Psr\Http\Message\RequestInterface;

final class FcmSenderTest extends TestCase
{
    /** @var list<array{request: RequestInterface}> */
    private array $history = [];

    private static string $privateKey = '';

    private static string $publicKey = '';

    public static function setUpBeforeClass(): void
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        self::assertNotFalse($key);
        openssl_pkey_export($key, $pem);
        self::$privateKey = $pem;
        self::$publicKey = (string) openssl_pkey_get_details($key)['key'];
    }

    /**
     * @param  list<Response>  $responses
     */
    private function sender(array $responses): FcmSender
    {
        $stack = HandlerStack::create(new MockHandler($responses));
        $stack->push(Middleware::history($this->history));

        return new FcmSender(
            ['project_id' => 'nova-test', 'client_email' => 'push@nova-test.iam.gserviceaccount.com', 'private_key' => self::$privateKey],
            new Client(['handler' => $stack]),
            new Repository(new ArrayStore),
        );
    }

    private static function tokenResponse(string $token = 'ya29.access'): Response
    {
        return new Response(200, [], (string) json_encode(['access_token' => $token, 'expires_in' => 3599]));
    }

    private static function fcmError(int $status, string $code): Response
    {
        return new Response($status, [], (string) json_encode(['error' => [
            'status' => $status === 404 ? 'NOT_FOUND' : 'INVALID_ARGUMENT',
            'details' => [['@type' => 'type.googleapis.com/google.firebase.fcm.v1.FcmError', 'errorCode' => $code]],
        ]]));
    }

    public function test_signs_a_service_account_jwt_and_sends_v1_messages(): void
    {
        $sender = $this->sender([self::tokenResponse(), new Response(200, [], '{"name":"m1"}'), new Response(200, [], '{"name":"m2"}')]);

        $report = $sender->send(new PushMessage('Salom', 'Matn', ['type' => 'reminder']), ['tok-1', 'tok-2', 'tok-1']);

        $this->assertSame(2, $report->delivered);
        $this->assertSame([], $report->invalidTokens);
        $this->assertCount(3, $this->history); // one auth + one per distinct token

        // OAuth: RS256 JWT with the messaging scope, verifiable with the account's public key.
        parse_str((string) $this->history[0]['request']->getBody(), $form);
        $this->assertSame('urn:ietf:params:oauth:grant-type:jwt-bearer', $form['grant_type']);
        [$header, $claims, $signature] = explode('.', (string) $form['assertion']);
        $decode = fn (string $part) => base64_decode(strtr($part, '-_', '+/'));
        $this->assertSame(1, openssl_verify("{$header}.{$claims}", (string) $decode($signature), self::$publicKey, OPENSSL_ALGO_SHA256));
        $payload = json_decode((string) $decode($claims), true);
        $this->assertSame('https://www.googleapis.com/auth/firebase.messaging', $payload['scope']);
        $this->assertSame('push@nova-test.iam.gserviceaccount.com', $payload['iss']);

        $send = $this->history[1]['request'];
        $this->assertSame('https://fcm.googleapis.com/v1/projects/nova-test/messages:send', (string) $send->getUri());
        $this->assertSame('Bearer ya29.access', $send->getHeaderLine('Authorization'));
        $body = json_decode((string) $send->getBody(), true);
        $this->assertSame('tok-1', $body['message']['token']);
        $this->assertSame(['title' => 'Salom', 'body' => 'Matn'], $body['message']['notification']);
        $this->assertSame(['type' => 'reminder'], $body['message']['data']);
        $this->assertSame('nova_default', $body['message']['android']['notification']['channel_id']);
    }

    public function test_access_token_is_cached_between_sends(): void
    {
        $sender = $this->sender([self::tokenResponse(), new Response(200), new Response(200)]);

        $sender->send(new PushMessage('A', null), ['t1']);
        $sender->send(new PushMessage('B', null), ['t2']);

        $this->assertCount(3, $this->history);
    }

    public function test_unregistered_tokens_are_reported_but_a_bad_request_is_not(): void
    {
        $sender = $this->sender([
            self::tokenResponse(),
            self::fcmError(404, 'UNREGISTERED'),
            self::fcmError(400, 'INVALID_ARGUMENT'),
            new Response(200),
        ]);

        $report = $sender->send(new PushMessage('A', null), ['gone', 'weird', 'fine']);

        $this->assertSame(1, $report->delivered);
        $this->assertSame(['gone'], $report->invalidTokens);
    }

    public function test_expired_access_token_is_refreshed_once(): void
    {
        $sender = $this->sender([self::tokenResponse('old'), new Response(401), self::tokenResponse('new'), new Response(200)]);

        $this->assertSame(1, $sender->send(new PushMessage('A', null), ['t'])->delivered);
        $this->assertSame('Bearer new', $this->history[3]['request']->getHeaderLine('Authorization'));
    }

    public function test_server_errors_are_temporary(): void
    {
        $this->expectException(PushUnavailable::class);

        $this->sender([self::tokenResponse(), new Response(503)])->send(new PushMessage('A', null), ['t']);
    }

    public function test_missing_credentials_file_is_rejected(): void
    {
        $this->expectException(InvalidArgumentException::class);

        FcmSender::fromConfig(['credentials' => '/nonexistent/fcm.json'], new Repository(new ArrayStore));
    }
}
