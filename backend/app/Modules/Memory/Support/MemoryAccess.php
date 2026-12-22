<?php

declare(strict_types=1);

namespace App\Modules\Memory\Support;

use App\Modules\Billing\Support\PlanResolver;
use App\Modules\Identity\Models\User;
use App\Support\Exceptions\ApiException;
use App\Support\Exceptions\ErrorCode;

/**
 * Memory is a Pro feature. Writing needs it; reading, searching and deleting existing notes
 * stay available after a downgrade.
 */
final class MemoryAccess
{
    public function __construct(private readonly PlanResolver $plans) {}

    public function allowed(User $user): bool
    {
        return $this->plans->planFor($user)->allows('memory');
    }

    public function assertAllowed(User $user): void
    {
        if (! $this->allowed($user)) {
            throw new ApiException(ErrorCode::UpgradeRequired, details: ['feature' => 'memory']);
        }
    }
}
