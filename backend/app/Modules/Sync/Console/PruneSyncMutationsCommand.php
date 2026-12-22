<?php

declare(strict_types=1);

namespace App\Modules\Sync\Console;

use App\Modules\Sync\Models\SyncMutation;
use Illuminate\Console\Command;

final class PruneSyncMutationsCommand extends Command
{
    protected $signature = 'nova:sync:prune';

    protected $description = 'Forget pushed mutation results older than 30 days';

    public function handle(): int
    {
        $this->info('Pruned '.SyncMutation::query()->where('created_at', '<', now()->subDays(30))->delete().' mutation result(s).');

        return self::SUCCESS;
    }
}
