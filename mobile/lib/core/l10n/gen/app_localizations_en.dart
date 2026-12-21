// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'NOVA';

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
}
