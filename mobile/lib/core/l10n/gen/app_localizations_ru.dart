// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'NOVA';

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
}
