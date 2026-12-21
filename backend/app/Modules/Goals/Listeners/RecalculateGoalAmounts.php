<?php

declare(strict_types=1);

namespace App\Modules\Goals\Listeners;

use App\Modules\Goals\Support\GoalAmounts;
use App\Modules\Money\Events\TransactionsChanged;

final class RecalculateGoalAmounts
{
    public function __construct(private readonly GoalAmounts $amounts) {}

    public function handle(TransactionsChanged $event): void
    {
        if ($event->goalIds !== []) {
            $this->amounts->recalculate($event->goalIds);
        }
    }
}
