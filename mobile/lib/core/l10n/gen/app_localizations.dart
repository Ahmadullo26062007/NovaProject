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
  /// **'Kunim'**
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

  /// No description provided for @onboardingMoneyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Pulingiz nazoratda'**
  String get onboardingMoneyTitle;

  /// No description provided for @onboardingMoneyBody.
  ///
  /// In uz, this message translates to:
  /// **'Kirim, chiqim, qarzlar va byudjet — barchasi bir joyda, aniq hisob bilan.'**
  String get onboardingMoneyBody;

  /// No description provided for @onboardingPlanTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kuningizni rejalang'**
  String get onboardingPlanTitle;

  /// No description provided for @onboardingPlanBody.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar, takrorlanuvchi ishlar va eslatmalar sizni kerakli vaqtda ogohlantiradi.'**
  String get onboardingPlanBody;

  /// No description provided for @onboardingGoalsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlarga yeting'**
  String get onboardingGoalsTitle;

  /// No description provided for @onboardingGoalsBody.
  ///
  /// In uz, this message translates to:
  /// **'Katta maqsadni bosqichlarga bo‘ling, AI yordamchi esa har qadamda maslahat beradi.'**
  String get onboardingGoalsBody;

  /// No description provided for @onboardingStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash'**
  String get onboardingStart;

  /// No description provided for @onboardingHaveAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisobim bor'**
  String get onboardingHaveAccount;

  /// No description provided for @next.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In uz, this message translates to:
  /// **'O‘tkazib yuborish'**
  String get skip;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In uz, this message translates to:
  /// **'Parolni unutdingizmi?'**
  String get forgotPasswordLink;

  /// No description provided for @noAccountPrompt.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz yo‘qmi?'**
  String get noAccountPrompt;

  /// No description provided for @registerLink.
  ///
  /// In uz, this message translates to:
  /// **'Ro‘yxatdan o‘tish'**
  String get registerLink;

  /// No description provided for @haveAccountPrompt.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz bormi?'**
  String get haveAccountPrompt;

  /// No description provided for @registerTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisob yaratish'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Bir necha soniyada boshlang'**
  String get registerSubtitle;

  /// No description provided for @nameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ismingiz'**
  String get nameLabel;

  /// No description provided for @passwordRulesHint.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 8 belgi, harf va raqam'**
  String get passwordRulesHint;

  /// No description provided for @passwordTooWeak.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 8 belgi: harf va raqam bo‘lsin'**
  String get passwordTooWeak;

  /// No description provided for @identifierInvalid.
  ///
  /// In uz, this message translates to:
  /// **'To‘g‘ri email yoki +998 bilan telefon kiriting'**
  String get identifierInvalid;

  /// No description provided for @nameTooShort.
  ///
  /// In uz, this message translates to:
  /// **'Ism kamida 2 harf bo‘lsin'**
  String get nameTooShort;

  /// No description provided for @registerButton.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get registerButton;

  /// No description provided for @termsNote.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish orqali foydalanish shartlari va maxfiylik siyosatiga rozilik bildirasiz.'**
  String get termsNote;

  /// No description provided for @otpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kodni kiriting'**
  String get otpTitle;

  /// No description provided for @otpSentEmail.
  ///
  /// In uz, this message translates to:
  /// **'{target} manziliga 6 xonali kod yubordik'**
  String otpSentEmail(String target);

  /// No description provided for @otpSentSms.
  ///
  /// In uz, this message translates to:
  /// **'{target} raqamiga SMS orqali 6 xonali kod yubordik'**
  String otpSentSms(String target);

  /// No description provided for @otpResendIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish: {seconds} s'**
  String otpResendIn(int seconds);

  /// No description provided for @otpResend.
  ///
  /// In uz, this message translates to:
  /// **'Kodni qayta yuborish'**
  String get otpResend;

  /// No description provided for @otpResent.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kod yuborildi'**
  String get otpResent;

  /// No description provided for @otpVerify.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get otpVerify;

  /// No description provided for @otpCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodi'**
  String get otpCodeLabel;

  /// No description provided for @otpCodeInvalid.
  ///
  /// In uz, this message translates to:
  /// **'6 xonali kodni kiriting'**
  String get otpCodeInvalid;

  /// No description provided for @otpWrongAccount.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa ma’lumot kiritish'**
  String get otpWrongAccount;

  /// No description provided for @forgotTitle.
  ///
  /// In uz, this message translates to:
  /// **'Parolni tiklash'**
  String get forgotTitle;

  /// No description provided for @forgotSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Email yoki telefoningizni kiriting — tasdiqlash kodini yuboramiz.'**
  String get forgotSubtitle;

  /// No description provided for @sendCode.
  ///
  /// In uz, this message translates to:
  /// **'Kod yuborish'**
  String get sendCode;

  /// No description provided for @resetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol'**
  String get resetTitle;

  /// No description provided for @resetSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'{target} ga yuborilgan kodni va yangi parolni kiriting'**
  String resetSubtitle(String target);

  /// No description provided for @newPasswordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol'**
  String get newPasswordLabel;

  /// No description provided for @resetButton.
  ///
  /// In uz, this message translates to:
  /// **'Parolni saqlash'**
  String get resetButton;

  /// No description provided for @resetDone.
  ///
  /// In uz, this message translates to:
  /// **'Parol yangilandi. Endi yangi parol bilan kiring.'**
  String get resetDone;

  /// No description provided for @back.
  ///
  /// In uz, this message translates to:
  /// **'Orqaga'**
  String get back;

  /// No description provided for @monthSummaryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shu oy'**
  String get monthSummaryTitle;

  /// No description provided for @incomeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kirim'**
  String get incomeLabel;

  /// No description provided for @expenseLabel.
  ///
  /// In uz, this message translates to:
  /// **'Chiqim'**
  String get expenseLabel;

  /// No description provided for @netLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sof qoldiq'**
  String get netLabel;

  /// No description provided for @expenseLessThanLastMonth.
  ///
  /// In uz, this message translates to:
  /// **'O‘tgan oyning shu davriga qaraganda {percent} kam'**
  String expenseLessThanLastMonth(String percent);

  /// No description provided for @expenseMoreThanLastMonth.
  ///
  /// In uz, this message translates to:
  /// **'O‘tgan oyning shu davriga qaraganda {percent} ko‘p'**
  String expenseMoreThanLastMonth(String percent);

  /// No description provided for @expenseSameAsLastMonth.
  ///
  /// In uz, this message translates to:
  /// **'O‘tgan oy bilan bir xil'**
  String get expenseSameAsLastMonth;

  /// No description provided for @todayTasksTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi vazifalar'**
  String get todayTasksTitle;

  /// No description provided for @tasksProgress.
  ///
  /// In uz, this message translates to:
  /// **'{done}/{total} bajarildi'**
  String tasksProgress(int done, int total);

  /// No description provided for @overdueTasks.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =1{1 ta muddati o‘tgan} other{{count} ta muddati o‘tgan}}'**
  String overdueTasks(int count);

  /// No description provided for @noTasksToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugunga vazifa yo‘q. Dam oling yoki yangisini qo‘shing.'**
  String get noTasksToday;

  /// No description provided for @openPlanner.
  ///
  /// In uz, this message translates to:
  /// **'Rejani ochish'**
  String get openPlanner;

  /// No description provided for @upcomingPaymentsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yaqin to‘lovlar'**
  String get upcomingPaymentsTitle;

  /// No description provided for @noUpcomingPayments.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi 7 kunda to‘lov yo‘q.'**
  String get noUpcomingPayments;

  /// No description provided for @today.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga'**
  String get tomorrow;

  /// No description provided for @debtPayment.
  ///
  /// In uz, this message translates to:
  /// **'Qarz'**
  String get debtPayment;

  /// No description provided for @goalsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlar'**
  String get goalsTitle;

  /// No description provided for @noActiveGoals.
  ///
  /// In uz, this message translates to:
  /// **'Faol maqsad yo‘q. Birinchisini qo‘shing.'**
  String get noActiveGoals;

  /// No description provided for @goalDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String goalDue(String date);

  /// No description provided for @insightsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maslahatlar'**
  String get insightsTitle;

  /// No description provided for @customizeDashboard.
  ///
  /// In uz, this message translates to:
  /// **'Dashboardni sozlash'**
  String get customizeDashboard;

  /// No description provided for @customizeHint.
  ///
  /// In uz, this message translates to:
  /// **'Ushlab sudrab tartibini o‘zgartiring, kerakmasini o‘chiring.'**
  String get customizeHint;

  /// No description provided for @save.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In uz, this message translates to:
  /// **'Saqlandi'**
  String get saved;

  /// No description provided for @widgetBalance.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy balans'**
  String get widgetBalance;

  /// No description provided for @widgetMonthSummary.
  ///
  /// In uz, this message translates to:
  /// **'Oy xulosasi'**
  String get widgetMonthSummary;

  /// No description provided for @widgetTodayTasks.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi vazifalar'**
  String get widgetTodayTasks;

  /// No description provided for @widgetUpcomingPayments.
  ///
  /// In uz, this message translates to:
  /// **'Yaqin to‘lovlar'**
  String get widgetUpcomingPayments;

  /// No description provided for @widgetGoals.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlar'**
  String get widgetGoals;

  /// No description provided for @widgetHabits.
  ///
  /// In uz, this message translates to:
  /// **'Odatlar'**
  String get widgetHabits;

  /// No description provided for @widgetInsights.
  ///
  /// In uz, this message translates to:
  /// **'Maslahatlar'**
  String get widgetInsights;

  /// No description provided for @nothingToShow.
  ///
  /// In uz, this message translates to:
  /// **'Barcha bloklar o‘chirilgan. Ularni sozlamalardan yoqing.'**
  String get nothingToShow;

  /// No description provided for @taskUpdateFailed.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani yangilab bo‘lmadi'**
  String get taskUpdateFailed;

  /// No description provided for @tabTransactions.
  ///
  /// In uz, this message translates to:
  /// **'Amallar'**
  String get tabTransactions;

  /// No description provided for @tabWallets.
  ///
  /// In uz, this message translates to:
  /// **'Hamyonlar'**
  String get tabWallets;

  /// No description provided for @tabBudgets.
  ///
  /// In uz, this message translates to:
  /// **'Byudjet'**
  String get tabBudgets;

  /// No description provided for @tabDebts.
  ///
  /// In uz, this message translates to:
  /// **'Qarzlar'**
  String get tabDebts;

  /// No description provided for @add.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘shish'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In uz, this message translates to:
  /// **'O‘chirish'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get cancel;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'O‘chirilsinmi?'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteTransaction.
  ///
  /// In uz, this message translates to:
  /// **'Bu amal o‘chiriladi va hamyon balansi qayta hisoblanadi.'**
  String get confirmDeleteTransaction;

  /// No description provided for @deleted.
  ///
  /// In uz, this message translates to:
  /// **'O‘chirildi'**
  String get deleted;

  /// No description provided for @typeExpense.
  ///
  /// In uz, this message translates to:
  /// **'Chiqim'**
  String get typeExpense;

  /// No description provided for @typeIncome.
  ///
  /// In uz, this message translates to:
  /// **'Kirim'**
  String get typeIncome;

  /// No description provided for @typeTransfer.
  ///
  /// In uz, this message translates to:
  /// **'O‘tkazma'**
  String get typeTransfer;

  /// No description provided for @allTypes.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get allTypes;

  /// No description provided for @searchNotes.
  ///
  /// In uz, this message translates to:
  /// **'Izoh bo‘yicha qidirish'**
  String get searchNotes;

  /// No description provided for @amountLabel.
  ///
  /// In uz, this message translates to:
  /// **'Summa'**
  String get amountLabel;

  /// No description provided for @amountInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Summani to‘g‘ri kiriting'**
  String get amountInvalid;

  /// No description provided for @walletLabel.
  ///
  /// In uz, this message translates to:
  /// **'Hamyon'**
  String get walletLabel;

  /// No description provided for @fromWalletLabel.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi hamyondan'**
  String get fromWalletLabel;

  /// No description provided for @toWalletLabel.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi hamyonga'**
  String get toWalletLabel;

  /// No description provided for @sameWalletError.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa hamyonni tanlang'**
  String get sameWalletError;

  /// No description provided for @receivedAmountLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tushadigan summa ({currency})'**
  String receivedAmountLabel(String currency);

  /// No description provided for @categoryLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya'**
  String get categoryLabel;

  /// No description provided for @noCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriyasiz'**
  String get noCategory;

  /// No description provided for @newCategory.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kategoriya'**
  String get newCategory;

  /// No description provided for @categoryNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya nomi'**
  String get categoryNameLabel;

  /// No description provided for @dateLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sana'**
  String get dateLabel;

  /// No description provided for @noteLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get noteLabel;

  /// No description provided for @newTransaction.
  ///
  /// In uz, this message translates to:
  /// **'Yangi amal'**
  String get newTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In uz, this message translates to:
  /// **'Amalni tahrirlash'**
  String get editTransaction;

  /// No description provided for @managedByDebtNote.
  ///
  /// In uz, this message translates to:
  /// **'Bu amal qarz orqali yaratilgan — uni «Qarzlar» bo‘limida o‘zgartiring.'**
  String get managedByDebtNote;

  /// No description provided for @conflictReloaded.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot boshqa qurilmada o‘zgargan. Yangilangan holat yuklandi.'**
  String get conflictReloaded;

  /// No description provided for @noTransactionsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali amal yo‘q'**
  String get noTransactionsTitle;

  /// No description provided for @noTransactionsBody.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi kirim yoki chiqimingizni qo‘shing.'**
  String get noTransactionsBody;

  /// No description provided for @noResults.
  ///
  /// In uz, this message translates to:
  /// **'Hech narsa topilmadi'**
  String get noResults;

  /// No description provided for @loadMoreFailed.
  ///
  /// In uz, this message translates to:
  /// **'Yuklab bo‘lmadi. Qayta urinish'**
  String get loadMoreFailed;

  /// No description provided for @transferTo.
  ///
  /// In uz, this message translates to:
  /// **'→ {name}'**
  String transferTo(String name);

  /// No description provided for @walletTypeCash.
  ///
  /// In uz, this message translates to:
  /// **'Naqd'**
  String get walletTypeCash;

  /// No description provided for @walletTypeCard.
  ///
  /// In uz, this message translates to:
  /// **'Karta'**
  String get walletTypeCard;

  /// No description provided for @walletTypeBank.
  ///
  /// In uz, this message translates to:
  /// **'Bank hisobi'**
  String get walletTypeBank;

  /// No description provided for @walletTypeSavings.
  ///
  /// In uz, this message translates to:
  /// **'Jamg‘arma'**
  String get walletTypeSavings;

  /// No description provided for @walletTypeOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa'**
  String get walletTypeOther;

  /// No description provided for @newWallet.
  ///
  /// In uz, this message translates to:
  /// **'Yangi hamyon'**
  String get newWallet;

  /// No description provided for @editWallet.
  ///
  /// In uz, this message translates to:
  /// **'Hamyonni tahrirlash'**
  String get editWallet;

  /// No description provided for @walletNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Nomi'**
  String get walletNameLabel;

  /// No description provided for @walletTypeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Turi'**
  String get walletTypeLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In uz, this message translates to:
  /// **'Valyuta'**
  String get currencyLabel;

  /// No description provided for @initialBalanceLabel.
  ///
  /// In uz, this message translates to:
  /// **'Boshlang‘ich balans'**
  String get initialBalanceLabel;

  /// No description provided for @includeInTotalLabel.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy balansga qo‘shish'**
  String get includeInTotalLabel;

  /// No description provided for @archivedLabel.
  ///
  /// In uz, this message translates to:
  /// **'Arxivlangan'**
  String get archivedLabel;

  /// No description provided for @archive.
  ///
  /// In uz, this message translates to:
  /// **'Arxivlash'**
  String get archive;

  /// No description provided for @walletHasTransactions.
  ///
  /// In uz, this message translates to:
  /// **'Bu hamyonda amallar bor, uni o‘chirib bo‘lmaydi. Arxivlansinmi? Tarix saqlanib qoladi.'**
  String get walletHasTransactions;

  /// No description provided for @noWalletsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hamyon yo‘q'**
  String get noWalletsTitle;

  /// No description provided for @noWalletsBody.
  ///
  /// In uz, this message translates to:
  /// **'Naqd pul, karta yoki jamg‘arma uchun hamyon yarating.'**
  String get noWalletsBody;

  /// No description provided for @needWalletFirst.
  ///
  /// In uz, this message translates to:
  /// **'Avval hamyon yarating'**
  String get needWalletFirst;

  /// No description provided for @budgetAllSpending.
  ///
  /// In uz, this message translates to:
  /// **'Barcha xarajatlar'**
  String get budgetAllSpending;

  /// No description provided for @newBudget.
  ///
  /// In uz, this message translates to:
  /// **'Yangi byudjet'**
  String get newBudget;

  /// No description provided for @editBudget.
  ///
  /// In uz, this message translates to:
  /// **'Byudjetni tahrirlash'**
  String get editBudget;

  /// No description provided for @monthlyLimitLabel.
  ///
  /// In uz, this message translates to:
  /// **'Oylik limit'**
  String get monthlyLimitLabel;

  /// No description provided for @budgetSpentOf.
  ///
  /// In uz, this message translates to:
  /// **'{spent} / {limit}'**
  String budgetSpentOf(String spent, String limit);

  /// No description provided for @budgetRemaining.
  ///
  /// In uz, this message translates to:
  /// **'Qoldi: {amount}'**
  String budgetRemaining(String amount);

  /// No description provided for @budgetOverspent.
  ///
  /// In uz, this message translates to:
  /// **'Oshib ketdi: {amount}'**
  String budgetOverspent(String amount);

  /// No description provided for @noBudgetsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Byudjet yo‘q'**
  String get noBudgetsTitle;

  /// No description provided for @noBudgetsBody.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya yoki umumiy xarajatlar uchun oylik limit qo‘ying.'**
  String get noBudgetsBody;

  /// No description provided for @debtLent.
  ///
  /// In uz, this message translates to:
  /// **'Men qarz berdim'**
  String get debtLent;

  /// No description provided for @debtBorrowed.
  ///
  /// In uz, this message translates to:
  /// **'Men qarz oldim'**
  String get debtBorrowed;

  /// No description provided for @debtOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochiq'**
  String get debtOpen;

  /// No description provided for @debtPaid.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan'**
  String get debtPaid;

  /// No description provided for @newDebt.
  ///
  /// In uz, this message translates to:
  /// **'Yangi qarz'**
  String get newDebt;

  /// No description provided for @counterpartyLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kim bilan'**
  String get counterpartyLabel;

  /// No description provided for @dueDateLabel.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarish muddati'**
  String get dueDateLabel;

  /// No description provided for @optional.
  ///
  /// In uz, this message translates to:
  /// **'ixtiyoriy'**
  String get optional;

  /// No description provided for @debtWalletHint.
  ///
  /// In uz, this message translates to:
  /// **'Hamyon tanlansa, pul harakati ham yoziladi'**
  String get debtWalletHint;

  /// No description provided for @noWallet.
  ///
  /// In uz, this message translates to:
  /// **'Hamyonsiz'**
  String get noWallet;

  /// No description provided for @debtRemaining.
  ///
  /// In uz, this message translates to:
  /// **'Qoldiq: {amount}'**
  String debtRemaining(String amount);

  /// No description provided for @debtDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String debtDue(String date);

  /// No description provided for @recordPayment.
  ///
  /// In uz, this message translates to:
  /// **'To‘lov qo‘shish'**
  String get recordPayment;

  /// No description provided for @paymentAmountHint.
  ///
  /// In uz, this message translates to:
  /// **'Ko‘pi bilan {amount}'**
  String paymentAmountHint(String amount);

  /// No description provided for @noDebtsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qarz yo‘q'**
  String get noDebtsTitle;

  /// No description provided for @noDebtsBody.
  ///
  /// In uz, this message translates to:
  /// **'Kimga qarz berganingiz yoki kimdan olganingizni yozib boring.'**
  String get noDebtsBody;

  /// No description provided for @chooseCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriyani tanlang'**
  String get chooseCategory;

  /// No description provided for @tabDay.
  ///
  /// In uz, this message translates to:
  /// **'Kun'**
  String get tabDay;

  /// No description provided for @tabWeek.
  ///
  /// In uz, this message translates to:
  /// **'Hafta'**
  String get tabWeek;

  /// No description provided for @tabMonth.
  ///
  /// In uz, this message translates to:
  /// **'Oy'**
  String get tabMonth;

  /// No description provided for @newTask.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa'**
  String get newTask;

  /// No description provided for @editTask.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani tahrirlash'**
  String get editTask;

  /// No description provided for @taskTitleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Nima qilish kerak?'**
  String get taskTitleLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tavsif'**
  String get descriptionLabel;

  /// No description provided for @priorityLabel.
  ///
  /// In uz, this message translates to:
  /// **'Muhimlik'**
  String get priorityLabel;

  /// No description provided for @priorityLow.
  ///
  /// In uz, this message translates to:
  /// **'Past'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In uz, this message translates to:
  /// **'O‘rta'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In uz, this message translates to:
  /// **'Yuqori'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch'**
  String get priorityUrgent;

  /// No description provided for @timeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt'**
  String get timeLabel;

  /// No description provided for @noTime.
  ///
  /// In uz, this message translates to:
  /// **'Kun bo‘yi'**
  String get noTime;

  /// No description provided for @noDate.
  ///
  /// In uz, this message translates to:
  /// **'Sanasiz'**
  String get noDate;

  /// No description provided for @clear.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get clear;

  /// No description provided for @repeatLabel.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlash'**
  String get repeatLabel;

  /// No description provided for @repeatNone.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlanmaydi'**
  String get repeatNone;

  /// No description provided for @repeatDaily.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In uz, this message translates to:
  /// **'Har hafta'**
  String get repeatWeekly;

  /// No description provided for @repeatMonthly.
  ///
  /// In uz, this message translates to:
  /// **'Har oy'**
  String get repeatMonthly;

  /// No description provided for @repeatNeedsDate.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlash uchun sanani tanlang'**
  String get repeatNeedsDate;

  /// No description provided for @reminderLabel.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma'**
  String get reminderLabel;

  /// No description provided for @reminderNone.
  ///
  /// In uz, this message translates to:
  /// **'Yo‘q'**
  String get reminderNone;

  /// No description provided for @reminderAtTime.
  ///
  /// In uz, this message translates to:
  /// **'O‘z vaqtida'**
  String get reminderAtTime;

  /// No description provided for @reminder10m.
  ///
  /// In uz, this message translates to:
  /// **'10 daqiqa oldin'**
  String get reminder10m;

  /// No description provided for @reminder1h.
  ///
  /// In uz, this message translates to:
  /// **'1 soat oldin'**
  String get reminder1h;

  /// No description provided for @reminder1d.
  ///
  /// In uz, this message translates to:
  /// **'1 kun oldin'**
  String get reminder1d;

  /// No description provided for @reminderNeedsTime.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma uchun vaqtni tanlang'**
  String get reminderNeedsTime;

  /// No description provided for @reminderFailed.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa saqlandi, lekin eslatma qo‘yilmadi'**
  String get reminderFailed;

  /// No description provided for @overdueTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o‘tgan'**
  String get overdueTitle;

  /// No description provided for @plannedPayments.
  ///
  /// In uz, this message translates to:
  /// **'Rejadagi to‘lovlar'**
  String get plannedPayments;

  /// No description provided for @dayEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bu kunga vazifa yo‘q'**
  String get dayEmptyTitle;

  /// No description provided for @dayEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa qo‘shing yoki kunni erkin qoldiring.'**
  String get dayEmptyBody;

  /// No description provided for @weekEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu haftaga reja yo‘q'**
  String get weekEmpty;

  /// No description provided for @scopeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlanuvchi vazifa'**
  String get scopeTitle;

  /// No description provided for @scopeEditMessage.
  ///
  /// In uz, this message translates to:
  /// **'O‘zgarish qaysi vazifalarga tegishli?'**
  String get scopeEditMessage;

  /// No description provided for @scopeDeleteMessage.
  ///
  /// In uz, this message translates to:
  /// **'Nimani o‘chiramiz?'**
  String get scopeDeleteMessage;

  /// No description provided for @scopeSingle.
  ///
  /// In uz, this message translates to:
  /// **'Faqat shu kun'**
  String get scopeSingle;

  /// No description provided for @scopeSeries.
  ///
  /// In uz, this message translates to:
  /// **'Butun seriya'**
  String get scopeSeries;

  /// No description provided for @confirmDeleteTask.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa o‘chiriladi.'**
  String get confirmDeleteTask;

  /// No description provided for @recurringBadge.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlanadi'**
  String get recurringBadge;

  /// No description provided for @goalLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad'**
  String get goalLabel;

  /// No description provided for @noGoal.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadga bog‘lanmagan'**
  String get noGoal;

  /// No description provided for @previousPeriod.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi'**
  String get previousPeriod;

  /// No description provided for @nextPeriod.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi'**
  String get nextPeriod;

  /// No description provided for @tasksCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{Vazifa yo‘q} other{{count} ta vazifa}}'**
  String tasksCount(int count);

  /// No description provided for @goalsTabActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get goalsTabActive;

  /// No description provided for @goalsTabCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get goalsTabCompleted;

  /// No description provided for @goalsTabArchived.
  ///
  /// In uz, this message translates to:
  /// **'Arxiv'**
  String get goalsTabArchived;

  /// No description provided for @newGoal.
  ///
  /// In uz, this message translates to:
  /// **'Yangi maqsad'**
  String get newGoal;

  /// No description provided for @editGoal.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadni tahrirlash'**
  String get editGoal;

  /// No description provided for @goalTitleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad nomi'**
  String get goalTitleLabel;

  /// No description provided for @goalTypeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Turi'**
  String get goalTypeLabel;

  /// No description provided for @goalTypeFinancial.
  ///
  /// In uz, this message translates to:
  /// **'Moliyaviy'**
  String get goalTypeFinancial;

  /// No description provided for @goalTypeHabit.
  ///
  /// In uz, this message translates to:
  /// **'Odat'**
  String get goalTypeHabit;

  /// No description provided for @goalTypeLearning.
  ///
  /// In uz, this message translates to:
  /// **'O‘qish'**
  String get goalTypeLearning;

  /// No description provided for @goalTypeGeneral.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy'**
  String get goalTypeGeneral;

  /// No description provided for @progressModeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Progress qanday o‘lchanadi?'**
  String get progressModeLabel;

  /// No description provided for @modeAmount.
  ///
  /// In uz, this message translates to:
  /// **'Summa'**
  String get modeAmount;

  /// No description provided for @modeMilestones.
  ///
  /// In uz, this message translates to:
  /// **'Bosqichlar'**
  String get modeMilestones;

  /// No description provided for @modeManual.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘lda'**
  String get modeManual;

  /// No description provided for @targetAmountLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad summasi'**
  String get targetAmountLabel;

  /// No description provided for @savingsWalletLabel.
  ///
  /// In uz, this message translates to:
  /// **'Jamg‘arma hamyoni'**
  String get savingsWalletLabel;

  /// No description provided for @savingsWalletHint.
  ///
  /// In uz, this message translates to:
  /// **'«Pul qo‘shish» shu hamyonga o‘tkazma qiladi'**
  String get savingsWalletHint;

  /// No description provided for @targetDateLabel.
  ///
  /// In uz, this message translates to:
  /// **'Muddat'**
  String get targetDateLabel;

  /// No description provided for @colorLabel.
  ///
  /// In uz, this message translates to:
  /// **'Rang'**
  String get colorLabel;

  /// No description provided for @noGoalsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali maqsad yo‘q'**
  String get noGoalsTitle;

  /// No description provided for @noGoalsBody.
  ///
  /// In uz, this message translates to:
  /// **'Katta maqsad qo‘ying — Kunim uni bosqichlarga bo‘lib, sur\'atingizni kuzatadi.'**
  String get noGoalsBody;

  /// No description provided for @noGoalsInTab.
  ///
  /// In uz, this message translates to:
  /// **'Bu yerda hozircha hech narsa yo‘q'**
  String get noGoalsInTab;

  /// No description provided for @paceOnTrack.
  ///
  /// In uz, this message translates to:
  /// **'Rejada'**
  String get paceOnTrack;

  /// No description provided for @paceBehind.
  ///
  /// In uz, this message translates to:
  /// **'Ortda qolmoqda'**
  String get paceBehind;

  /// No description provided for @paceOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o‘tgan'**
  String get paceOverdue;

  /// No description provided for @targetReached.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadga yetildi!'**
  String get targetReached;

  /// No description provided for @contribute.
  ///
  /// In uz, this message translates to:
  /// **'Pul qo‘shish'**
  String get contribute;

  /// No description provided for @contributeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadga pul qo‘shish'**
  String get contributeTitle;

  /// No description provided for @contributeNeedsWallet.
  ///
  /// In uz, this message translates to:
  /// **'Pul qo‘shish uchun maqsadga jamg‘arma hamyonini biriktiring'**
  String get contributeNeedsWallet;

  /// No description provided for @noSourceWallets.
  ///
  /// In uz, this message translates to:
  /// **'Shu valyutadagi boshqa hamyon yo‘q'**
  String get noSourceWallets;

  /// No description provided for @milestonesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bosqichlar'**
  String get milestonesTitle;

  /// No description provided for @addMilestone.
  ///
  /// In uz, this message translates to:
  /// **'Bosqich qo‘shish'**
  String get addMilestone;

  /// No description provided for @milestoneHint.
  ///
  /// In uz, this message translates to:
  /// **'Yangi bosqich'**
  String get milestoneHint;

  /// No description provided for @noMilestones.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadni kichik qadamlarga bo‘ling'**
  String get noMilestones;

  /// No description provided for @linkedTasksTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get linkedTasksTitle;

  /// No description provided for @noTasksForGoal.
  ///
  /// In uz, this message translates to:
  /// **'Bu maqsadga bog‘langan vazifa yo‘q'**
  String get noTasksForGoal;

  /// No description provided for @markCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi deb belgilash'**
  String get markCompleted;

  /// No description provided for @reactivate.
  ///
  /// In uz, this message translates to:
  /// **'Qayta faollashtirish'**
  String get reactivate;

  /// No description provided for @confirmDeleteGoal.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad o‘chiriladi. Bog‘langan vazifa va amallar saqlanib qoladi, faqat maqsaddan ajratiladi.'**
  String get confirmDeleteGoal;

  /// No description provided for @goalCompletedNote.
  ///
  /// In uz, this message translates to:
  /// **'Tabriklaymiz! Maqsad yakunlandi.'**
  String get goalCompletedNote;

  /// No description provided for @moreActions.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa amallar'**
  String get moreActions;

  /// No description provided for @manualProgressLabel.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilganlik: {percent}%'**
  String manualProgressLabel(int percent);

  /// No description provided for @requiredPerMonth.
  ///
  /// In uz, this message translates to:
  /// **'Oyiga {amount} kerak'**
  String requiredPerMonth(String amount);

  /// No description provided for @contributed.
  ///
  /// In uz, this message translates to:
  /// **'{amount} qo‘shildi'**
  String contributed(String amount);

  /// No description provided for @amountOfTarget.
  ///
  /// In uz, this message translates to:
  /// **'{current} / {target}'**
  String amountOfTarget(String current, String target);

  /// No description provided for @daysLeft.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{Bugun muddat} other{{count} kun qoldi}}'**
  String daysLeft(int count);

  /// No description provided for @assistantNewChat.
  ///
  /// In uz, this message translates to:
  /// **'Yangi suhbat'**
  String get assistantNewChat;

  /// No description provided for @assistantHistory.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatlar'**
  String get assistantHistory;

  /// No description provided for @assistantInputHint.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yozing…'**
  String get assistantInputHint;

  /// No description provided for @assistantSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get assistantSend;

  /// No description provided for @assistantEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nimadan boshlaymiz?'**
  String get assistantEmptyTitle;

  /// No description provided for @assistantEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Xarajat yozing, vazifa qo‘shing yoki balansni so‘rang. Hech narsa siz tasdiqlamaguningizcha o‘zgarmaydi.'**
  String get assistantEmptyBody;

  /// No description provided for @assistantSuggestBalance.
  ///
  /// In uz, this message translates to:
  /// **'Balansim qancha?'**
  String get assistantSuggestBalance;

  /// No description provided for @assistantSuggestSpending.
  ///
  /// In uz, this message translates to:
  /// **'Shu oy nimaga ko‘p sarfladim?'**
  String get assistantSuggestSpending;

  /// No description provided for @assistantSuggestTask.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga soat 10 da shifokorga borishni eslat'**
  String get assistantSuggestTask;

  /// No description provided for @assistantThinking.
  ///
  /// In uz, this message translates to:
  /// **'O‘ylayapman…'**
  String get assistantThinking;

  /// No description provided for @assistantUsage.
  ///
  /// In uz, this message translates to:
  /// **'Bugun {used}/{limit}'**
  String assistantUsage(int used, int limit);

  /// No description provided for @assistantLimitReached.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi AI xabarlar limiti tugadi. Ertaga davom etishingiz yoki tarifni oshirishingiz mumkin.'**
  String get assistantLimitReached;

  /// No description provided for @assistantUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'AI hozir javob bera olmadi. Xabaringiz saqlanib qoldi — qayta yuboring.'**
  String get assistantUnavailable;

  /// No description provided for @assistantNoHistory.
  ///
  /// In uz, this message translates to:
  /// **'Hali suhbatlar yo‘q'**
  String get assistantNoHistory;

  /// No description provided for @assistantUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Nomsiz suhbat'**
  String get assistantUntitled;

  /// No description provided for @assistantDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat o‘chirilsinmi?'**
  String get assistantDeleteTitle;

  /// No description provided for @assistantDeleteBody.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat tarixdan o‘chadi. Tasdiqlangan amallar o‘z joyida qoladi.'**
  String get assistantDeleteBody;

  /// No description provided for @actionConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get actionConfirm;

  /// No description provided for @actionReject.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get actionReject;

  /// No description provided for @actionEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taklifni tahrirlash'**
  String get actionEditTitle;

  /// No description provided for @actionExecuted.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get actionExecuted;

  /// No description provided for @actionRejected.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get actionRejected;

  /// No description provided for @actionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o‘tdi'**
  String get actionExpired;

  /// No description provided for @actionFailed.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilmadi'**
  String get actionFailed;

  /// No description provided for @actionToolTransaction.
  ///
  /// In uz, this message translates to:
  /// **'Tranzaksiya'**
  String get actionToolTransaction;

  /// No description provided for @actionToolTask.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa'**
  String get actionToolTask;

  /// No description provided for @actionToolCompleteTask.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani yakunlash'**
  String get actionToolCompleteTask;

  /// No description provided for @actionToolContribute.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadga hissa'**
  String get actionToolContribute;

  /// No description provided for @actionToolOther.
  ///
  /// In uz, this message translates to:
  /// **'Amal'**
  String get actionToolOther;

  /// No description provided for @actionNeedsConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlashingizni kutmoqda'**
  String get actionNeedsConfirm;

  /// No description provided for @notificationsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bildirishnomalar'**
  String get notificationsTitle;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In uz, this message translates to:
  /// **'Hammasini o‘qilgan deb belgilash'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha bildirishnoma yo‘q'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Eslatmalar, byudjet ogohlantirishlari va to‘lov kunlari shu yerda chiqadi.'**
  String get notificationsEmptyBody;

  /// No description provided for @notificationsUnread.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta o‘qilmagan'**
  String notificationsUnread(int count);

  /// No description provided for @notificationsEnabledLabel.
  ///
  /// In uz, this message translates to:
  /// **'Push bildirishnomalar'**
  String get notificationsEnabledLabel;

  /// No description provided for @notificationsEnabledHint.
  ///
  /// In uz, this message translates to:
  /// **'O‘chirilsa ham xabarlar tarixda qoladi'**
  String get notificationsEnabledHint;

  /// No description provided for @quietHoursLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sokin soatlar'**
  String get quietHoursLabel;

  /// No description provided for @quietHoursOff.
  ///
  /// In uz, this message translates to:
  /// **'O‘chiq'**
  String get quietHoursOff;

  /// No description provided for @quietHoursRange.
  ///
  /// In uz, this message translates to:
  /// **'{start} – {end}'**
  String quietHoursRange(String start, String end);

  /// No description provided for @quietHoursHint.
  ///
  /// In uz, this message translates to:
  /// **'Bu vaqtda push kelmaydi'**
  String get quietHoursHint;

  /// No description provided for @quietHoursFrom.
  ///
  /// In uz, this message translates to:
  /// **'Boshlanishi'**
  String get quietHoursFrom;

  /// No description provided for @quietHoursTo.
  ///
  /// In uz, this message translates to:
  /// **'Tugashi'**
  String get quietHoursTo;

  /// No description provided for @quietHoursClear.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get quietHoursClear;

  /// No description provided for @savedOffline.
  ///
  /// In uz, this message translates to:
  /// **'Internet yo‘q — saqlandi, aloqa tiklanganda yuboriladi'**
  String get savedOffline;

  /// No description provided for @syncTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sinxronlash'**
  String get syncTitle;

  /// No description provided for @syncPending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilishi kutilmoqda: {count}'**
  String syncPending(int count);

  /// No description provided for @syncAllSynced.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi sinxronlangan'**
  String get syncAllSynced;

  /// No description provided for @syncLastSynced.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi sinxronlash: {time}'**
  String syncLastSynced(String time);

  /// No description provided for @syncOffline.
  ///
  /// In uz, this message translates to:
  /// **'Server bilan aloqa yo‘q. O‘zgarishlar qurilmada saqlanadi.'**
  String get syncOffline;

  /// No description provided for @syncNow.
  ///
  /// In uz, this message translates to:
  /// **'Hozir sinxronlash'**
  String get syncNow;

  /// No description provided for @syncConflictsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hal qilinishi kerak'**
  String get syncConflictsTitle;

  /// No description provided for @syncConflictChanged.
  ///
  /// In uz, this message translates to:
  /// **'Bu yozuv boshqa qurilmada ham o‘zgartirilgan'**
  String get syncConflictChanged;

  /// No description provided for @syncConflictDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Bu yozuv boshqa qurilmada o‘chirilgan'**
  String get syncConflictDeleted;

  /// No description provided for @syncConflictRejected.
  ///
  /// In uz, this message translates to:
  /// **'Server bu o‘zgarishni qabul qilmadi'**
  String get syncConflictRejected;

  /// No description provided for @syncMine.
  ///
  /// In uz, this message translates to:
  /// **'Mening versiyam'**
  String get syncMine;

  /// No description provided for @syncServer.
  ///
  /// In uz, this message translates to:
  /// **'Serverdagi'**
  String get syncServer;

  /// No description provided for @syncKeepServer.
  ///
  /// In uz, this message translates to:
  /// **'Serverdagisi qolsin'**
  String get syncKeepServer;

  /// No description provided for @syncKeepMine.
  ///
  /// In uz, this message translates to:
  /// **'Meniki qolsin'**
  String get syncKeepMine;

  /// No description provided for @syncDiscard.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get syncDiscard;

  /// No description provided for @syncEntityTransactions.
  ///
  /// In uz, this message translates to:
  /// **'Tranzaksiya'**
  String get syncEntityTransactions;

  /// No description provided for @syncEntityTasks.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa'**
  String get syncEntityTasks;

  /// No description provided for @syncEntityGoals.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad'**
  String get syncEntityGoals;

  /// No description provided for @habitsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Odatlar'**
  String get habitsTitle;

  /// No description provided for @habitsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi odatingizni qo‘shing'**
  String get habitsEmptyTitle;

  /// No description provided for @habitsEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni kichik qadam — katta natija. Belgilab boring, streak o‘sib boradi.'**
  String get habitsEmptyBody;

  /// No description provided for @habitsUpgrade.
  ///
  /// In uz, this message translates to:
  /// **'Odatlar Plus va Pro tariflarida. Eski odatlaringizni ko‘rish va o‘chirish mumkin.'**
  String get habitsUpgrade;

  /// No description provided for @habitsArchived.
  ///
  /// In uz, this message translates to:
  /// **'Arxiv'**
  String get habitsArchived;

  /// No description provided for @habitNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi odat'**
  String get habitNew;

  /// No description provided for @habitEdit.
  ///
  /// In uz, this message translates to:
  /// **'Odatni tahrirlash'**
  String get habitEdit;

  /// No description provided for @habitName.
  ///
  /// In uz, this message translates to:
  /// **'Nomi'**
  String get habitName;

  /// No description provided for @habitDaily.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni'**
  String get habitDaily;

  /// No description provided for @habitWeekly.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan kunlari'**
  String get habitWeekly;

  /// No description provided for @habitWeekdaysRequired.
  ///
  /// In uz, this message translates to:
  /// **'Kamida bitta kunni tanlang'**
  String get habitWeekdaysRequired;

  /// No description provided for @habitTarget.
  ///
  /// In uz, this message translates to:
  /// **'Kuniga necha marta'**
  String get habitTarget;

  /// No description provided for @habitReminder.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma'**
  String get habitReminder;

  /// No description provided for @habitNoReminder.
  ///
  /// In uz, this message translates to:
  /// **'Yo‘q'**
  String get habitNoReminder;

  /// No description provided for @habitAppearance.
  ///
  /// In uz, this message translates to:
  /// **'Belgi va rang'**
  String get habitAppearance;

  /// No description provided for @habitStreakDays.
  ///
  /// In uz, this message translates to:
  /// **'{count} kun'**
  String habitStreakDays(int count);

  /// No description provided for @habitCurrentStreak.
  ///
  /// In uz, this message translates to:
  /// **'Joriy streak'**
  String get habitCurrentStreak;

  /// No description provided for @habitLongestStreak.
  ///
  /// In uz, this message translates to:
  /// **'Eng uzun'**
  String get habitLongestStreak;

  /// No description provided for @habitCompletion.
  ///
  /// In uz, this message translates to:
  /// **'30 kunda'**
  String get habitCompletion;

  /// No description provided for @habitProgress.
  ///
  /// In uz, this message translates to:
  /// **'{count}/{target}'**
  String habitProgress(int count, int target);

  /// No description provided for @habitNotToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun reja yo‘q'**
  String get habitNotToday;

  /// No description provided for @habitHistory.
  ///
  /// In uz, this message translates to:
  /// **'So‘nggi 5 hafta'**
  String get habitHistory;

  /// No description provided for @habitArchive.
  ///
  /// In uz, this message translates to:
  /// **'Arxivlash'**
  String get habitArchive;

  /// No description provided for @habitUnarchive.
  ///
  /// In uz, this message translates to:
  /// **'Arxivdan chiqarish'**
  String get habitUnarchive;

  /// No description provided for @habitDeleteConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Odat va uning barcha belgilari o‘chiriladi.'**
  String get habitDeleteConfirm;

  /// No description provided for @habitMarkDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi deb belgilash'**
  String get habitMarkDone;

  /// No description provided for @habitsToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun {done}/{total}'**
  String habitsToday(int done, int total);

  /// No description provided for @memoryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xotira'**
  String get memoryTitle;

  /// No description provided for @memorySearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Qaydlardan qidirish'**
  String get memorySearchHint;

  /// No description provided for @memoryEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali qayd yo‘q'**
  String get memoryEmptyTitle;

  /// No description provided for @memoryEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Fikrlar, havolalar va muhim narsalarni saqlang — keyin qidiruv yoki AI topib beradi.'**
  String get memoryEmptyBody;

  /// No description provided for @memoryUpgrade.
  ///
  /// In uz, this message translates to:
  /// **'Xotira Pro tarifida. Eski qaydlaringizni ko‘rish, qidirish va o‘chirish mumkin.'**
  String get memoryUpgrade;

  /// No description provided for @memoryNoResults.
  ///
  /// In uz, this message translates to:
  /// **'Hech narsa topilmadi'**
  String get memoryNoResults;

  /// No description provided for @memoryNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi qayd'**
  String get memoryNew;

  /// No description provided for @memoryAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get memoryAll;

  /// No description provided for @noteTitleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sarlavha'**
  String get noteTitleLabel;

  /// No description provided for @noteContentLabel.
  ///
  /// In uz, this message translates to:
  /// **'Matn'**
  String get noteContentLabel;

  /// No description provided for @noteUrlLabel.
  ///
  /// In uz, this message translates to:
  /// **'Havola'**
  String get noteUrlLabel;

  /// No description provided for @noteTagsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Teg qo‘shish'**
  String get noteTagsLabel;

  /// No description provided for @noteTagAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘shish'**
  String get noteTagAdd;

  /// No description provided for @noteTypeText.
  ///
  /// In uz, this message translates to:
  /// **'Qayd'**
  String get noteTypeText;

  /// No description provided for @noteTypeLink.
  ///
  /// In uz, this message translates to:
  /// **'Havola'**
  String get noteTypeLink;

  /// No description provided for @notePin.
  ///
  /// In uz, this message translates to:
  /// **'Tepaga qadash'**
  String get notePin;

  /// No description provided for @noteUnpin.
  ///
  /// In uz, this message translates to:
  /// **'Qadashni olish'**
  String get noteUnpin;

  /// No description provided for @notePinned.
  ///
  /// In uz, this message translates to:
  /// **'Qadalgan'**
  String get notePinned;

  /// No description provided for @noteEmptyError.
  ///
  /// In uz, this message translates to:
  /// **'Sarlavha yoki matn kiriting'**
  String get noteEmptyError;

  /// No description provided for @noteUrlInvalid.
  ///
  /// In uz, this message translates to:
  /// **'To‘g‘ri havola kiriting (https://…)'**
  String get noteUrlInvalid;

  /// No description provided for @noteDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qayd o‘chirilsinmi?'**
  String get noteDeleteTitle;

  /// No description provided for @noteDeleteBody.
  ///
  /// In uz, this message translates to:
  /// **'Qayd ro‘yxatdan va qidiruvdan olib tashlanadi.'**
  String get noteDeleteBody;

  /// No description provided for @accountMenu.
  ///
  /// In uz, this message translates to:
  /// **'Hisob va tarif'**
  String get accountMenu;

  /// No description provided for @accountTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisob'**
  String get accountTitle;

  /// No description provided for @profileEdit.
  ///
  /// In uz, this message translates to:
  /// **'Profilni tahrirlash'**
  String get profileEdit;

  /// No description provided for @profileCurrency.
  ///
  /// In uz, this message translates to:
  /// **'Asosiy valyuta'**
  String get profileCurrency;

  /// No description provided for @profileTimezone.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt mintaqasi'**
  String get profileTimezone;

  /// No description provided for @profileSaved.
  ///
  /// In uz, this message translates to:
  /// **'Saqlandi'**
  String get profileSaved;

  /// No description provided for @passwordChange.
  ///
  /// In uz, this message translates to:
  /// **'Parolni almashtirish'**
  String get passwordChange;

  /// No description provided for @passwordCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Joriy parol'**
  String get passwordCurrent;

  /// No description provided for @passwordNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol'**
  String get passwordNew;

  /// No description provided for @passwordChanged.
  ///
  /// In uz, this message translates to:
  /// **'Parol o‘zgardi. Boshqa qurilmalardan chiqildi.'**
  String get passwordChanged;

  /// No description provided for @sessionsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faol qurilmalar'**
  String get sessionsTitle;

  /// No description provided for @sessionsCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Shu qurilma'**
  String get sessionsCurrent;

  /// No description provided for @sessionsRevoke.
  ///
  /// In uz, this message translates to:
  /// **'Chiqarish'**
  String get sessionsRevoke;

  /// No description provided for @sessionsRevokeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qurilma chiqarilsinmi?'**
  String get sessionsRevokeTitle;

  /// No description provided for @sessionsRevokeBody.
  ///
  /// In uz, this message translates to:
  /// **'{name} qayta kirishi kerak bo‘ladi.'**
  String sessionsRevokeBody(String name);

  /// No description provided for @sessionsLastSeen.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi faollik: {date}'**
  String sessionsLastSeen(String date);

  /// No description provided for @sessionsUnknownDevice.
  ///
  /// In uz, this message translates to:
  /// **'Noma\'lum qurilma'**
  String get sessionsUnknownDevice;

  /// No description provided for @planTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tarif'**
  String get planTitle;

  /// No description provided for @plansTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tariflar'**
  String get plansTitle;

  /// No description provided for @planCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Joriy tarif'**
  String get planCurrent;

  /// No description provided for @planChoose.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash'**
  String get planChoose;

  /// No description provided for @planPerMonth.
  ///
  /// In uz, this message translates to:
  /// **'{price} / oy'**
  String planPerMonth(String price);

  /// No description provided for @planFree.
  ///
  /// In uz, this message translates to:
  /// **'Bepul'**
  String get planFree;

  /// No description provided for @planUnlimited.
  ///
  /// In uz, this message translates to:
  /// **'cheksiz'**
  String get planUnlimited;

  /// No description provided for @planFeatureHabits.
  ///
  /// In uz, this message translates to:
  /// **'Odatlar va streak'**
  String get planFeatureHabits;

  /// No description provided for @planFeatureMemory.
  ///
  /// In uz, this message translates to:
  /// **'Xotira: qaydlar va AI qidiruv'**
  String get planFeatureMemory;

  /// No description provided for @planFeatureVoice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli yordamchi'**
  String get planFeatureVoice;

  /// No description provided for @planFeatureAnalytics.
  ///
  /// In uz, this message translates to:
  /// **'Kengaytirilgan tahlil'**
  String get planFeatureAnalytics;

  /// No description provided for @planLimitGoals.
  ///
  /// In uz, this message translates to:
  /// **'Faol maqsadlar: {count}'**
  String planLimitGoals(String count);

  /// No description provided for @planLimitAi.
  ///
  /// In uz, this message translates to:
  /// **'AI xabarlar: kuniga {count}'**
  String planLimitAi(String count);

  /// No description provided for @planLimitAnalytics.
  ///
  /// In uz, this message translates to:
  /// **'Tahlil tarixi: {count} oy'**
  String planLimitAnalytics(String count);

  /// No description provided for @planSeePlans.
  ///
  /// In uz, this message translates to:
  /// **'Tariflarni ko‘rish'**
  String get planSeePlans;

  /// No description provided for @exportTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumotlarimni yuklab olish'**
  String get exportTitle;

  /// No description provided for @exportBody.
  ///
  /// In uz, this message translates to:
  /// **'Barcha ma\'lumotlaringiz ZIP arxivda (JSON + CSV). Havola 24 soat amal qiladi.'**
  String get exportBody;

  /// No description provided for @exportStart.
  ///
  /// In uz, this message translates to:
  /// **'Arxiv tayyorlash'**
  String get exportStart;

  /// No description provided for @exportPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlanmoqda…'**
  String get exportPreparing;

  /// No description provided for @exportDownload.
  ///
  /// In uz, this message translates to:
  /// **'Yuklab olish'**
  String get exportDownload;

  /// No description provided for @exportFailed.
  ///
  /// In uz, this message translates to:
  /// **'Arxivni tayyorlab bo‘lmadi. Qayta urinib ko‘ring.'**
  String get exportFailed;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobni o‘chirish'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In uz, this message translates to:
  /// **'Hisob va barcha ma\'lumotlar 30 kundan keyin butunlay o‘chiriladi. Shu muddat ichida bekor qilish mumkin. Boshqa qurilmalardan chiqiladi.'**
  String get deleteAccountBody;

  /// No description provided for @deletionPending.
  ///
  /// In uz, this message translates to:
  /// **'Hisob {date} kuni o‘chiriladi.'**
  String deletionPending(String date);

  /// No description provided for @deletionRestore.
  ///
  /// In uz, this message translates to:
  /// **'O‘chirishni bekor qilish'**
  String get deletionRestore;

  /// No description provided for @deletionRestored.
  ///
  /// In uz, this message translates to:
  /// **'Hisob tiklandi'**
  String get deletionRestored;

  /// No description provided for @recurringTitle.
  ///
  /// In uz, this message translates to:
  /// **'Takroriy to‘lovlar'**
  String get recurringTitle;

  /// No description provided for @recurringNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi takroriy to‘lov'**
  String get recurringNew;

  /// No description provided for @recurringEdit.
  ///
  /// In uz, this message translates to:
  /// **'Takroriy to‘lov'**
  String get recurringEdit;

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Takroriy to‘lov yo‘q'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Internet, ijara, maosh — bir marta kiriting, Kunim o‘zi yozib qo‘yadi yoki eslatadi.'**
  String get recurringEmptyBody;

  /// No description provided for @recurringFrequency.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlanishi'**
  String get recurringFrequency;

  /// No description provided for @recurringDaily.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni'**
  String get recurringDaily;

  /// No description provided for @recurringWeekly.
  ///
  /// In uz, this message translates to:
  /// **'Har hafta'**
  String get recurringWeekly;

  /// No description provided for @recurringMonthly.
  ///
  /// In uz, this message translates to:
  /// **'Har oy'**
  String get recurringMonthly;

  /// No description provided for @recurringYearly.
  ///
  /// In uz, this message translates to:
  /// **'Har yil'**
  String get recurringYearly;

  /// No description provided for @recurringStarts.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi to‘lov sanasi'**
  String get recurringStarts;

  /// No description provided for @recurringEnds.
  ///
  /// In uz, this message translates to:
  /// **'Tugash sanasi'**
  String get recurringEnds;

  /// No description provided for @recurringNoEnd.
  ///
  /// In uz, this message translates to:
  /// **'Muddatsiz'**
  String get recurringNoEnd;

  /// No description provided for @recurringAuto.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik yozib qo‘yish'**
  String get recurringAuto;

  /// No description provided for @recurringAutoHint.
  ///
  /// In uz, this message translates to:
  /// **'O‘chiq bo‘lsa, faqat eslatma keladi'**
  String get recurringAutoHint;

  /// No description provided for @recurringNext.
  ///
  /// In uz, this message translates to:
  /// **'Keyingisi: {date}'**
  String recurringNext(String date);

  /// No description provided for @recurringPaused.
  ///
  /// In uz, this message translates to:
  /// **'To‘xtatilgan'**
  String get recurringPaused;

  /// No description provided for @recurringPause.
  ///
  /// In uz, this message translates to:
  /// **'To‘xtatish'**
  String get recurringPause;

  /// No description provided for @recurringResume.
  ///
  /// In uz, this message translates to:
  /// **'Davom ettirish'**
  String get recurringResume;

  /// No description provided for @recurringDeleteBody.
  ///
  /// In uz, this message translates to:
  /// **'Oldin yozilgan tranzaksiyalar o‘chirilmaydi.'**
  String get recurringDeleteBody;

  /// No description provided for @habitsOfflineCopy.
  ///
  /// In uz, this message translates to:
  /// **'Internet yo‘q: oxirgi saqlangan holat. Belgilashlar aloqa tiklanganda yuboriladi.'**
  String get habitsOfflineCopy;

  /// No description provided for @syncEntityHabitLogs.
  ///
  /// In uz, this message translates to:
  /// **'Odat belgisi'**
  String get syncEntityHabitLogs;

  /// No description provided for @assistantUsingTools.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumotlaringizni tekshiryapman…'**
  String get assistantUsingTools;

  /// No description provided for @assistantConnectionLost.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa uzildi. Suhbat serverdan qayta yuklandi.'**
  String get assistantConnectionLost;

  /// No description provided for @noteNewText.
  ///
  /// In uz, this message translates to:
  /// **'Matn yoki havola'**
  String get noteNewText;

  /// No description provided for @noteNewDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yoki rasm'**
  String get noteNewDocument;

  /// No description provided for @noteNewVoice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli qayd'**
  String get noteNewVoice;

  /// No description provided for @noteTypeVoice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli qayd'**
  String get noteTypeVoice;

  /// No description provided for @noteTypeDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get noteTypeDocument;

  /// No description provided for @noteUploading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda…'**
  String get noteUploading;

  /// No description provided for @noteFileOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochish'**
  String get noteFileOpen;

  /// No description provided for @noteFilePlay.
  ///
  /// In uz, this message translates to:
  /// **'Tinglash'**
  String get noteFilePlay;

  /// No description provided for @noteFileTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl {limit} dan katta bo‘lmasligi kerak'**
  String noteFileTooBig(String limit);

  /// No description provided for @voiceRecording.
  ///
  /// In uz, this message translates to:
  /// **'Yozilmoqda'**
  String get voiceRecording;

  /// No description provided for @voiceSave.
  ///
  /// In uz, this message translates to:
  /// **'Tugatish va saqlash'**
  String get voiceSave;

  /// No description provided for @voiceMicDenied.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonga ruxsat berilmagan. Uni telefon sozlamalaridan yoqing.'**
  String get voiceMicDenied;

  /// No description provided for @voiceEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv bo‘sh chiqdi. Qaytadan urinib ko‘ring.'**
  String get voiceEmpty;

  /// No description provided for @assistantListening.
  ///
  /// In uz, this message translates to:
  /// **'Gapiring…'**
  String get assistantListening;

  /// No description provided for @assistantVoiceStart.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz bilan yozish'**
  String get assistantVoiceStart;

  /// No description provided for @assistantVoiceStop.
  ///
  /// In uz, this message translates to:
  /// **'To‘xtatish'**
  String get assistantVoiceStop;

  /// No description provided for @assistantVoiceUpgrade.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli yordamchi Pro tarifida.'**
  String get assistantVoiceUpgrade;

  /// No description provided for @assistantVoiceUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu qurilmada nutqni aniqlash xizmati yo‘q.'**
  String get assistantVoiceUnavailable;

  /// No description provided for @assistantVoiceLanguageMissing.
  ///
  /// In uz, this message translates to:
  /// **'Telefoningizda bu til uchun nutqni aniqlash o‘rnatilmagan — qurilma tili ishlatiladi.'**
  String get assistantVoiceLanguageMissing;

  /// No description provided for @assistantSpeak.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz chiqarib o‘qish'**
  String get assistantSpeak;

  /// No description provided for @assistantSpeakStop.
  ///
  /// In uz, this message translates to:
  /// **'O‘qishni to‘xtatish'**
  String get assistantSpeakStop;

  /// No description provided for @assistantSpeakLanguageMissing.
  ///
  /// In uz, this message translates to:
  /// **'Telefoningizda bu til uchun ovoz o‘rnatilmagan — javob qurilma ovozida o‘qiladi.'**
  String get assistantSpeakLanguageMissing;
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
