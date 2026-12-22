<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Money\Events\TransactionsChanged;
use App\Modules\Notifications\Jobs\CheckBudgetAlertsJob;

final class QueueBudgetCheck
{
    public function handle(TransactionsChanged $event): void
    {
        // After commit: a rolled-back transaction never triggers an alert.
        CheckBudgetAlertsJob::dispatch($event->userId)->afterCommit();
    }
}
