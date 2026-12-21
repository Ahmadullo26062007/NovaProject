// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appName => 'NOVA';

  @override
  String get appTagline => 'Hayotingiz. Bir joyda.';

  @override
  String get navHome => 'Asosiy';

  @override
  String get navMoney => 'Pul';

  @override
  String get navPlanner => 'Reja';

  @override
  String get navGoals => 'Maqsadlar';

  @override
  String get quickAdd => 'Tez qo‘shish';

  @override
  String get quickAddTransaction => 'Kirim yoki chiqim';

  @override
  String get quickAddTask => 'Vazifa';

  @override
  String get quickAddGoal => 'Maqsad';

  @override
  String get comingSoon => 'Tez orada';

  @override
  String get loginTitle => 'Xush kelibsiz';

  @override
  String get loginSubtitle => 'Hisobingizga kiring';

  @override
  String get identifierLabel => 'Email yoki telefon';

  @override
  String get identifierHint => 'siz@misol.uz yoki +998 90 123 45 67';

  @override
  String get passwordLabel => 'Parol';

  @override
  String get showPassword => 'Parolni ko‘rsatish';

  @override
  String get hidePassword => 'Parolni yashirish';

  @override
  String get loginButton => 'Kirish';

  @override
  String get logout => 'Chiqish';

  @override
  String get fieldRequired => 'Bu maydonni to‘ldiring';

  @override
  String get errorNetwork => 'Internet aloqasi yo‘q. Ulanishni tekshirib, qayta urinib ko‘ring.';

  @override
  String get errorServer => 'Serverda muammo yuz berdi. Birozdan keyin qayta urinib ko‘ring.';

  @override
  String get errorUnknown => 'Kutilmagan xato yuz berdi.';

  @override
  String get errorSessionExpired => 'Sessiya tugadi. Qaytadan kiring.';

  @override
  String get retry => 'Qayta urinish';

  @override
  String get offlineBanner => 'Offline · o‘zgarishlar saqlanmoqda';

  @override
  String greetingMorning(String name) {
    return 'Xayrli tong, $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'Xayrli kun, $name';
  }

  @override
  String greetingEvening(String name) {
    return 'Xayrli kech, $name';
  }

  @override
  String get totalBalance => 'Umumiy balans';

  @override
  String walletsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ta hamyon', zero: 'Hamyon yo‘q');
    return '$_temp0';
  }

  @override
  String get homeSoonTitle => 'Dashboard tayyorlanmoqda';

  @override
  String get homeSoonBody => 'Bu yerda bugungi vazifalar, oylik xarajatlar va maqsadlaringiz bo‘ladi.';

  @override
  String get moneyEmptyTitle => 'Pul bo‘limi';

  @override
  String get moneyEmptyBody => 'Hamyonlar, tranzaksiyalar va byudjetlar shu yerda bo‘ladi.';

  @override
  String get plannerEmptyTitle => 'Reja';

  @override
  String get plannerEmptyBody => 'Kunlik va haftalik reja, kalendar va eslatmalar shu yerda bo‘ladi.';

  @override
  String get goalsEmptyTitle => 'Maqsadlar';

  @override
  String get goalsEmptyBody => 'Maqsadlaringiz va ularning progressi shu yerda bo‘ladi.';

  @override
  String get settingsTitle => 'Sozlamalar';

  @override
  String get themeLabel => 'Mavzu';

  @override
  String get themeSystem => 'Tizim';

  @override
  String get themeLight => 'Yorug‘';

  @override
  String get themeDark => 'Qorong‘i';

  @override
  String get languageLabel => 'Til';

  @override
  String get galleryTitle => 'Komponentlar';

  @override
  String get aiAssistant => 'AI yordamchi';
}
