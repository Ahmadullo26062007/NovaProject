<?php

declare(strict_types=1);

namespace App\Modules\Identity\Enums;

enum IdentifierType: string
{
    case Email = 'email';
    case Phone = 'phone';
}
