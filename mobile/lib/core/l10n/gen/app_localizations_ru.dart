// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Kunim';

  @override
  String get appTagline => 'Ваша жизнь. В одном месте.';

  @override
  String get navHome => 'Главная';

  @override
  String get navMoney => 'Деньги';

  @override
  String get navPlanner => 'План';

  @override
  String get navGoals => 'Цели';

  @override
  String get quickAdd => 'Быстро добавить';

  @override
  String get quickAddTransaction => 'Доход или расход';

  @override
  String get quickAddTask => 'Задача';

  @override
  String get quickAddGoal => 'Цель';

  @override
  String get comingSoon => 'Скоро';

  @override
  String get loginTitle => 'С возвращением';

  @override
  String get loginSubtitle => 'Войдите в аккаунт';

  @override
  String get identifierLabel => 'Email или телефон';

  @override
  String get identifierHint => 'you@example.com или +998 90 123 45 67';

  @override
  String get passwordLabel => 'Пароль';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get loginButton => 'Войти';

  @override
  String get logout => 'Выйти';

  @override
  String get fieldRequired => 'Заполните это поле';

  @override
  String get errorNetwork => 'Нет соединения с интернетом. Проверьте подключение и попробуйте снова.';

  @override
  String get errorServer => 'На сервере произошла ошибка. Попробуйте чуть позже.';

  @override
  String get errorUnknown => 'Произошла непредвиденная ошибка.';

  @override
  String get errorSessionExpired => 'Сессия истекла. Войдите снова.';

  @override
  String get retry => 'Повторить';

  @override
  String get offlineBanner => 'Офлайн · изменения сохраняются';

  @override
  String greetingMorning(String name) {
    return 'Доброе утро, $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'Добрый день, $name';
  }

  @override
  String greetingEvening(String name) {
    return 'Добрый вечер, $name';
  }

  @override
  String get totalBalance => 'Общий баланс';

  @override
  String walletsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кошельков',
      few: '$count кошелька',
      one: '$count кошелёк',
      zero: 'Нет кошельков',
    );
    return '$_temp0';
  }

  @override
  String get homeSoonTitle => 'Дашборд в разработке';

  @override
  String get homeSoonBody => 'Здесь появятся задачи на сегодня, расходы за месяц и ваши цели.';

  @override
  String get moneyEmptyTitle => 'Раздел «Деньги»';

  @override
  String get moneyEmptyBody => 'Здесь будут кошельки, операции и бюджеты.';

  @override
  String get plannerEmptyTitle => 'План';

  @override
  String get plannerEmptyBody => 'Здесь будут план на день и неделю, календарь и напоминания.';

  @override
  String get goalsEmptyTitle => 'Цели';

  @override
  String get goalsEmptyBody => 'Здесь будут ваши цели и прогресс.';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get themeLabel => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get languageLabel => 'Язык';

  @override
  String get galleryTitle => 'Компоненты';

  @override
  String get aiAssistant => 'AI-помощник';

  @override
  String get onboardingMoneyTitle => 'Деньги под контролем';

  @override
  String get onboardingMoneyBody => 'Доходы, расходы, долги и бюджет — всё в одном месте и с точным учётом.';

  @override
  String get onboardingPlanTitle => 'Планируйте свой день';

  @override
  String get onboardingPlanBody => 'Задачи, повторяющиеся дела и напоминания — вовремя.';

  @override
  String get onboardingGoalsTitle => 'Достигайте целей';

  @override
  String get onboardingGoalsBody => 'Разбейте большую цель на этапы — AI-помощник подскажет на каждом шаге.';

  @override
  String get onboardingStart => 'Начать';

  @override
  String get onboardingHaveAccount => 'У меня есть аккаунт';

  @override
  String get next => 'Далее';

  @override
  String get skip => 'Пропустить';

  @override
  String get forgotPasswordLink => 'Забыли пароль?';

  @override
  String get noAccountPrompt => 'Нет аккаунта?';

  @override
  String get registerLink => 'Зарегистрироваться';

  @override
  String get haveAccountPrompt => 'Уже есть аккаунт?';

  @override
  String get registerTitle => 'Создание аккаунта';

  @override
  String get registerSubtitle => 'Начните за несколько секунд';

  @override
  String get nameLabel => 'Ваше имя';

  @override
  String get passwordRulesHint => 'Минимум 8 символов, буквы и цифры';

  @override
  String get passwordTooWeak => 'Минимум 8 символов: буквы и цифры';

  @override
  String get identifierInvalid => 'Введите корректный email или телефон с +998';

  @override
  String get nameTooShort => 'Имя — минимум 2 буквы';

  @override
  String get registerButton => 'Продолжить';

  @override
  String get termsNote => 'Продолжая, вы соглашаетесь с условиями использования и политикой конфиденциальности.';

  @override
  String get otpTitle => 'Введите код';

  @override
  String otpSentEmail(String target) {
    return 'Мы отправили 6-значный код на $target';
  }

  @override
  String otpSentSms(String target) {
    return 'Мы отправили SMS с 6-значным кодом на $target';
  }

  @override
  String otpResendIn(int seconds) {
    return 'Отправить снова через $seconds с';
  }

  @override
  String get otpResend => 'Отправить код снова';

  @override
  String get otpResent => 'Новый код отправлен';

  @override
  String get otpVerify => 'Подтвердить';

  @override
  String get otpCodeLabel => 'Код подтверждения';

  @override
  String get otpCodeInvalid => 'Введите 6-значный код';

  @override
  String get otpWrongAccount => 'Указать другие данные';

  @override
  String get forgotTitle => 'Восстановление пароля';

  @override
  String get forgotSubtitle => 'Укажите email или телефон — мы отправим код подтверждения.';

  @override
  String get sendCode => 'Отправить код';

  @override
  String get resetTitle => 'Новый пароль';

  @override
  String resetSubtitle(String target) {
    return 'Введите код, отправленный на $target, и новый пароль';
  }

  @override
  String get newPasswordLabel => 'Новый пароль';

  @override
  String get resetButton => 'Сохранить пароль';

  @override
  String get resetDone => 'Пароль обновлён. Войдите с новым паролем.';

  @override
  String get back => 'Назад';

  @override
  String get monthSummaryTitle => 'Этот месяц';

  @override
  String get incomeLabel => 'Доход';

  @override
  String get expenseLabel => 'Расход';

  @override
  String get netLabel => 'Итого';

  @override
  String expenseLessThanLastMonth(String percent) {
    return 'На $percent меньше, чем за тот же период прошлого месяца';
  }

  @override
  String expenseMoreThanLastMonth(String percent) {
    return 'На $percent больше, чем за тот же период прошлого месяца';
  }

  @override
  String get expenseSameAsLastMonth => 'Как в прошлом месяце';

  @override
  String get todayTasksTitle => 'Задачи на сегодня';

  @override
  String tasksProgress(int done, int total) {
    return 'Выполнено $done из $total';
  }

  @override
  String overdueTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count просрочено',
      few: '$count просрочены',
      one: '$count просрочена',
    );
    return '$_temp0';
  }

  @override
  String get noTasksToday => 'На сегодня задач нет. Отдохните или добавьте новую.';

  @override
  String get openPlanner => 'Открыть план';

  @override
  String get upcomingPaymentsTitle => 'Ближайшие платежи';

  @override
  String get noUpcomingPayments => 'В ближайшие 7 дней платежей нет.';

  @override
  String get today => 'Сегодня';

  @override
  String get tomorrow => 'Завтра';

  @override
  String get debtPayment => 'Долг';

  @override
  String get goalsTitle => 'Цели';

  @override
  String get noActiveGoals => 'Активных целей нет. Добавьте первую.';

  @override
  String goalDue(String date) {
    return 'Срок: $date';
  }

  @override
  String get insightsTitle => 'Подсказки';

  @override
  String get customizeDashboard => 'Настроить главный экран';

  @override
  String get customizeHint => 'Перетащите, чтобы изменить порядок; отключите лишнее.';

  @override
  String get save => 'Сохранить';

  @override
  String get saved => 'Сохранено';

  @override
  String get widgetBalance => 'Общий баланс';

  @override
  String get widgetMonthSummary => 'Итоги месяца';

  @override
  String get widgetTodayTasks => 'Задачи на сегодня';

  @override
  String get widgetUpcomingPayments => 'Ближайшие платежи';

  @override
  String get widgetGoals => 'Цели';

  @override
  String get widgetHabits => 'Привычки';

  @override
  String get widgetInsights => 'Подсказки';

  @override
  String get nothingToShow => 'Все блоки отключены. Включите их в настройках.';

  @override
  String get taskUpdateFailed => 'Не удалось обновить задачу';

  @override
  String get tabTransactions => 'Операции';

  @override
  String get tabWallets => 'Кошельки';

  @override
  String get tabBudgets => 'Бюджет';

  @override
  String get tabDebts => 'Долги';

  @override
  String get add => 'Добавить';

  @override
  String get edit => 'Изменить';

  @override
  String get delete => 'Удалить';

  @override
  String get cancel => 'Отмена';

  @override
  String get confirmDeleteTitle => 'Удалить?';

  @override
  String get confirmDeleteTransaction => 'Операция будет удалена, баланс кошелька пересчитается.';

  @override
  String get deleted => 'Удалено';

  @override
  String get typeExpense => 'Расход';

  @override
  String get typeIncome => 'Доход';

  @override
  String get typeTransfer => 'Перевод';

  @override
  String get allTypes => 'Все';

  @override
  String get searchNotes => 'Поиск по заметке';

  @override
  String get amountLabel => 'Сумма';

  @override
  String get amountInvalid => 'Введите корректную сумму';

  @override
  String get walletLabel => 'Кошелёк';

  @override
  String get fromWalletLabel => 'Откуда';

  @override
  String get toWalletLabel => 'Куда';

  @override
  String get sameWalletError => 'Выберите другой кошелёк';

  @override
  String receivedAmountLabel(String currency) {
    return 'Сумма зачисления ($currency)';
  }

  @override
  String get categoryLabel => 'Категория';

  @override
  String get noCategory => 'Без категории';

  @override
  String get newCategory => 'Новая категория';

  @override
  String get categoryNameLabel => 'Название категории';

  @override
  String get dateLabel => 'Дата';

  @override
  String get noteLabel => 'Заметка';

  @override
  String get newTransaction => 'Новая операция';

  @override
  String get editTransaction => 'Изменить операцию';

  @override
  String get managedByDebtNote => 'Операция создана долгом — изменяйте её в разделе «Долги».';

  @override
  String get conflictReloaded => 'Данные изменились на другом устройстве. Загружена новая версия.';

  @override
  String get noTransactionsTitle => 'Операций пока нет';

  @override
  String get noTransactionsBody => 'Добавьте первый доход или расход.';

  @override
  String get noResults => 'Ничего не найдено';

  @override
  String get loadMoreFailed => 'Не удалось загрузить. Повторить';

  @override
  String transferTo(String name) {
    return '→ $name';
  }

  @override
  String get walletTypeCash => 'Наличные';

  @override
  String get walletTypeCard => 'Карта';

  @override
  String get walletTypeBank => 'Банковский счёт';

  @override
  String get walletTypeSavings => 'Накопления';

  @override
  String get walletTypeOther => 'Другое';

  @override
  String get newWallet => 'Новый кошелёк';

  @override
  String get editWallet => 'Изменить кошелёк';

  @override
  String get walletNameLabel => 'Название';

  @override
  String get walletTypeLabel => 'Тип';

  @override
  String get currencyLabel => 'Валюта';

  @override
  String get initialBalanceLabel => 'Начальный баланс';

  @override
  String get includeInTotalLabel => 'Учитывать в общем балансе';

  @override
  String get archivedLabel => 'В архиве';

  @override
  String get archive => 'Архивировать';

  @override
  String get walletHasTransactions => 'В кошельке есть операции, его нельзя удалить. Архивировать? История сохранится.';

  @override
  String get noWalletsTitle => 'Кошельков нет';

  @override
  String get noWalletsBody => 'Создайте кошелёк для наличных, карты или накоплений.';

  @override
  String get needWalletFirst => 'Сначала создайте кошелёк';

  @override
  String get budgetAllSpending => 'Все расходы';

  @override
  String get newBudget => 'Новый бюджет';

  @override
  String get editBudget => 'Изменить бюджет';

  @override
  String get monthlyLimitLabel => 'Месячный лимит';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent из $limit';
  }

  @override
  String budgetRemaining(String amount) {
    return 'Осталось: $amount';
  }

  @override
  String budgetOverspent(String amount) {
    return 'Перерасход: $amount';
  }

  @override
  String get noBudgetsTitle => 'Бюджетов нет';

  @override
  String get noBudgetsBody => 'Задайте месячный лимит на категорию или на все расходы.';

  @override
  String get debtLent => 'Я дал в долг';

  @override
  String get debtBorrowed => 'Я взял в долг';

  @override
  String get debtOpen => 'Открытые';

  @override
  String get debtPaid => 'Закрытые';

  @override
  String get newDebt => 'Новый долг';

  @override
  String get counterpartyLabel => 'С кем';

  @override
  String get dueDateLabel => 'Срок возврата';

  @override
  String get optional => 'необязательно';

  @override
  String get debtWalletHint => 'Если выбрать кошелёк, движение денег тоже запишется';

  @override
  String get noWallet => 'Без кошелька';

  @override
  String debtRemaining(String amount) {
    return 'Осталось: $amount';
  }

  @override
  String debtDue(String date) {
    return 'Срок: $date';
  }

  @override
  String get recordPayment => 'Добавить платёж';

  @override
  String paymentAmountHint(String amount) {
    return 'Не больше $amount';
  }

  @override
  String get noDebtsTitle => 'Долгов нет';

  @override
  String get noDebtsBody => 'Записывайте, кому вы дали в долг и у кого взяли.';

  @override
  String get chooseCategory => 'Выберите категорию';

  @override
  String get tabDay => 'День';

  @override
  String get tabWeek => 'Неделя';

  @override
  String get tabMonth => 'Месяц';

  @override
  String get newTask => 'Новая задача';

  @override
  String get editTask => 'Редактировать задачу';

  @override
  String get taskTitleLabel => 'Что нужно сделать?';

  @override
  String get descriptionLabel => 'Описание';

  @override
  String get priorityLabel => 'Приоритет';

  @override
  String get priorityLow => 'Низкий';

  @override
  String get priorityMedium => 'Средний';

  @override
  String get priorityHigh => 'Высокий';

  @override
  String get priorityUrgent => 'Срочно';

  @override
  String get timeLabel => 'Время';

  @override
  String get noTime => 'Весь день';

  @override
  String get noDate => 'Без даты';

  @override
  String get clear => 'Очистить';

  @override
  String get repeatLabel => 'Повтор';

  @override
  String get repeatNone => 'Не повторять';

  @override
  String get repeatDaily => 'Каждый день';

  @override
  String get repeatWeekly => 'Каждую неделю';

  @override
  String get repeatMonthly => 'Каждый месяц';

  @override
  String get repeatNeedsDate => 'Для повтора выберите дату';

  @override
  String get reminderLabel => 'Напоминание';

  @override
  String get reminderNone => 'Нет';

  @override
  String get reminderAtTime => 'В момент начала';

  @override
  String get reminder10m => 'За 10 минут';

  @override
  String get reminder1h => 'За 1 час';

  @override
  String get reminder1d => 'За 1 день';

  @override
  String get reminderNeedsTime => 'Для напоминания выберите время';

  @override
  String get reminderFailed => 'Задача сохранена, но напоминание не установлено';

  @override
  String get overdueTitle => 'Просрочено';

  @override
  String get plannedPayments => 'Плановые платежи';

  @override
  String get dayEmptyTitle => 'На этот день задач нет';

  @override
  String get dayEmptyBody => 'Добавьте задачу или оставьте день свободным.';

  @override
  String get weekEmpty => 'На эту неделю ничего не запланировано';

  @override
  String get scopeTitle => 'Повторяющаяся задача';

  @override
  String get scopeEditMessage => 'К каким задачам применить изменения?';

  @override
  String get scopeDeleteMessage => 'Что удалить?';

  @override
  String get scopeSingle => 'Только эту';

  @override
  String get scopeSeries => 'Всю серию';

  @override
  String get confirmDeleteTask => 'Задача будет удалена.';

  @override
  String get recurringBadge => 'Повторяется';

  @override
  String get goalLabel => 'Цель';

  @override
  String get noGoal => 'Без цели';

  @override
  String get previousPeriod => 'Назад';

  @override
  String get nextPeriod => 'Вперёд';

  @override
  String tasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count задач',
      few: '$count задачи',
      one: '$count задача',
      zero: 'Нет задач',
    );
    return '$_temp0';
  }

  @override
  String get goalsTabActive => 'Активные';

  @override
  String get goalsTabCompleted => 'Завершённые';

  @override
  String get goalsTabArchived => 'Архив';

  @override
  String get newGoal => 'Новая цель';

  @override
  String get editGoal => 'Редактировать цель';

  @override
  String get goalTitleLabel => 'Название цели';

  @override
  String get goalTypeLabel => 'Тип';

  @override
  String get goalTypeFinancial => 'Финансовая';

  @override
  String get goalTypeHabit => 'Привычка';

  @override
  String get goalTypeLearning => 'Обучение';

  @override
  String get goalTypeGeneral => 'Общая';

  @override
  String get progressModeLabel => 'Как измерять прогресс?';

  @override
  String get modeAmount => 'Сумма';

  @override
  String get modeMilestones => 'Этапы';

  @override
  String get modeManual => 'Вручную';

  @override
  String get targetAmountLabel => 'Целевая сумма';

  @override
  String get savingsWalletLabel => 'Кошелёк накоплений';

  @override
  String get savingsWalletHint => '«Пополнить» переводит деньги в этот кошелёк';

  @override
  String get targetDateLabel => 'Срок';

  @override
  String get colorLabel => 'Цвет';

  @override
  String get noGoalsTitle => 'Целей пока нет';

  @override
  String get noGoalsBody => 'Поставьте большую цель — Kunim разобьёт её на этапы и проследит за темпом.';

  @override
  String get noGoalsInTab => 'Здесь пока пусто';

  @override
  String get paceOnTrack => 'По плану';

  @override
  String get paceBehind => 'Отстаёт';

  @override
  String get paceOverdue => 'Срок прошёл';

  @override
  String get targetReached => 'Цель достигнута!';

  @override
  String get contribute => 'Пополнить';

  @override
  String get contributeTitle => 'Пополнить цель';

  @override
  String get contributeNeedsWallet => 'Чтобы пополнять цель, привяжите кошелёк накоплений';

  @override
  String get noSourceWallets => 'Нет других кошельков в этой валюте';

  @override
  String get milestonesTitle => 'Этапы';

  @override
  String get addMilestone => 'Добавить этап';

  @override
  String get milestoneHint => 'Новый этап';

  @override
  String get noMilestones => 'Разбейте цель на небольшие шаги';

  @override
  String get linkedTasksTitle => 'Задачи';

  @override
  String get noTasksForGoal => 'К этой цели не привязано задач';

  @override
  String get markCompleted => 'Отметить завершённой';

  @override
  String get reactivate => 'Сделать активной';

  @override
  String get confirmDeleteGoal => 'Цель будет удалена. Связанные задачи и операции останутся, но будут отвязаны.';

  @override
  String get goalCompletedNote => 'Поздравляем! Цель завершена.';

  @override
  String get moreActions => 'Ещё';

  @override
  String manualProgressLabel(int percent) {
    return 'Выполнено: $percent%';
  }

  @override
  String requiredPerMonth(String amount) {
    return 'Нужно $amount в месяц';
  }

  @override
  String contributed(String amount) {
    return 'Добавлено $amount';
  }

  @override
  String amountOfTarget(String current, String target) {
    return '$current / $target';
  }

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Осталось $count дней',
      few: 'Осталось $count дня',
      one: 'Остался $count день',
      zero: 'Срок сегодня',
    );
    return '$_temp0';
  }

  @override
  String get assistantNewChat => 'Новый чат';

  @override
  String get assistantHistory => 'Чаты';

  @override
  String get assistantInputHint => 'Напишите сообщение…';

  @override
  String get assistantSend => 'Отправить';

  @override
  String get assistantEmptyTitle => 'С чего начнём?';

  @override
  String get assistantEmptyBody => 'Запишите расход, добавьте задачу или спросите баланс. Ничего не изменится без вашего подтверждения.';

  @override
  String get assistantSuggestBalance => 'Какой у меня баланс?';

  @override
  String get assistantSuggestSpending => 'На что я больше всего потратил в этом месяце?';

  @override
  String get assistantSuggestTask => 'Напомни завтра в 10 сходить к врачу';

  @override
  String get assistantThinking => 'Думаю…';

  @override
  String assistantUsage(int used, int limit) {
    return 'Сегодня $used/$limit';
  }

  @override
  String get assistantLimitReached => 'Дневной лимит сообщений AI исчерпан. Продолжите завтра или повысьте тариф.';

  @override
  String get assistantUnavailable => 'AI сейчас не ответил. Ваше сообщение сохранено — отправьте снова.';

  @override
  String get assistantNoHistory => 'Чатов пока нет';

  @override
  String get assistantUntitled => 'Без названия';

  @override
  String get assistantDeleteTitle => 'Удалить чат?';

  @override
  String get assistantDeleteBody => 'Чат исчезнет из истории. Подтверждённые действия останутся.';

  @override
  String get actionConfirm => 'Подтвердить';

  @override
  String get actionReject => 'Отклонить';

  @override
  String get actionEditTitle => 'Изменить предложение';

  @override
  String get actionExecuted => 'Выполнено';

  @override
  String get actionRejected => 'Отклонено';

  @override
  String get actionExpired => 'Срок истёк';

  @override
  String get actionFailed => 'Не выполнено';

  @override
  String get actionToolTransaction => 'Операция';

  @override
  String get actionToolTask => 'Новая задача';

  @override
  String get actionToolCompleteTask => 'Завершить задачу';

  @override
  String get actionToolContribute => 'Вклад в цель';

  @override
  String get actionToolOther => 'Действие';

  @override
  String get actionNeedsConfirm => 'Ждёт вашего подтверждения';

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String get notificationsMarkAllRead => 'Отметить все как прочитанные';

  @override
  String get notificationsEmptyTitle => 'Уведомлений пока нет';

  @override
  String get notificationsEmptyBody => 'Здесь появятся напоминания, предупреждения бюджета и дни платежей.';

  @override
  String notificationsUnread(int count) {
    return 'Непрочитанных: $count';
  }

  @override
  String get notificationsEnabledLabel => 'Push-уведомления';

  @override
  String get notificationsEnabledHint => 'Даже выключенные — остаются в истории';

  @override
  String get quietHoursLabel => 'Тихие часы';

  @override
  String get quietHoursOff => 'Выключены';

  @override
  String quietHoursRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get quietHoursHint => 'В это время push не приходят';

  @override
  String get quietHoursFrom => 'Начало';

  @override
  String get quietHoursTo => 'Конец';

  @override
  String get quietHoursClear => 'Убрать';

  @override
  String get savedOffline => 'Нет сети — сохранено, отправим при подключении';

  @override
  String get syncTitle => 'Синхронизация';

  @override
  String syncPending(int count) {
    return 'Ожидают отправки: $count';
  }

  @override
  String get syncAllSynced => 'Всё синхронизировано';

  @override
  String syncLastSynced(String time) {
    return 'Последняя синхронизация: $time';
  }

  @override
  String get syncOffline => 'Нет связи с сервером. Изменения сохраняются на устройстве.';

  @override
  String get syncNow => 'Синхронизировать';

  @override
  String get syncConflictsTitle => 'Требуют решения';

  @override
  String get syncConflictChanged => 'Запись изменили и на другом устройстве';

  @override
  String get syncConflictDeleted => 'Запись удалили на другом устройстве';

  @override
  String get syncConflictRejected => 'Сервер не принял это изменение';

  @override
  String get syncMine => 'Моя версия';

  @override
  String get syncServer => 'На сервере';

  @override
  String get syncKeepServer => 'Оставить серверную';

  @override
  String get syncKeepMine => 'Оставить мою';

  @override
  String get syncDiscard => 'Отменить';

  @override
  String get syncEntityTransactions => 'Транзакция';

  @override
  String get syncEntityTasks => 'Задача';

  @override
  String get syncEntityGoals => 'Цель';

  @override
  String get habitsTitle => 'Привычки';

  @override
  String get habitsEmptyTitle => 'Добавьте первую привычку';

  @override
  String get habitsEmptyBody => 'Маленький шаг каждый день — большой результат. Отмечайте, и серия будет расти.';

  @override
  String get habitsUpgrade => 'Привычки доступны в тарифах Plus и Pro. Старые привычки можно смотреть и удалять.';

  @override
  String get habitsArchived => 'Архив';

  @override
  String get habitNew => 'Новая привычка';

  @override
  String get habitEdit => 'Изменить привычку';

  @override
  String get habitName => 'Название';

  @override
  String get habitDaily => 'Каждый день';

  @override
  String get habitWeekly => 'По дням недели';

  @override
  String get habitWeekdaysRequired => 'Выберите хотя бы один день';

  @override
  String get habitTarget => 'Сколько раз в день';

  @override
  String get habitReminder => 'Напоминание';

  @override
  String get habitNoReminder => 'Нет';

  @override
  String get habitAppearance => 'Значок и цвет';

  @override
  String habitStreakDays(int count) {
    return '$count дн.';
  }

  @override
  String get habitCurrentStreak => 'Текущая серия';

  @override
  String get habitLongestStreak => 'Рекорд';

  @override
  String get habitCompletion => 'За 30 дней';

  @override
  String habitProgress(int count, int target) {
    return '$count/$target';
  }

  @override
  String get habitNotToday => 'Сегодня не запланировано';

  @override
  String get habitHistory => 'Последние 5 недель';

  @override
  String get habitArchive => 'В архив';

  @override
  String get habitUnarchive => 'Вернуть из архива';

  @override
  String get habitDeleteConfirm => 'Привычка и все отметки будут удалены.';

  @override
  String get habitMarkDone => 'Отметить выполнение';

  @override
  String habitsToday(int done, int total) {
    return 'Сегодня $done/$total';
  }

  @override
  String get memoryTitle => 'Память';

  @override
  String get memorySearchHint => 'Поиск по заметкам';

  @override
  String get memoryEmptyTitle => 'Заметок пока нет';

  @override
  String get memoryEmptyBody => 'Сохраняйте мысли, ссылки и важное — потом поиск или AI найдут.';

  @override
  String get memoryUpgrade => 'Память доступна в тарифе Pro. Старые заметки можно смотреть, искать и удалять.';

  @override
  String get memoryNoResults => 'Ничего не найдено';

  @override
  String get memoryNew => 'Новая заметка';

  @override
  String get memoryAll => 'Все';

  @override
  String get noteTitleLabel => 'Заголовок';

  @override
  String get noteContentLabel => 'Текст';

  @override
  String get noteUrlLabel => 'Ссылка';

  @override
  String get noteTagsLabel => 'Добавить тег';

  @override
  String get noteTagAdd => 'Добавить';

  @override
  String get noteTypeText => 'Заметка';

  @override
  String get noteTypeLink => 'Ссылка';

  @override
  String get notePin => 'Закрепить';

  @override
  String get noteUnpin => 'Открепить';

  @override
  String get notePinned => 'Закреплено';

  @override
  String get noteEmptyError => 'Введите заголовок или текст';

  @override
  String get noteUrlInvalid => 'Введите корректную ссылку (https://…)';

  @override
  String get noteDeleteTitle => 'Удалить заметку?';

  @override
  String get noteDeleteBody => 'Заметка исчезнет из списка и поиска.';

  @override
  String get accountMenu => 'Аккаунт и тариф';

  @override
  String get accountTitle => 'Аккаунт';

  @override
  String get profileEdit => 'Редактировать профиль';

  @override
  String get profileCurrency => 'Основная валюта';

  @override
  String get profileTimezone => 'Часовой пояс';

  @override
  String get profileSaved => 'Сохранено';

  @override
  String get passwordChange => 'Сменить пароль';

  @override
  String get passwordCurrent => 'Текущий пароль';

  @override
  String get passwordNew => 'Новый пароль';

  @override
  String get passwordChanged => 'Пароль изменён. Другие устройства вышли из аккаунта.';

  @override
  String get sessionsTitle => 'Активные устройства';

  @override
  String get sessionsCurrent => 'Это устройство';

  @override
  String get sessionsRevoke => 'Завершить';

  @override
  String get sessionsRevokeTitle => 'Завершить сеанс?';

  @override
  String sessionsRevokeBody(String name) {
    return 'На устройстве $name придётся войти заново.';
  }

  @override
  String sessionsLastSeen(String date) {
    return 'Последняя активность: $date';
  }

  @override
  String get sessionsUnknownDevice => 'Неизвестное устройство';

  @override
  String get planTitle => 'Тариф';

  @override
  String get plansTitle => 'Тарифы';

  @override
  String get planCurrent => 'Текущий тариф';

  @override
  String get planChoose => 'Выбрать';

  @override
  String planPerMonth(String price) {
    return '$price / мес';
  }

  @override
  String get planFree => 'Бесплатно';

  @override
  String get planUnlimited => 'без ограничений';

  @override
  String get planFeatureHabits => 'Привычки и серии';

  @override
  String get planFeatureMemory => 'Память: заметки и AI-поиск';

  @override
  String get planFeatureVoice => 'Голосовой ассистент';

  @override
  String get planFeatureAnalytics => 'Расширенная аналитика';

  @override
  String planLimitGoals(String count) {
    return 'Активные цели: $count';
  }

  @override
  String planLimitAi(String count) {
    return 'AI-сообщения: $count в день';
  }

  @override
  String planLimitAnalytics(String count) {
    return 'История аналитики: $count мес.';
  }

  @override
  String get planSeePlans => 'Посмотреть тарифы';

  @override
  String get exportTitle => 'Скачать мои данные';

  @override
  String get exportBody => 'Все ваши данные в ZIP-архиве (JSON + CSV). Ссылка действует 24 часа.';

  @override
  String get exportStart => 'Подготовить архив';

  @override
  String get exportPreparing => 'Готовится…';

  @override
  String get exportDownload => 'Скачать';

  @override
  String get exportFailed => 'Не удалось подготовить архив. Попробуйте ещё раз.';

  @override
  String get deleteAccountTitle => 'Удалить аккаунт';

  @override
  String get deleteAccountBody =>
      'Аккаунт и все данные будут удалены через 30 дней. До этого удаление можно отменить. Другие устройства выйдут из аккаунта.';

  @override
  String deletionPending(String date) {
    return 'Аккаунт будет удалён $date.';
  }

  @override
  String get deletionRestore => 'Отменить удаление';

  @override
  String get deletionRestored => 'Аккаунт восстановлен';

  @override
  String get recurringTitle => 'Регулярные платежи';

  @override
  String get recurringNew => 'Новый регулярный платёж';

  @override
  String get recurringEdit => 'Регулярный платёж';

  @override
  String get recurringEmptyTitle => 'Регулярных платежей нет';

  @override
  String get recurringEmptyBody => 'Интернет, аренда, зарплата — внесите один раз, Kunim запишет сама или напомнит.';

  @override
  String get recurringFrequency => 'Повтор';

  @override
  String get recurringDaily => 'Каждый день';

  @override
  String get recurringWeekly => 'Каждую неделю';

  @override
  String get recurringMonthly => 'Каждый месяц';

  @override
  String get recurringYearly => 'Каждый год';

  @override
  String get recurringStarts => 'Дата первого платежа';

  @override
  String get recurringEnds => 'Дата окончания';

  @override
  String get recurringNoEnd => 'Бессрочно';

  @override
  String get recurringAuto => 'Записывать автоматически';

  @override
  String get recurringAutoHint => 'Если выключено — только напоминание';

  @override
  String recurringNext(String date) {
    return 'Следующий: $date';
  }

  @override
  String get recurringPaused => 'Приостановлен';

  @override
  String get recurringPause => 'Приостановить';

  @override
  String get recurringResume => 'Возобновить';

  @override
  String get recurringDeleteBody => 'Уже записанные операции останутся.';

  @override
  String get habitsOfflineCopy => 'Нет интернета: последнее сохранённое состояние. Отметки отправятся, когда появится связь.';

  @override
  String get syncEntityHabitLogs => 'Отметка привычки';

  @override
  String get assistantUsingTools => 'Проверяю ваши данные…';

  @override
  String get assistantConnectionLost => 'Связь прервалась. Чат перезагружен с сервера.';

  @override
  String get noteNewText => 'Текст или ссылка';

  @override
  String get noteNewDocument => 'Документ или фото';

  @override
  String get noteNewVoice => 'Голосовая заметка';

  @override
  String get noteTypeVoice => 'Голосовая заметка';

  @override
  String get noteTypeDocument => 'Документ';

  @override
  String get noteUploading => 'Загрузка…';

  @override
  String get noteFileOpen => 'Открыть';

  @override
  String get noteFilePlay => 'Слушать';

  @override
  String noteFileTooBig(String limit) {
    return 'Файл должен быть не больше $limit';
  }

  @override
  String get voiceRecording => 'Идёт запись';

  @override
  String get voiceSave => 'Остановить и сохранить';

  @override
  String get voiceMicDenied => 'Нет доступа к микрофону. Разрешите его в настройках телефона.';

  @override
  String get voiceEmpty => 'Запись пустая. Попробуйте ещё раз.';

  @override
  String get assistantListening => 'Говорите…';

  @override
  String get assistantVoiceStart => 'Голосовой ввод';

  @override
  String get assistantVoiceStop => 'Остановить';

  @override
  String get assistantVoiceUpgrade => 'Голосовой помощник доступен в тарифе Pro.';

  @override
  String get assistantVoiceUnavailable => 'На этом устройстве нет распознавания речи.';

  @override
  String get assistantVoiceLanguageMissing => 'Для этого языка распознавание речи не установлено — используется язык устройства.';

  @override
  String get assistantSpeak => 'Прочитать вслух';

  @override
  String get assistantSpeakStop => 'Остановить чтение';

  @override
  String get assistantSpeakLanguageMissing => 'Для этого языка на телефоне нет голоса — ответ читается голосом устройства.';
}
