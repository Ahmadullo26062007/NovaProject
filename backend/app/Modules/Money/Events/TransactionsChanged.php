<?php

declare(strict_types=1);

namespace App\Modules\Money\Events;

use Illuminate\Foundation\Events\Dispatchable;

/**
 * Fired inside the DB transaction after transactions were created/updated/deleted.
 * Other modules react synchronously (e.g. Goals recalculates linked goal amounts).
 */
final class TransactionsChanged
{
    use Dispatchable;

    /**
     * @param  list<string>  $goalIds  Goals linked before or after the change.
     */
    public function __construct(
        public readonly string $userId,
        public readonly array $goalIds = [],
    ) {}
}
