<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Console;

use App\Modules\Assistant\Actions\DecidePendingAction;
use Illuminate\Console\Command;

final class ExpirePendingActionsCommand extends Command
{
    protected $signature = 'nova:ai:expire-actions';

    protected $description = 'Mark AI pending actions past their expires_at as expired';

    public function handle(): int
    {
        $this->info('Expired: '.DecidePendingAction::expireOverdue());

        return self::SUCCESS;
    }
}
