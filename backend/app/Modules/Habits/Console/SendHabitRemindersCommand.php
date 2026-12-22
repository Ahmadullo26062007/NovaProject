<?php

declare(strict_types=1);

namespace App\Modules\Habits\Console;

use App\Modules\Habits\Actions\SendHabitReminders;
use Illuminate\Console\Command;

final class SendHabitRemindersCommand extends Command
{
    protected $signature = 'nova:habits:remind';

    protected $description = 'Send due habit reminders';

    public function handle(SendHabitReminders $send): int
    {
        $this->info("Sent {$send()} habit reminder(s).");

        return self::SUCCESS;
    }
}
