<?php

declare(strict_types=1);

namespace App\Modules\Dashboard;

use App\Support\Modules\ModuleServiceProvider;

/**
 * Home screen: one read-only aggregate over Money, Planner and Goals.
 */
final class DashboardServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }
}
