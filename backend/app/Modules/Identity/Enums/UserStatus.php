<?php

declare(strict_types=1);

namespace App\Modules\Identity\Enums;

enum UserStatus: string
{
    case Active = 'active';
    case PendingDeletion = 'pending_deletion';
    case Suspended = 'suspended';
}
