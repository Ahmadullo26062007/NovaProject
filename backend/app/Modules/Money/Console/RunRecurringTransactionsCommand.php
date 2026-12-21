<?php

declare(strict_types=1);

namespace App\Modules\Money\Console;

use App\Modules\Money\Actions\Recurring\RunRecurringTransactions;
use Illuminate\Console\Command;

final class RunRecurringTransactionsCommand extends Command
{
    protected $signature = 'nova:recurring:run';

    protected $description = 'Create transactions for due recurring rules';

    public function handle(RunRecurringTransactions $run): int
    {
        $this->info('Created '.$run().' transaction(s).');

        return self::SUCCESS;
    }
}
