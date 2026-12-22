<?php

declare(strict_types=1);

return [
    'budget_total' => 'Overall budget',
    'budget_warning' => ['title' => '“:name” budget is :percent% used', 'body' => ':spent / :limit'],
    'budget_exceeded' => ['title' => '“:name” budget exceeded', 'body' => ':spent / :limit'],
    'debt_due_today' => 'Debt due today',
    'debt_due_tomorrow' => 'Debt due tomorrow',
    'debt_lent' => ':name owes you :amount',
    'debt_borrowed' => 'You owe :name :amount',
    'recurring_tomorrow' => 'Tomorrow: :name',
    'recurring_today' => 'Today: :name',
    'recurring_auto' => ':amount will be recorded automatically',
    'recurring_manual' => ':amount — payment day',
    'recurring_income' => 'Income',
    'recurring_expense' => 'Payment',
    'habit_reminder' => [
        'title' => 'Habit time: :name',
        'body' => 'Not done yet today — take a minute for it.',
    ],
];
