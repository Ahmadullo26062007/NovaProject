<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Push;

use GuzzleHttp\Client;
use GuzzleHttp\ClientInterface;
use GuzzleHttp\Exception\BadResponseException;
use GuzzleHttp\Exception\GuzzleException;
use Illuminate\Contracts\Cache\Repository as Cache;
use InvalidArgumentException;
use JsonException;

/**
 * Firebase Cloud Messaging HTTP v1. Authenticates with a service account (RS256 JWT →
 * OAuth2 access token, cached ~55 min). The service-account file stays on the server.
 */
final class FcmSender implements PushSender
{
    private const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    /**
     * @param  array{project_id: string, client_email: string, private_key: string, token_uri?: string}  $account
     */
    public function __construct(
        private readonly array $account,
        private readonly ClientInterface $http,
        private readonly Cache $cache,
        private readonly string $androidChannel = 'nova_default',
    ) {}

    /**
     * @param  array<string, mixed>  $config  nova.push.fcm
     */
    public static function fromConfig(array $config, Cache $cache, ?ClientInterface $http = null): self
    {
        $path = (string) ($config['credentials'] ?? '');
        if ($path === '' || ! is_readable($path)) {
            throw new InvalidArgumentException('FCM credentials file is missing.');
        }

        try {
            $account = json_decode((string) file_get_contents($path), true, 8, JSON_THROW_ON_ERROR);
        } catch (JsonException) {
            throw new InvalidArgumentException('FCM credentials file is not valid JSON.');
        }

        foreach (['project_id', 'client_email', 'private_key'] as $key) {
            if (! is_array($account) || ! is_string($account[$key] ?? null) || $account[$key] === '') {
                throw new InvalidArgumentException("FCM credentials: {$key} is missing.");
            }
        }

        /** @var array{project_id: string, client_email: string, private_key: string, token_uri?: string} $account */
        return new self(
            $account,
            $http ?? new Client(['timeout' => (int) ($config['timeout'] ?? 10)]),
            $cache,
            (string) ($config['android_channel'] ?? 'nova_default'),
        );
    }

    public function name(): string
    {
        return 'fcm';
    }

    public function send(PushMessage $message, array $tokens): PushReport
    {
        $delivered = 0;
        $invalid = [];

        foreach (array_values(array_unique($tokens)) as $token) {
            match ($this->sendOne($message, $token)) {
                'ok' => $delivered++,
                'invalid' => $invalid[] = $token,
                'rejected' => null,
            };
        }

        return new PushReport($delivered, $invalid);
    }

    /**
     * @return 'ok'|'invalid'|'rejected'
     */
    private function sendOne(PushMessage $message, string $token, bool $retried = false): string
    {
        $url = "https://fcm.googleapis.com/v1/projects/{$this->account['project_id']}/messages:send";
        $notification = array_filter(['title' => $message->title, 'body' => $message->body], fn ($v) => $v !== null);

        try {
            $this->http->request('POST', $url, [
                'headers' => ['Authorization' => 'Bearer '.$this->accessToken()],
                'json' => ['message' => [
                    'token' => $token,
                    'notification' => $notification,
                    'data' => (object) $message->data,
                    'android' => ['priority' => 'high', 'notification' => ['channel_id' => $this->androidChannel]],
                    'apns' => ['payload' => ['aps' => ['sound' => 'default']]],
                ]],
            ]);

            return 'ok';
        } catch (BadResponseException $e) {
            $status = $e->getResponse()->getStatusCode();
            $code = $this->fcmErrorCode($e);

            // Only a token the app no longer owns is dropped; a 400 may be our payload, not the token.
            if ($status === 404 || $code === 'UNREGISTERED') {
                return 'invalid';
            }
            if ($status === 400 || $status === 403) {
                return 'rejected';
            }
            if ($status === 401 && ! $retried) {
                $this->cache->forget($this->cacheKey());

                return $this->sendOne($message, $token, true);
            }

            // The message (and token) never goes to the log.
            throw new PushUnavailable("FCM send failed (HTTP {$status}).");
        } catch (GuzzleException) {
            throw new PushUnavailable('FCM is unreachable.');
        }
    }

    private function fcmErrorCode(BadResponseException $e): ?string
    {
        $body = json_decode((string) $e->getResponse()->getBody(), true);
        if (! is_array($body)) {
            return null;
        }
        foreach ((array) ($body['error']['details'] ?? []) as $detail) {
            if (is_array($detail) && isset($detail['errorCode'])) {
                return (string) $detail['errorCode'];
            }
        }

        return isset($body['error']['status']) ? (string) $body['error']['status'] : null;
    }

    private function accessToken(): string
    {
        /** @var string $token */
        $token = $this->cache->remember($this->cacheKey(), 55 * 60, function (): string {
            $tokenUri = $this->account['token_uri'] ?? 'https://oauth2.googleapis.com/token';
            try {
                $response = $this->http->request('POST', $tokenUri, ['form_params' => [
                    'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                    'assertion' => $this->jwt($tokenUri),
                ]]);
            } catch (GuzzleException) {
                throw new PushUnavailable('FCM authentication failed.');
            }

            $data = json_decode((string) $response->getBody(), true);
            if (! is_array($data) || ! is_string($data['access_token'] ?? null)) {
                throw new PushUnavailable('FCM authentication returned no token.');
            }

            return $data['access_token'];
        });

        return $token;
    }

    private function jwt(string $audience): string
    {
        $now = time();
        $encode = fn (array $part): string => rtrim(strtr(base64_encode((string) json_encode($part)), '+/', '-_'), '=');
        $unsigned = $encode(['alg' => 'RS256', 'typ' => 'JWT']).'.'.$encode([
            'iss' => $this->account['client_email'],
            'scope' => self::SCOPE,
            'aud' => $audience,
            'iat' => $now,
            'exp' => $now + 3600,
        ]);

        $key = openssl_pkey_get_private($this->account['private_key']);
        if ($key === false || ! openssl_sign($unsigned, $signature, $key, OPENSSL_ALGO_SHA256)) {
            throw new PushUnavailable('FCM private key is invalid.');
        }

        return $unsigned.'.'.rtrim(strtr(base64_encode($signature), '+/', '-_'), '=');
    }

    private function cacheKey(): string
    {
        return 'nova:fcm:token:'.sha1($this->account['client_email']);
    }
}
