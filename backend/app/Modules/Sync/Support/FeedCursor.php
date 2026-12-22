<?php

declare(strict_types=1);

namespace App\Modules\Sync\Support;

use Illuminate\Validation\ValidationException;

/**
 * Opaque change-feed position "{xid}.{revision}": rows are read in (writing transaction, revision)
 * order and only from transactions that have finished (ADR-004).
 */
final readonly class FeedCursor
{
    public function __construct(public int $xid = 0, public int $revision = 0) {}

    public static function parse(?string $value): self
    {
        if ($value === null || $value === '' || $value === '0') {
            return new self;
        }
        if (preg_match('/^(\d{1,19})\.(\d{1,19})$/', $value, $m) !== 1) {
            throw ValidationException::withMessages(['since' => __('validation.regex', ['attribute' => 'since'])]);
        }

        return new self((int) $m[1], (int) $m[2]);
    }

    public function __toString(): string
    {
        return "{$this->xid}.{$this->revision}";
    }
}
