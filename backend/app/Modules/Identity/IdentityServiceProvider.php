<?php

declare(strict_types=1);

namespace App\Modules\Identity;

use App\Support\Modules\ModuleServiceProvider;

/**
 * Users, authentication, settings, devices (routes arrive in stage 3).
 */
final class IdentityServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }
}
