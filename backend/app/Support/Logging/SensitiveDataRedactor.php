<?php

declare(strict_types=1);

namespace App\Support\Logging;

/**
 * Masks secrets (passwords, tokens, OTP codes …) in arbitrarily nested arrays.
 * Used for log context and audit records.
 */
final class SensitiveDataRedactor
{
    public const MASK = '[REDACTED]';

    /** @var array<string, true> */
    private array $keys;

    /**
     * @param  list<string>  $keys
     */
    public function __construct(array $keys)
    {
        $this->keys = array_fill_keys(array_map('strtolower', $keys), true);
    }

    public static function fromConfig(): self
    {
        /** @var list<string> $keys */
        $keys = config('nova.sensitive_keys', []);

        return new self($keys);
    }

    /**
     * @param  array<array-key, mixed>  $data
     * @return array<array-key, mixed>
     */
    public function redact(array $data): array
    {
        foreach ($data as $key => $value) {
            if (is_string($key) && isset($this->keys[strtolower($key)])) {
                $data[$key] = self::MASK;
            } elseif (is_array($value)) {
                $data[$key] = $this->redact($value);
            }
        }

        return $data;
    }
}
