<?php

use App\Modules\Identity\IdentityServiceProvider;
use App\Modules\System\SystemServiceProvider;
use App\Providers\AppServiceProvider;

return [
    AppServiceProvider::class,

    // NOVA modules (app/Modules/*)
    SystemServiceProvider::class,
    IdentityServiceProvider::class,
];
