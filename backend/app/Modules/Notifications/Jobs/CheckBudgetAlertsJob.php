<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Jobs;

use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Actions\CheckBudgetAlerts;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;

/**
 * Off the request path; a burst of edits by one user collapses into one check.
 */
final class CheckBudgetAlertsJob implements ShouldBeUnique, ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    public int $uniqueFor = 30;

    public function __construct(public readonly string $userId) {}

    public function uniqueId(): string
    {
        return $this->userId;
    }

    public function handle(CheckBudgetAlerts $check): void
    {
        $user = User::query()->find($this->userId);
        if ($user !== null) {
            $check($user);
        }
    }
}
