<?php

declare(strict_types=1);

namespace App\Modules\Identity\Listeners;

use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Identity\Models\UserSettings;

final class CreateUserSettings
{
    public function handle(UserRegistered $event): void
    {
        UserSettings::for($event->user);
    }
}
