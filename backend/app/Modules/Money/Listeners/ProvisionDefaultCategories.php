<?php

declare(strict_types=1);

namespace App\Modules\Money\Listeners;

use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Money\Support\DefaultCategories;

final class ProvisionDefaultCategories
{
    public function __construct(private readonly DefaultCategories $categories) {}

    public function handle(UserRegistered $event): void
    {
        $this->categories->provision($event->user);
    }
}
