// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Kunim';

  @override
  String get appTagline => 'Your Life. One Place.';

  @override
  String get navHome => 'Home';

  @override
  String get navMoney => 'Money';

  @override
  String get navPlanner => 'Planner';

  @override
  String get navGoals => 'Goals';

  @override
  String get quickAdd => 'Quick add';

  @override
  String get quickAddTransaction => 'Income or expense';

  @override
  String get quickAddTask => 'Task';

  @override
  String get quickAddGoal => 'Goal';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to your account';

  @override
  String get identifierLabel => 'Email or phone';

  @override
  String get identifierHint => 'you@example.com or +998 90 123 45 67';

  @override
  String get passwordLabel => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get logout => 'Sign out';

  @override
  String get fieldRequired => 'Please fill in this field';

  @override
  String get errorNetwork => 'No internet connection. Check your connection and try again.';

  @override
  String get errorServer => 'Something went wrong on our side. Please try again shortly.';

  @override
  String get errorUnknown => 'An unexpected error occurred.';

  @override
  String get errorSessionExpired => 'Your session has ended. Please sign in again.';

  @override
  String get retry => 'Try again';

  @override
  String get offlineBanner => 'Offline · changes are being saved';

  @override
  String greetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String greetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String get totalBalance => 'Total balance';

  @override
  String walletsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count wallets', one: '1 wallet', zero: 'No wallets');
    return '$_temp0';
  }

  @override
  String get homeSoonTitle => 'Dashboard is on its way';

  @override
  String get homeSoonBody => 'Today’s tasks, monthly spending and your goals will appear here.';

  @override
  String get moneyEmptyTitle => 'Money';

  @override
  String get moneyEmptyBody => 'Wallets, transactions and budgets will live here.';

  @override
  String get plannerEmptyTitle => 'Planner';

  @override
  String get plannerEmptyBody => 'Your day and week plans, calendar and reminders will live here.';

  @override
  String get goalsEmptyTitle => 'Goals';

  @override
  String get goalsEmptyBody => 'Your goals and their progress will live here.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageLabel => 'Language';

  @override
  String get galleryTitle => 'Components';

  @override
  String get aiAssistant => 'AI assistant';

  @override
  String get onboardingMoneyTitle => 'Your money, under control';

  @override
  String get onboardingMoneyBody => 'Income, expenses, debts and budgets — all in one place, accounted for exactly.';

  @override
  String get onboardingPlanTitle => 'Plan your day';

  @override
  String get onboardingPlanBody => 'Tasks, recurring to-dos and reminders that reach you at the right time.';

  @override
  String get onboardingGoalsTitle => 'Reach your goals';

  @override
  String get onboardingGoalsBody => 'Break big goals into milestones — the AI assistant helps at every step.';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingHaveAccount => 'I have an account';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get noAccountPrompt => 'No account yet?';

  @override
  String get registerLink => 'Sign up';

  @override
  String get haveAccountPrompt => 'Already have an account?';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerSubtitle => 'Get started in seconds';

  @override
  String get nameLabel => 'Your name';

  @override
  String get passwordRulesHint => 'At least 8 characters, letters and numbers';

  @override
  String get passwordTooWeak => 'At least 8 characters with letters and numbers';

  @override
  String get identifierInvalid => 'Enter a valid email or a phone number with +998';

  @override
  String get nameTooShort => 'Name must be at least 2 letters';

  @override
  String get registerButton => 'Continue';

  @override
  String get termsNote => 'By continuing you agree to the Terms of Use and Privacy Policy.';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSentEmail(String target) {
    return 'We sent a 6-digit code to $target';
  }

  @override
  String otpSentSms(String target) {
    return 'We texted a 6-digit code to $target';
  }

  @override
  String otpResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get otpResend => 'Resend code';

  @override
  String get otpResent => 'A new code has been sent';

  @override
  String get otpVerify => 'Verify';

  @override
  String get otpCodeLabel => 'Verification code';

  @override
  String get otpCodeInvalid => 'Enter the 6-digit code';

  @override
  String get otpWrongAccount => 'Use different details';

  @override
  String get forgotTitle => 'Reset password';

  @override
  String get forgotSubtitle => 'Enter your email or phone — we\'ll send you a verification code.';

  @override
  String get sendCode => 'Send code';

  @override
  String get resetTitle => 'New password';

  @override
  String resetSubtitle(String target) {
    return 'Enter the code sent to $target and a new password';
  }

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get resetButton => 'Save password';

  @override
  String get resetDone => 'Password updated. Sign in with your new password.';

  @override
  String get back => 'Back';

  @override
  String get monthSummaryTitle => 'This month';

  @override
  String get incomeLabel => 'Income';

  @override
  String get expenseLabel => 'Expenses';

  @override
  String get netLabel => 'Net';

  @override
  String expenseLessThanLastMonth(String percent) {
    return '$percent less than this time last month';
  }

  @override
  String expenseMoreThanLastMonth(String percent) {
    return '$percent more than this time last month';
  }

  @override
  String get expenseSameAsLastMonth => 'Same as last month';

  @override
  String get todayTasksTitle => 'Today\'s tasks';

  @override
  String tasksProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String overdueTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count overdue', one: '1 overdue');
    return '$_temp0';
  }

  @override
  String get noTasksToday => 'Nothing planned for today. Rest or add a task.';

  @override
  String get openPlanner => 'Open planner';

  @override
  String get upcomingPaymentsTitle => 'Upcoming payments';

  @override
  String get noUpcomingPayments => 'No payments in the next 7 days.';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get debtPayment => 'Debt';

  @override
  String get goalsTitle => 'Goals';

  @override
  String get noActiveGoals => 'No active goals yet. Add your first one.';

  @override
  String goalDue(String date) {
    return 'Due $date';
  }

  @override
  String get insightsTitle => 'Insights';

  @override
  String get customizeDashboard => 'Customize dashboard';

  @override
  String get customizeHint => 'Drag to reorder; switch off what you don\'t need.';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get widgetBalance => 'Total balance';

  @override
  String get widgetMonthSummary => 'Month summary';

  @override
  String get widgetTodayTasks => 'Today\'s tasks';

  @override
  String get widgetUpcomingPayments => 'Upcoming payments';

  @override
  String get widgetGoals => 'Goals';

  @override
  String get widgetHabits => 'Habits';

  @override
  String get widgetInsights => 'Insights';

  @override
  String get nothingToShow => 'All blocks are switched off. Turn them on in settings.';

  @override
  String get taskUpdateFailed => 'Couldn\'t update the task';

  @override
  String get tabTransactions => 'Transactions';

  @override
  String get tabWallets => 'Wallets';

  @override
  String get tabBudgets => 'Budgets';

  @override
  String get tabDebts => 'Debts';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirmDeleteTitle => 'Delete?';

  @override
  String get confirmDeleteTransaction => 'The transaction will be deleted and the wallet balance recalculated.';

  @override
  String get deleted => 'Deleted';

  @override
  String get typeExpense => 'Expense';

  @override
  String get typeIncome => 'Income';

  @override
  String get typeTransfer => 'Transfer';

  @override
  String get allTypes => 'All';

  @override
  String get searchNotes => 'Search notes';

  @override
  String get amountLabel => 'Amount';

  @override
  String get amountInvalid => 'Enter a valid amount';

  @override
  String get walletLabel => 'Wallet';

  @override
  String get fromWalletLabel => 'From wallet';

  @override
  String get toWalletLabel => 'To wallet';

  @override
  String get sameWalletError => 'Choose a different wallet';

  @override
  String receivedAmountLabel(String currency) {
    return 'Amount received ($currency)';
  }

  @override
  String get categoryLabel => 'Category';

  @override
  String get noCategory => 'No category';

  @override
  String get newCategory => 'New category';

  @override
  String get categoryNameLabel => 'Category name';

  @override
  String get dateLabel => 'Date';

  @override
  String get noteLabel => 'Note';

  @override
  String get newTransaction => 'New transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get managedByDebtNote => 'This was created by a debt — change it under Debts.';

  @override
  String get conflictReloaded => 'This was changed on another device. The latest version has been loaded.';

  @override
  String get noTransactionsTitle => 'No transactions yet';

  @override
  String get noTransactionsBody => 'Add your first income or expense.';

  @override
  String get noResults => 'Nothing found';

  @override
  String get loadMoreFailed => 'Couldn\'t load. Try again';

  @override
  String transferTo(String name) {
    return '→ $name';
  }

  @override
  String get walletTypeCash => 'Cash';

  @override
  String get walletTypeCard => 'Card';

  @override
  String get walletTypeBank => 'Bank account';

  @override
  String get walletTypeSavings => 'Savings';

  @override
  String get walletTypeOther => 'Other';

  @override
  String get newWallet => 'New wallet';

  @override
  String get editWallet => 'Edit wallet';

  @override
  String get walletNameLabel => 'Name';

  @override
  String get walletTypeLabel => 'Type';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get initialBalanceLabel => 'Starting balance';

  @override
  String get includeInTotalLabel => 'Include in total balance';

  @override
  String get archivedLabel => 'Archived';

  @override
  String get archive => 'Archive';

  @override
  String get walletHasTransactions => 'This wallet has transactions and can\'t be deleted. Archive it instead? History is kept.';

  @override
  String get noWalletsTitle => 'No wallets';

  @override
  String get noWalletsBody => 'Create a wallet for cash, a card or savings.';

  @override
  String get needWalletFirst => 'Create a wallet first';

  @override
  String get budgetAllSpending => 'All spending';

  @override
  String get newBudget => 'New budget';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get monthlyLimitLabel => 'Monthly limit';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String budgetRemaining(String amount) {
    return 'Left: $amount';
  }

  @override
  String budgetOverspent(String amount) {
    return 'Over by $amount';
  }

  @override
  String get noBudgetsTitle => 'No budgets';

  @override
  String get noBudgetsBody => 'Set a monthly limit for a category or for all spending.';

  @override
  String get debtLent => 'I lent';

  @override
  String get debtBorrowed => 'I borrowed';

  @override
  String get debtOpen => 'Open';

  @override
  String get debtPaid => 'Paid';

  @override
  String get newDebt => 'New debt';

  @override
  String get counterpartyLabel => 'Person';

  @override
  String get dueDateLabel => 'Due date';

  @override
  String get optional => 'optional';

  @override
  String get debtWalletHint => 'Pick a wallet to also record the money movement';

  @override
  String get noWallet => 'No wallet';

  @override
  String debtRemaining(String amount) {
    return 'Remaining: $amount';
  }

  @override
  String debtDue(String date) {
    return 'Due $date';
  }

  @override
  String get recordPayment => 'Record payment';

  @override
  String paymentAmountHint(String amount) {
    return 'Up to $amount';
  }

  @override
  String get noDebtsTitle => 'No debts';

  @override
  String get noDebtsBody => 'Keep track of money you lent or borrowed.';

  @override
  String get chooseCategory => 'Choose a category';

  @override
  String get tabDay => 'Day';

  @override
  String get tabWeek => 'Week';

  @override
  String get tabMonth => 'Month';

  @override
  String get newTask => 'New task';

  @override
  String get editTask => 'Edit task';

  @override
  String get taskTitleLabel => 'What needs doing?';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get priorityLabel => 'Priority';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityUrgent => 'Urgent';

  @override
  String get timeLabel => 'Time';

  @override
  String get noTime => 'All day';

  @override
  String get noDate => 'No date';

  @override
  String get clear => 'Clear';

  @override
  String get repeatLabel => 'Repeat';

  @override
  String get repeatNone => 'Does not repeat';

  @override
  String get repeatDaily => 'Daily';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get repeatNeedsDate => 'Pick a date to repeat';

  @override
  String get reminderLabel => 'Reminder';

  @override
  String get reminderNone => 'None';

  @override
  String get reminderAtTime => 'At the time';

  @override
  String get reminder10m => '10 minutes before';

  @override
  String get reminder1h => '1 hour before';

  @override
  String get reminder1d => '1 day before';

  @override
  String get reminderNeedsTime => 'Pick a time to set a reminder';

  @override
  String get reminderFailed => 'Task saved, but the reminder was not set';

  @override
  String get overdueTitle => 'Overdue';

  @override
  String get plannedPayments => 'Planned payments';

  @override
  String get dayEmptyTitle => 'Nothing planned';

  @override
  String get dayEmptyBody => 'Add a task or keep the day free.';

  @override
  String get weekEmpty => 'Nothing planned this week';

  @override
  String get scopeTitle => 'Repeating task';

  @override
  String get scopeEditMessage => 'Apply the change to which tasks?';

  @override
  String get scopeDeleteMessage => 'What should be deleted?';

  @override
  String get scopeSingle => 'Only this one';

  @override
  String get scopeSeries => 'The whole series';

  @override
  String get confirmDeleteTask => 'The task will be deleted.';

  @override
  String get recurringBadge => 'Repeats';

  @override
  String get goalLabel => 'Goal';

  @override
  String get noGoal => 'No goal';

  @override
  String get previousPeriod => 'Previous';

  @override
  String get nextPeriod => 'Next';

  @override
  String tasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tasks', one: '1 task', zero: 'No tasks');
    return '$_temp0';
  }

  @override
  String get goalsTabActive => 'Active';

  @override
  String get goalsTabCompleted => 'Completed';

  @override
  String get goalsTabArchived => 'Archived';

  @override
  String get newGoal => 'New goal';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get goalTitleLabel => 'Goal name';

  @override
  String get goalTypeLabel => 'Type';

  @override
  String get goalTypeFinancial => 'Financial';

  @override
  String get goalTypeHabit => 'Habit';

  @override
  String get goalTypeLearning => 'Learning';

  @override
  String get goalTypeGeneral => 'General';

  @override
  String get progressModeLabel => 'How is progress measured?';

  @override
  String get modeAmount => 'Amount';

  @override
  String get modeMilestones => 'Milestones';

  @override
  String get modeManual => 'Manual';

  @override
  String get targetAmountLabel => 'Target amount';

  @override
  String get savingsWalletLabel => 'Savings wallet';

  @override
  String get savingsWalletHint => '“Add money” transfers into this wallet';

  @override
  String get targetDateLabel => 'Target date';

  @override
  String get colorLabel => 'Colour';

  @override
  String get noGoalsTitle => 'No goals yet';

  @override
  String get noGoalsBody => 'Set a big goal — Kunim breaks it into steps and tracks your pace.';

  @override
  String get noGoalsInTab => 'Nothing here yet';

  @override
  String get paceOnTrack => 'On track';

  @override
  String get paceBehind => 'Behind';

  @override
  String get paceOverdue => 'Overdue';

  @override
  String get targetReached => 'Target reached!';

  @override
  String get contribute => 'Add money';

  @override
  String get contributeTitle => 'Add money to the goal';

  @override
  String get contributeNeedsWallet => 'Link a savings wallet to add money';

  @override
  String get noSourceWallets => 'No other wallet in this currency';

  @override
  String get milestonesTitle => 'Milestones';

  @override
  String get addMilestone => 'Add milestone';

  @override
  String get milestoneHint => 'New milestone';

  @override
  String get noMilestones => 'Break the goal into small steps';

  @override
  String get linkedTasksTitle => 'Tasks';

  @override
  String get noTasksForGoal => 'No tasks linked to this goal';

  @override
  String get markCompleted => 'Mark as completed';

  @override
  String get reactivate => 'Reactivate';

  @override
  String get confirmDeleteGoal => 'The goal will be deleted. Linked tasks and transactions stay, just unlinked.';

  @override
  String get goalCompletedNote => 'Congratulations! Goal completed.';

  @override
  String get moreActions => 'More';

  @override
  String manualProgressLabel(int percent) {
    return 'Done: $percent%';
  }

  @override
  String requiredPerMonth(String amount) {
    return '$amount needed per month';
  }

  @override
  String contributed(String amount) {
    return '$amount added';
  }

  @override
  String amountOfTarget(String current, String target) {
    return '$current / $target';
  }

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days left', one: '1 day left', zero: 'Due today');
    return '$_temp0';
  }

  @override
  String get assistantNewChat => 'New chat';

  @override
  String get assistantHistory => 'Chats';

  @override
  String get assistantInputHint => 'Type a message…';

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantEmptyTitle => 'How can I help?';

  @override
  String get assistantEmptyBody => 'Log an expense, add a task or ask about your balance. Nothing changes until you confirm it.';

  @override
  String get assistantSuggestBalance => 'What\'s my balance?';

  @override
  String get assistantSuggestSpending => 'What did I spend most on this month?';

  @override
  String get assistantSuggestTask => 'Remind me to see the doctor tomorrow at 10';

  @override
  String get assistantThinking => 'Thinking…';

  @override
  String assistantUsage(int used, int limit) {
    return 'Today $used/$limit';
  }

  @override
  String get assistantLimitReached => 'You\'ve used today\'s AI messages. Continue tomorrow or upgrade your plan.';

  @override
  String get assistantUnavailable => 'The assistant couldn\'t answer right now. Your message is kept — send it again.';

  @override
  String get assistantNoHistory => 'No chats yet';

  @override
  String get assistantUntitled => 'Untitled chat';

  @override
  String get assistantDeleteTitle => 'Delete this chat?';

  @override
  String get assistantDeleteBody => 'The chat is removed from history. Confirmed actions stay.';

  @override
  String get actionConfirm => 'Confirm';

  @override
  String get actionReject => 'Decline';

  @override
  String get actionEditTitle => 'Edit proposal';

  @override
  String get actionExecuted => 'Done';

  @override
  String get actionRejected => 'Declined';

  @override
  String get actionExpired => 'Expired';

  @override
  String get actionFailed => 'Failed';

  @override
  String get actionToolTransaction => 'Transaction';

  @override
  String get actionToolTask => 'New task';

  @override
  String get actionToolCompleteTask => 'Complete task';

  @override
  String get actionToolContribute => 'Goal contribution';

  @override
  String get actionToolOther => 'Action';

  @override
  String get actionNeedsConfirm => 'Waiting for your confirmation';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get notificationsEmptyBody => 'Reminders, budget alerts and payment days will appear here.';

  @override
  String notificationsUnread(int count) {
    return '$count unread';
  }

  @override
  String get notificationsEnabledLabel => 'Push notifications';

  @override
  String get notificationsEnabledHint => 'History keeps them even when off';

  @override
  String get quietHoursLabel => 'Quiet hours';

  @override
  String get quietHoursOff => 'Off';

  @override
  String quietHoursRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get quietHoursHint => 'No pushes during this time';

  @override
  String get quietHoursFrom => 'Starts';

  @override
  String get quietHoursTo => 'Ends';

  @override
  String get quietHoursClear => 'Remove';

  @override
  String get savedOffline => 'No connection — saved, will sync when you\'re back online';

  @override
  String get syncTitle => 'Sync';

  @override
  String syncPending(int count) {
    return 'Waiting to sync: $count';
  }

  @override
  String get syncAllSynced => 'Everything is synced';

  @override
  String syncLastSynced(String time) {
    return 'Last synced: $time';
  }

  @override
  String get syncOffline => 'Can\'t reach the server. Changes are kept on this device.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncConflictsTitle => 'Needs your decision';

  @override
  String get syncConflictChanged => 'This record was also changed on another device';

  @override
  String get syncConflictDeleted => 'This record was deleted on another device';

  @override
  String get syncConflictRejected => 'The server didn\'t accept this change';

  @override
  String get syncMine => 'My version';

  @override
  String get syncServer => 'On the server';

  @override
  String get syncKeepServer => 'Keep server\'s';

  @override
  String get syncKeepMine => 'Keep mine';

  @override
  String get syncDiscard => 'Discard';

  @override
  String get syncEntityTransactions => 'Transaction';

  @override
  String get syncEntityTasks => 'Task';

  @override
  String get syncEntityGoals => 'Goal';

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsEmptyTitle => 'Add your first habit';

  @override
  String get habitsEmptyBody => 'A small step every day adds up. Check in and watch your streak grow.';

  @override
  String get habitsUpgrade => 'Habits are part of Plus and Pro. You can still view and delete your existing ones.';

  @override
  String get habitsArchived => 'Archive';

  @override
  String get habitNew => 'New habit';

  @override
  String get habitEdit => 'Edit habit';

  @override
  String get habitName => 'Name';

  @override
  String get habitDaily => 'Every day';

  @override
  String get habitWeekly => 'On chosen days';

  @override
  String get habitWeekdaysRequired => 'Pick at least one day';

  @override
  String get habitTarget => 'Times per day';

  @override
  String get habitReminder => 'Reminder';

  @override
  String get habitNoReminder => 'None';

  @override
  String get habitAppearance => 'Icon and color';

  @override
  String habitStreakDays(int count) {
    return '$count d';
  }

  @override
  String get habitCurrentStreak => 'Current streak';

  @override
  String get habitLongestStreak => 'Longest';

  @override
  String get habitCompletion => 'Last 30 days';

  @override
  String habitProgress(int count, int target) {
    return '$count/$target';
  }

  @override
  String get habitNotToday => 'Not planned today';

  @override
  String get habitHistory => 'Last 5 weeks';

  @override
  String get habitArchive => 'Archive';

  @override
  String get habitUnarchive => 'Restore';

  @override
  String get habitDeleteConfirm => 'The habit and all its check-ins will be deleted.';

  @override
  String get habitMarkDone => 'Mark as done';

  @override
  String habitsToday(int done, int total) {
    return 'Today $done/$total';
  }

  @override
  String get memoryTitle => 'Memory';

  @override
  String get memorySearchHint => 'Search notes';

  @override
  String get memoryEmptyTitle => 'No notes yet';

  @override
  String get memoryEmptyBody => 'Save thoughts, links and important things — search or AI will find them later.';

  @override
  String get memoryUpgrade => 'Memory is on the Pro plan. You can still view, search and delete your old notes.';

  @override
  String get memoryNoResults => 'Nothing found';

  @override
  String get memoryNew => 'New note';

  @override
  String get memoryAll => 'All';

  @override
  String get noteTitleLabel => 'Title';

  @override
  String get noteContentLabel => 'Text';

  @override
  String get noteUrlLabel => 'Link';

  @override
  String get noteTagsLabel => 'Add tag';

  @override
  String get noteTagAdd => 'Add';

  @override
  String get noteTypeText => 'Note';

  @override
  String get noteTypeLink => 'Link';

  @override
  String get notePin => 'Pin';

  @override
  String get noteUnpin => 'Unpin';

  @override
  String get notePinned => 'Pinned';

  @override
  String get noteEmptyError => 'Enter a title or text';

  @override
  String get noteUrlInvalid => 'Enter a valid link (https://…)';

  @override
  String get noteDeleteTitle => 'Delete note?';

  @override
  String get noteDeleteBody => 'The note will disappear from the list and search.';

  @override
  String get accountMenu => 'Account & plan';

  @override
  String get accountTitle => 'Account';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileCurrency => 'Main currency';

  @override
  String get profileTimezone => 'Time zone';

  @override
  String get profileSaved => 'Saved';

  @override
  String get passwordChange => 'Change password';

  @override
  String get passwordCurrent => 'Current password';

  @override
  String get passwordNew => 'New password';

  @override
  String get passwordChanged => 'Password changed. Other devices were signed out.';

  @override
  String get sessionsTitle => 'Active devices';

  @override
  String get sessionsCurrent => 'This device';

  @override
  String get sessionsRevoke => 'Sign out';

  @override
  String get sessionsRevokeTitle => 'Sign this device out?';

  @override
  String sessionsRevokeBody(String name) {
    return '$name will have to sign in again.';
  }

  @override
  String sessionsLastSeen(String date) {
    return 'Last active: $date';
  }

  @override
  String get sessionsUnknownDevice => 'Unknown device';

  @override
  String get planTitle => 'Plan';

  @override
  String get plansTitle => 'Plans';

  @override
  String get planCurrent => 'Current plan';

  @override
  String get planChoose => 'Choose';

  @override
  String planPerMonth(String price) {
    return '$price / month';
  }

  @override
  String get planFree => 'Free';

  @override
  String get planUnlimited => 'unlimited';

  @override
  String get planFeatureHabits => 'Habits & streaks';

  @override
  String get planFeatureMemory => 'Memory: notes & AI search';

  @override
  String get planFeatureVoice => 'Voice assistant';

  @override
  String get planFeatureAnalytics => 'Advanced analytics';

  @override
  String planLimitGoals(String count) {
    return 'Active goals: $count';
  }

  @override
  String planLimitAi(String count) {
    return 'AI messages: $count a day';
  }

  @override
  String planLimitAnalytics(String count) {
    return 'Analytics history: $count months';
  }

  @override
  String get planSeePlans => 'See plans';

  @override
  String get exportTitle => 'Download my data';

  @override
  String get exportBody => 'All your data in a ZIP archive (JSON + CSV). The link works for 24 hours.';

  @override
  String get exportStart => 'Prepare archive';

  @override
  String get exportPreparing => 'Preparing…';

  @override
  String get exportDownload => 'Download';

  @override
  String get exportFailed => 'Couldn\'t prepare the archive. Please try again.';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountBody =>
      'Your account and all data will be erased after 30 days. You can cancel until then. Other devices will be signed out.';

  @override
  String deletionPending(String date) {
    return 'Your account will be erased on $date.';
  }

  @override
  String get deletionRestore => 'Cancel deletion';

  @override
  String get deletionRestored => 'Account restored';

  @override
  String get recurringTitle => 'Recurring payments';

  @override
  String get recurringNew => 'New recurring payment';

  @override
  String get recurringEdit => 'Recurring payment';

  @override
  String get recurringEmptyTitle => 'No recurring payments';

  @override
  String get recurringEmptyBody => 'Internet, rent, salary — enter once and Kunim records it or reminds you.';

  @override
  String get recurringFrequency => 'Repeats';

  @override
  String get recurringDaily => 'Daily';

  @override
  String get recurringWeekly => 'Weekly';

  @override
  String get recurringMonthly => 'Monthly';

  @override
  String get recurringYearly => 'Yearly';

  @override
  String get recurringStarts => 'First payment date';

  @override
  String get recurringEnds => 'End date';

  @override
  String get recurringNoEnd => 'No end';

  @override
  String get recurringAuto => 'Record automatically';

  @override
  String get recurringAutoHint => 'When off, you only get a reminder';

  @override
  String recurringNext(String date) {
    return 'Next: $date';
  }

  @override
  String get recurringPaused => 'Paused';

  @override
  String get recurringPause => 'Pause';

  @override
  String get recurringResume => 'Resume';

  @override
  String get recurringDeleteBody => 'Transactions already recorded stay.';

  @override
  String get habitsOfflineCopy => 'Offline: last saved state. Check-ins are sent when you\'re back online.';

  @override
  String get syncEntityHabitLogs => 'Habit check-in';

  @override
  String get assistantUsingTools => 'Checking your data…';

  @override
  String get assistantConnectionLost => 'Connection lost. The chat was reloaded from the server.';

  @override
  String get noteNewText => 'Text or link';

  @override
  String get noteNewDocument => 'Document or photo';

  @override
  String get noteNewVoice => 'Voice note';

  @override
  String get noteTypeVoice => 'Voice note';

  @override
  String get noteTypeDocument => 'Document';

  @override
  String get noteUploading => 'Uploading…';

  @override
  String get noteFileOpen => 'Open';

  @override
  String get noteFilePlay => 'Listen';

  @override
  String noteFileTooBig(String limit) {
    return 'The file must be at most $limit';
  }

  @override
  String get voiceRecording => 'Recording';

  @override
  String get voiceSave => 'Stop and save';

  @override
  String get voiceMicDenied => 'No microphone access. Allow it in your phone settings.';

  @override
  String get voiceEmpty => 'The recording is empty. Please try again.';

  @override
  String get assistantListening => 'Speak now…';

  @override
  String get assistantVoiceStart => 'Dictate';

  @override
  String get assistantVoiceStop => 'Stop';

  @override
  String get assistantVoiceUpgrade => 'The voice assistant is part of the Pro plan.';

  @override
  String get assistantVoiceUnavailable => 'Speech recognition is not available on this device.';

  @override
  String get assistantVoiceLanguageMissing => 'Speech recognition for this language is not installed — the device language is used.';

  @override
  String get assistantSpeak => 'Read aloud';

  @override
  String get assistantSpeakStop => 'Stop reading';

  @override
  String get assistantSpeakLanguageMissing => 'No voice for this language is installed — the reply is read with the device voice.';
}
