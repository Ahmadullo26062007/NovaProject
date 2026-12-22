<?php

use App\Modules\Assistant\AssistantServiceProvider;
use App\Modules\Billing\BillingServiceProvider;
use App\Modules\Dashboard\DashboardServiceProvider;
use App\Modules\Goals\GoalsServiceProvider;
use App\Modules\Habits\HabitsServiceProvider;
use App\Modules\Identity\IdentityServiceProvider;
use App\Modules\Memory\MemoryServiceProvider;
use App\Modules\Money\MoneyServiceProvider;
use App\Modules\Notifications\NotificationsServiceProvider;
use App\Modules\Planner\PlannerServiceProvider;
use App\Modules\Sync\SyncServiceProvider;
use App\Modules\System\SystemServiceProvider;
use App\Providers\AppServiceProvider;

return [
    AppServiceProvider::class,

    // NOVA modules (app/Modules/*)
    SystemServiceProvider::class,
    IdentityServiceProvider::class,
    BillingServiceProvider::class,
    MoneyServiceProvider::class,
    GoalsServiceProvider::class,
    PlannerServiceProvider::class,
    DashboardServiceProvider::class,
    HabitsServiceProvider::class,
    MemoryServiceProvider::class,
    AssistantServiceProvider::class,
    NotificationsServiceProvider::class,
    SyncServiceProvider::class,
];
