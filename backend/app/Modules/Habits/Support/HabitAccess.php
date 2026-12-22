<?php

declare(strict_types=1);

namespace App\Modules\Habits\Support;

use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;

/**
 * Habits are a Plus/Pro feature. Creating, editing and logging need it; reading and deleting
 * stay available after a downgrade, so nobody loses access to their own data.
 */
final class HabitAccess
{
    public function __construct(private readonly PlanResolver $plans) {}

    public function allowed(User $user): bool
    {
        return $this->plans->planFor($user)->allows('habits');
    }

    public function assertAllowed(User $user): void
    {
        if (! $this->allowed($user)) {
            throw new ApiException(ErrorCode::UpgradeRequired, details: ['feature' => 'habits']);
        }
    }
}
