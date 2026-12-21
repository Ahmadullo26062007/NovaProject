<?php

declare(strict_types=1);

namespace App\Modules\Identity\Console;

use App\Modules\Identity\Actions\PurgeAccount;
use App\Modules\Identity\Enums\UserStatus;
use App\Modules\Identity\Models\User;
use Illuminate\Console\Command;

final class PurgeDeletedAccounts extends Command
{
    protected $signature = 'nova:accounts:purge';

    protected $description = 'Permanently delete accounts whose deletion grace period has ended';

    public function handle(PurgeAccount $purge): int
    {
        $deadline = now()->subDays((int) config('nova.account.deletion_grace_days'));
        $count = 0;

        User::query()
            ->where('status', UserStatus::PendingDeletion)
            ->where('deletion_requested_at', '<=', $deadline)
            ->lazyById(100)
            ->each(function (User $user) use ($purge, &$count) {
                $purge($user);
                $count++;
            });

        $this->info("Purged {$count} account(s).");

        return self::SUCCESS;
    }
}
