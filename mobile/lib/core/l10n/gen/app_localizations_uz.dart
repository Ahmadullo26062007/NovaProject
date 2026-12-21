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

  @override
  String get onboardingMoneyTitle => 'Pulingiz nazoratda';

  @override
  String get onboardingMoneyBody => 'Kirim, chiqim, qarzlar va byudjet — barchasi bir joyda, aniq hisob bilan.';

  @override
  String get onboardingPlanTitle => 'Kuningizni rejalang';

  @override
  String get onboardingPlanBody => 'Vazifalar, takrorlanuvchi ishlar va eslatmalar sizni kerakli vaqtda ogohlantiradi.';

  @override
  String get onboardingGoalsTitle => 'Maqsadlarga yeting';

  @override
  String get onboardingGoalsBody => 'Katta maqsadni bosqichlarga bo‘ling, AI yordamchi esa har qadamda maslahat beradi.';

  @override
  String get onboardingStart => 'Boshlash';

  @override
  String get onboardingHaveAccount => 'Hisobim bor';

  @override
  String get next => 'Keyingi';

  @override
  String get skip => 'O‘tkazib yuborish';

  @override
  String get forgotPasswordLink => 'Parolni unutdingizmi?';

  @override
  String get noAccountPrompt => 'Hisobingiz yo‘qmi?';

  @override
  String get registerLink => 'Ro‘yxatdan o‘tish';

  @override
  String get haveAccountPrompt => 'Hisobingiz bormi?';

  @override
  String get registerTitle => 'Hisob yaratish';

  @override
  String get registerSubtitle => 'Bir necha soniyada boshlang';

  @override
  String get nameLabel => 'Ismingiz';

  @override
  String get passwordRulesHint => 'Kamida 8 belgi, harf va raqam';

  @override
  String get passwordTooWeak => 'Kamida 8 belgi: harf va raqam bo‘lsin';

  @override
  String get identifierInvalid => 'To‘g‘ri email yoki +998 bilan telefon kiriting';

  @override
  String get nameTooShort => 'Ism kamida 2 harf bo‘lsin';

  @override
  String get registerButton => 'Davom etish';

  @override
  String get termsNote => 'Davom etish orqali foydalanish shartlari va maxfiylik siyosatiga rozilik bildirasiz.';

  @override
  String get otpTitle => 'Kodni kiriting';

  @override
  String otpSentEmail(String target) {
    return '$target manziliga 6 xonali kod yubordik';
  }

  @override
  String otpSentSms(String target) {
    return '$target raqamiga SMS orqali 6 xonali kod yubordik';
  }

  @override
  String otpResendIn(int seconds) {
    return 'Qayta yuborish: $seconds s';
  }

  @override
  String get otpResend => 'Kodni qayta yuborish';

  @override
  String get otpResent => 'Yangi kod yuborildi';

  @override
  String get otpVerify => 'Tasdiqlash';

  @override
  String get otpCodeLabel => 'Tasdiqlash kodi';

  @override
  String get otpCodeInvalid => '6 xonali kodni kiriting';

  @override
  String get otpWrongAccount => 'Boshqa ma’lumot kiritish';

  @override
  String get forgotTitle => 'Parolni tiklash';

  @override
  String get forgotSubtitle => 'Email yoki telefoningizni kiriting — tasdiqlash kodini yuboramiz.';

  @override
  String get sendCode => 'Kod yuborish';

  @override
  String get resetTitle => 'Yangi parol';

  @override
  String resetSubtitle(String target) {
    return '$target ga yuborilgan kodni va yangi parolni kiriting';
  }

  @override
  String get newPasswordLabel => 'Yangi parol';

  @override
  String get resetButton => 'Parolni saqlash';

  @override
  String get resetDone => 'Parol yangilandi. Endi yangi parol bilan kiring.';

  @override
  String get back => 'Orqaga';

  @override
  String get monthSummaryTitle => 'Shu oy';

  @override
  String get incomeLabel => 'Kirim';

  @override
  String get expenseLabel => 'Chiqim';

  @override
  String get netLabel => 'Sof qoldiq';

  @override
  String expenseLessThanLastMonth(String percent) {
    return 'O‘tgan oyning shu davriga qaraganda $percent kam';
  }

  @override
  String expenseMoreThanLastMonth(String percent) {
    return 'O‘tgan oyning shu davriga qaraganda $percent ko‘p';
  }

  @override
  String get expenseSameAsLastMonth => 'O‘tgan oy bilan bir xil';

  @override
  String get todayTasksTitle => 'Bugungi vazifalar';

  @override
  String tasksProgress(int done, int total) {
    return '$done/$total bajarildi';
  }

  @override
  String overdueTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ta muddati o‘tgan', one: '1 ta muddati o‘tgan');
    return '$_temp0';
  }

  @override
  String get noTasksToday => 'Bugunga vazifa yo‘q. Dam oling yoki yangisini qo‘shing.';

  @override
  String get openPlanner => 'Rejani ochish';

  @override
  String get upcomingPaymentsTitle => 'Yaqin to‘lovlar';

  @override
  String get noUpcomingPayments => 'Keyingi 7 kunda to‘lov yo‘q.';

  @override
  String get today => 'Bugun';

  @override
  String get tomorrow => 'Ertaga';

  @override
  String get debtPayment => 'Qarz';

  @override
  String get goalsTitle => 'Maqsadlar';

  @override
  String get noActiveGoals => 'Faol maqsad yo‘q. Birinchisini qo‘shing.';

  @override
  String goalDue(String date) {
    return 'Muddat: $date';
  }

  @override
  String get insightsTitle => 'Maslahatlar';

  @override
  String get customizeDashboard => 'Dashboardni sozlash';

  @override
  String get customizeHint => 'Ushlab sudrab tartibini o‘zgartiring, kerakmasini o‘chiring.';

  @override
  String get save => 'Saqlash';

  @override
  String get saved => 'Saqlandi';

  @override
  String get widgetBalance => 'Umumiy balans';

  @override
  String get widgetMonthSummary => 'Oy xulosasi';

  @override
  String get widgetTodayTasks => 'Bugungi vazifalar';

  @override
  String get widgetUpcomingPayments => 'Yaqin to‘lovlar';

  @override
  String get widgetGoals => 'Maqsadlar';

  @override
  String get widgetHabits => 'Odatlar';

  @override
  String get widgetInsights => 'Maslahatlar';

  @override
  String get nothingToShow => 'Barcha bloklar o‘chirilgan. Ularni sozlamalardan yoqing.';

  @override
  String get taskUpdateFailed => 'Vazifani yangilab bo‘lmadi';
}
