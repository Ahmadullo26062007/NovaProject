<?php

declare(strict_types=1);

namespace App\Modules\Money;

use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Money\Listeners\ProvisionDefaultCategories;
use App\Modules\Money\Models\Budget;
use App\Modules\Money\Models\Category;
use App\Modules\Money\Models\Debt;
use App\Modules\Money\Models\DebtPayment;
use App\Modules\Money\Models\RecurringTransaction;
use App\Modules\Money\Models\Transaction;
use App\Modules\Money\Models\Wallet;
use App\Support\Modules\ModuleServiceProvider;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\Facades\Event;

/**
 * Wallets, categories, transactions, budgets, debts, recurring transactions, analytics.
 */
final class MoneyServiceProvider extends ModuleServiceProvider
{
    protected function modulePath(): string
    {
        return __DIR__;
    }

    public function boot(): void
    {
        parent::boot();

        Relation::enforceMorphMap([
            'wallet' => Wallet::class,
            'category' => Category::class,
            'transaction' => Transaction::class,
            'budget' => Budget::class,
            'debt' => Debt::class,
            'debt_payment' => DebtPayment::class,
            'recurring_transaction' => RecurringTransaction::class,
        ]);
        Event::listen(UserRegistered::class, ProvisionDefaultCategories::class);
    }
}
