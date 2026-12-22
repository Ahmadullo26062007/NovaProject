<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Console;

use App\Modules\Notifications\Actions\DispatchDueReminders;
use Illuminate\Console\Command;

final class DispatchRemindersCommand extends Command
{
    protected $signature = 'nova:reminders:dispatch';

    protected $description = 'Send notifications for due reminders';

    public function handle(DispatchDueReminders $dispatch): int
    {
        $this->info('Processed '.$dispatch().' reminder(s).');

        return self::SUCCESS;
    }
}
