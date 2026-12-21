<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Enums\IdentifierType;
use InvalidArgumentException;

/**
 * A login identifier: e-mail or phone, normalized.
 *
 * Phones are stored in E.164. Uzbek local formats are accepted:
 * "+998 90 123-45-67", "998901234567", "90 123 45 67" → "+998901234567".
 */
final readonly class Identifier
{
    private function __construct(
        public IdentifierType $type,
        public string $value,
    ) {}

    public static function parse(string $raw): self
    {
        $raw = trim($raw);

        if (str_contains($raw, '@')) {
            $email = mb_strtolower($raw);

            if (filter_var($email, FILTER_VALIDATE_EMAIL) === false || mb_strlen($email) > 254) {
                throw new InvalidArgumentException('Invalid e-mail.');
            }

            return new self(IdentifierType::Email, $email);
        }

        return new self(IdentifierType::Phone, self::normalizePhone($raw));
    }

    public static function tryParse(?string $raw): ?self
    {
        if ($raw === null || $raw === '') {
            return null;
        }

        try {
            return self::parse($raw);
        } catch (InvalidArgumentException) {
            return null;
        }
    }

    public static function normalizePhone(string $raw): string
    {
        if (preg_match('/[^\d\s\-\(\)\+]/', $raw) === 1) {
            throw new InvalidArgumentException('Invalid phone.');
        }

        $hasPlus = str_starts_with(trim($raw), '+');
        $digits = preg_replace('/\D/', '', $raw) ?? '';

        if (! $hasPlus && strlen($digits) === 9) {
            $digits = '998'.$digits; // local Uzbek number without country code
        }

        if (preg_match('/^[1-9]\d{7,14}$/', $digits) !== 1) {
            throw new InvalidArgumentException('Invalid phone.');
        }

        return '+'.$digits;
    }

    public function isEmail(): bool
    {
        return $this->type === IdentifierType::Email;
    }

    /**
     * Keyed hash used to look up OTP codes and rate-limit buckets without storing the identifier.
     */
    public function hash(): string
    {
        return hash_hmac('sha256', $this->type->value.':'.$this->value, (string) config('app.key'));
    }

    /**
     * Safe to show to the user / write to logs: "a***z@nova.uz", "+99890*****67".
     */
    public function masked(): string
    {
        if ($this->isEmail()) {
            [$local, $domain] = explode('@', $this->value, 2);
            $visible = mb_strlen($local) <= 2 ? mb_substr($local, 0, 1) : mb_substr($local, 0, 1).'***'.mb_substr($local, -1);

            return $visible.'@'.$domain;
        }

        return substr($this->value, 0, 6).str_repeat('*', max(0, strlen($this->value) - 8)).substr($this->value, -2);
    }
}
