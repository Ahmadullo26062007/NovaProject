import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('ru'), Locale('uz')];

  /// No description provided for @appName.
  ///
  /// In uz, this message translates to:
  /// **'NOVA'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In uz, this message translates to:
  /// **'Hayotingiz. Bir joyda.'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In uz, this message translates to:
  /// **'Asosiy'**
  String get navHome;

  /// No description provided for @navMoney.
  ///
  /// In uz, this message translates to:
  /// **'Pul'**
  String get navMoney;

  /// No description provided for @navPlanner.
  ///
  /// In uz, this message translates to:
  /// **'Reja'**
  String get navPlanner;

  /// No description provided for @navGoals.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlar'**
  String get navGoals;

  /// No description provided for @quickAdd.
  ///
  /// In uz, this message translates to:
  /// **'Tez qo‘shish'**
  String get quickAdd;

  /// No description provided for @quickAddTransaction.
  ///
  /// In uz, this message translates to:
  /// **'Kirim yoki chiqim'**
  String get quickAddTransaction;

  /// No description provided for @quickAddTask.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa'**
  String get quickAddTask;

  /// No description provided for @quickAddGoal.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad'**
  String get quickAddGoal;

  /// No description provided for @comingSoon.
  ///
  /// In uz, this message translates to:
  /// **'Tez orada'**
  String get comingSoon;

  /// No description provided for @loginTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xush kelibsiz'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingizga kiring'**
  String get loginSubtitle;

  /// No description provided for @identifierLabel.
  ///
  /// In uz, this message translates to:
  /// **'Email yoki telefon'**
  String get identifierLabel;

  /// No description provided for @identifierHint.
  ///
  /// In uz, this message translates to:
  /// **'siz@misol.uz yoki +998 90 123 45 67'**
  String get identifierHint;

  /// No description provided for @passwordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Parol'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni ko‘rsatish'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni yashirish'**
  String get hidePassword;

  /// No description provided for @loginButton.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get loginButton;

  /// No description provided for @logout.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get logout;

  /// No description provided for @fieldRequired.
  ///
  /// In uz, this message translates to:
  /// **'Bu maydonni to‘ldiring'**
  String get fieldRequired;

  /// No description provided for @errorNetwork.
  ///
  /// In uz, this message translates to:
  /// **'Internet aloqasi yo‘q. Ulanishni tekshirib, qayta urinib ko‘ring.'**
  String get errorNetwork;

  /// No description provided for @errorServer.
  ///
  /// In uz, this message translates to:
  /// **'Serverda muammo yuz berdi. Birozdan keyin qayta urinib ko‘ring.'**
  String get errorServer;

  /// No description provided for @errorUnknown.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmagan xato yuz berdi.'**
  String get errorUnknown;

  /// No description provided for @errorSessionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Sessiya tugadi. Qaytadan kiring.'**
  String get errorSessionExpired;

  /// No description provided for @retry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get retry;

  /// No description provided for @offlineBanner.
  ///
  /// In uz, this message translates to:
  /// **'Offline · o‘zgarishlar saqlanmoqda'**
  String get offlineBanner;

  /// No description provided for @greetingMorning.
  ///
  /// In uz, this message translates to:
  /// **'Xayrli tong, {name}'**
  String greetingMorning(String name);

  /// No description provided for @greetingAfternoon.
  ///
  /// In uz, this message translates to:
  /// **'Xayrli kun, {name}'**
  String greetingAfternoon(String name);

  /// No description provided for @greetingEvening.
  ///
  /// In uz, this message translates to:
  /// **'Xayrli kech, {name}'**
  String greetingEvening(String name);

  /// No description provided for @totalBalance.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy balans'**
  String get totalBalance;

  /// No description provided for @walletsCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{Hamyon yo‘q} other{{count} ta hamyon}}'**
  String walletsCount(int count);

  /// No description provided for @homeSoonTitle.
  ///
  /// In uz, this message translates to:
  /// **'Dashboard tayyorlanmoqda'**
  String get homeSoonTitle;

  /// No description provided for @homeSoonBody.
  ///
  /// In uz, this message translates to:
  /// **'Bu yerda bugungi vazifalar, oylik xarajatlar va maqsadlaringiz bo‘ladi.'**
  String get homeSoonBody;

  /// No description provided for @moneyEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Pul bo‘limi'**
  String get moneyEmptyTitle;

  /// No description provided for @moneyEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Hamyonlar, tranzaksiyalar va byudjetlar shu yerda bo‘ladi.'**
  String get moneyEmptyBody;

  /// No description provided for @plannerEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Reja'**
  String get plannerEmptyTitle;

  /// No description provided for @plannerEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik va haftalik reja, kalendar va eslatmalar shu yerda bo‘ladi.'**
  String get plannerEmptyBody;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlar'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlaringiz va ularning progressi shu yerda bo‘ladi.'**
  String get goalsEmptyBody;

  /// No description provided for @settingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsTitle;

  /// No description provided for @themeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tizim'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In uz, this message translates to:
  /// **'Yorug‘'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In uz, this message translates to:
  /// **'Qorong‘i'**
  String get themeDark;

  /// No description provided for @languageLabel.
  ///
  /// In uz, this message translates to:
  /// **'Til'**
  String get languageLabel;

  /// No description provided for @galleryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Komponentlar'**
  String get galleryTitle;

  /// No description provided for @aiAssistant.
  ///
  /// In uz, this message translates to:
  /// **'AI yordamchi'**
  String get aiAssistant;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ru', 'uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
