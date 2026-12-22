<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Console;

use App\Modules\Notifications\Actions\NotifyUpcomingPayments;
use Illuminate\Console\Command;

final class NotifyUpcomingPaymentsCommand extends Command
{
    protected $signature = 'nova:notifications:upcoming';

    protected $description = 'Notify about debts and recurring payments due today/tomorrow';

    public function handle(NotifyUpcomingPayments $notify): int
    {
        $this->info('Created '.$notify().' notification(s).');

        return self::SUCCESS;
    }
}
