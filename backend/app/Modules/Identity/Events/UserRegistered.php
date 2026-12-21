<?php

declare(strict_types=1);

namespace App\Modules\Identity\Events;

use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Events\Dispatchable;

/**
 * A new account was created. Each module provisions its own defaults in a listener
 * (settings, default categories, free subscription …) — inside the same DB transaction.
 */
final class UserRegistered
{
    use Dispatchable;

    public function __construct(public readonly User $user) {}
}
