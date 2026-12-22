// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appName => 'Kunim';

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

  @override
  String get tabTransactions => 'Amallar';

  @override
  String get tabWallets => 'Hamyonlar';

  @override
  String get tabBudgets => 'Byudjet';

  @override
  String get tabDebts => 'Qarzlar';

  @override
  String get add => 'Qo‘shish';

  @override
  String get edit => 'Tahrirlash';

  @override
  String get delete => 'O‘chirish';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get confirmDeleteTitle => 'O‘chirilsinmi?';

  @override
  String get confirmDeleteTransaction => 'Bu amal o‘chiriladi va hamyon balansi qayta hisoblanadi.';

  @override
  String get deleted => 'O‘chirildi';

  @override
  String get typeExpense => 'Chiqim';

  @override
  String get typeIncome => 'Kirim';

  @override
  String get typeTransfer => 'O‘tkazma';

  @override
  String get allTypes => 'Hammasi';

  @override
  String get searchNotes => 'Izoh bo‘yicha qidirish';

  @override
  String get amountLabel => 'Summa';

  @override
  String get amountInvalid => 'Summani to‘g‘ri kiriting';

  @override
  String get walletLabel => 'Hamyon';

  @override
  String get fromWalletLabel => 'Qaysi hamyondan';

  @override
  String get toWalletLabel => 'Qaysi hamyonga';

  @override
  String get sameWalletError => 'Boshqa hamyonni tanlang';

  @override
  String receivedAmountLabel(String currency) {
    return 'Tushadigan summa ($currency)';
  }

  @override
  String get categoryLabel => 'Kategoriya';

  @override
  String get noCategory => 'Kategoriyasiz';

  @override
  String get newCategory => 'Yangi kategoriya';

  @override
  String get categoryNameLabel => 'Kategoriya nomi';

  @override
  String get dateLabel => 'Sana';

  @override
  String get noteLabel => 'Izoh';

  @override
  String get newTransaction => 'Yangi amal';

  @override
  String get editTransaction => 'Amalni tahrirlash';

  @override
  String get managedByDebtNote => 'Bu amal qarz orqali yaratilgan — uni «Qarzlar» bo‘limida o‘zgartiring.';

  @override
  String get conflictReloaded => 'Ma\'lumot boshqa qurilmada o‘zgargan. Yangilangan holat yuklandi.';

  @override
  String get noTransactionsTitle => 'Hali amal yo‘q';

  @override
  String get noTransactionsBody => 'Birinchi kirim yoki chiqimingizni qo‘shing.';

  @override
  String get noResults => 'Hech narsa topilmadi';

  @override
  String get loadMoreFailed => 'Yuklab bo‘lmadi. Qayta urinish';

  @override
  String transferTo(String name) {
    return '→ $name';
  }

  @override
  String get walletTypeCash => 'Naqd';

  @override
  String get walletTypeCard => 'Karta';

  @override
  String get walletTypeBank => 'Bank hisobi';

  @override
  String get walletTypeSavings => 'Jamg‘arma';

  @override
  String get walletTypeOther => 'Boshqa';

  @override
  String get newWallet => 'Yangi hamyon';

  @override
  String get editWallet => 'Hamyonni tahrirlash';

  @override
  String get walletNameLabel => 'Nomi';

  @override
  String get walletTypeLabel => 'Turi';

  @override
  String get currencyLabel => 'Valyuta';

  @override
  String get initialBalanceLabel => 'Boshlang‘ich balans';

  @override
  String get includeInTotalLabel => 'Umumiy balansga qo‘shish';

  @override
  String get archivedLabel => 'Arxivlangan';

  @override
  String get archive => 'Arxivlash';

  @override
  String get walletHasTransactions => 'Bu hamyonda amallar bor, uni o‘chirib bo‘lmaydi. Arxivlansinmi? Tarix saqlanib qoladi.';

  @override
  String get noWalletsTitle => 'Hamyon yo‘q';

  @override
  String get noWalletsBody => 'Naqd pul, karta yoki jamg‘arma uchun hamyon yarating.';

  @override
  String get needWalletFirst => 'Avval hamyon yarating';

  @override
  String get budgetAllSpending => 'Barcha xarajatlar';

  @override
  String get newBudget => 'Yangi byudjet';

  @override
  String get editBudget => 'Byudjetni tahrirlash';

  @override
  String get monthlyLimitLabel => 'Oylik limit';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent / $limit';
  }

  @override
  String budgetRemaining(String amount) {
    return 'Qoldi: $amount';
  }

  @override
  String budgetOverspent(String amount) {
    return 'Oshib ketdi: $amount';
  }

  @override
  String get noBudgetsTitle => 'Byudjet yo‘q';

  @override
  String get noBudgetsBody => 'Kategoriya yoki umumiy xarajatlar uchun oylik limit qo‘ying.';

  @override
  String get debtLent => 'Men qarz berdim';

  @override
  String get debtBorrowed => 'Men qarz oldim';

  @override
  String get debtOpen => 'Ochiq';

  @override
  String get debtPaid => 'Yopilgan';

  @override
  String get newDebt => 'Yangi qarz';

  @override
  String get counterpartyLabel => 'Kim bilan';

  @override
  String get dueDateLabel => 'Qaytarish muddati';

  @override
  String get optional => 'ixtiyoriy';

  @override
  String get debtWalletHint => 'Hamyon tanlansa, pul harakati ham yoziladi';

  @override
  String get noWallet => 'Hamyonsiz';

  @override
  String debtRemaining(String amount) {
    return 'Qoldiq: $amount';
  }

  @override
  String debtDue(String date) {
    return 'Muddat: $date';
  }

  @override
  String get recordPayment => 'To‘lov qo‘shish';

  @override
  String paymentAmountHint(String amount) {
    return 'Ko‘pi bilan $amount';
  }

  @override
  String get noDebtsTitle => 'Qarz yo‘q';

  @override
  String get noDebtsBody => 'Kimga qarz berganingiz yoki kimdan olganingizni yozib boring.';

  @override
  String get chooseCategory => 'Kategoriyani tanlang';

  @override
  String get tabDay => 'Kun';

  @override
  String get tabWeek => 'Hafta';

  @override
  String get tabMonth => 'Oy';

  @override
  String get newTask => 'Yangi vazifa';

  @override
  String get editTask => 'Vazifani tahrirlash';

  @override
  String get taskTitleLabel => 'Nima qilish kerak?';

  @override
  String get descriptionLabel => 'Tavsif';

  @override
  String get priorityLabel => 'Muhimlik';

  @override
  String get priorityLow => 'Past';

  @override
  String get priorityMedium => 'O‘rta';

  @override
  String get priorityHigh => 'Yuqori';

  @override
  String get priorityUrgent => 'Shoshilinch';

  @override
  String get timeLabel => 'Vaqt';

  @override
  String get noTime => 'Kun bo‘yi';

  @override
  String get noDate => 'Sanasiz';

  @override
  String get clear => 'Tozalash';

  @override
  String get repeatLabel => 'Takrorlash';

  @override
  String get repeatNone => 'Takrorlanmaydi';

  @override
  String get repeatDaily => 'Har kuni';

  @override
  String get repeatWeekly => 'Har hafta';

  @override
  String get repeatMonthly => 'Har oy';

  @override
  String get repeatNeedsDate => 'Takrorlash uchun sanani tanlang';

  @override
  String get reminderLabel => 'Eslatma';

  @override
  String get reminderNone => 'Yo‘q';

  @override
  String get reminderAtTime => 'O‘z vaqtida';

  @override
  String get reminder10m => '10 daqiqa oldin';

  @override
  String get reminder1h => '1 soat oldin';

  @override
  String get reminder1d => '1 kun oldin';

  @override
  String get reminderNeedsTime => 'Eslatma uchun vaqtni tanlang';

  @override
  String get reminderFailed => 'Vazifa saqlandi, lekin eslatma qo‘yilmadi';

  @override
  String get overdueTitle => 'Muddati o‘tgan';

  @override
  String get plannedPayments => 'Rejadagi to‘lovlar';

  @override
  String get dayEmptyTitle => 'Bu kunga vazifa yo‘q';

  @override
  String get dayEmptyBody => 'Yangi vazifa qo‘shing yoki kunni erkin qoldiring.';

  @override
  String get weekEmpty => 'Bu haftaga reja yo‘q';

  @override
  String get scopeTitle => 'Takrorlanuvchi vazifa';

  @override
  String get scopeEditMessage => 'O‘zgarish qaysi vazifalarga tegishli?';

  @override
  String get scopeDeleteMessage => 'Nimani o‘chiramiz?';

  @override
  String get scopeSingle => 'Faqat shu kun';

  @override
  String get scopeSeries => 'Butun seriya';

  @override
  String get confirmDeleteTask => 'Vazifa o‘chiriladi.';

  @override
  String get recurringBadge => 'Takrorlanadi';

  @override
  String get goalLabel => 'Maqsad';

  @override
  String get noGoal => 'Maqsadga bog‘lanmagan';

  @override
  String get previousPeriod => 'Oldingi';

  @override
  String get nextPeriod => 'Keyingi';

  @override
  String tasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ta vazifa', zero: 'Vazifa yo‘q');
    return '$_temp0';
  }

  @override
  String get goalsTabActive => 'Faol';

  @override
  String get goalsTabCompleted => 'Yakunlangan';

  @override
  String get goalsTabArchived => 'Arxiv';

  @override
  String get newGoal => 'Yangi maqsad';

  @override
  String get editGoal => 'Maqsadni tahrirlash';

  @override
  String get goalTitleLabel => 'Maqsad nomi';

  @override
  String get goalTypeLabel => 'Turi';

  @override
  String get goalTypeFinancial => 'Moliyaviy';

  @override
  String get goalTypeHabit => 'Odat';

  @override
  String get goalTypeLearning => 'O‘qish';

  @override
  String get goalTypeGeneral => 'Umumiy';

  @override
  String get progressModeLabel => 'Progress qanday o‘lchanadi?';

  @override
  String get modeAmount => 'Summa';

  @override
  String get modeMilestones => 'Bosqichlar';

  @override
  String get modeManual => 'Qo‘lda';

  @override
  String get targetAmountLabel => 'Maqsad summasi';

  @override
  String get savingsWalletLabel => 'Jamg‘arma hamyoni';

  @override
  String get savingsWalletHint => '«Pul qo‘shish» shu hamyonga o‘tkazma qiladi';

  @override
  String get targetDateLabel => 'Muddat';

  @override
  String get colorLabel => 'Rang';

  @override
  String get noGoalsTitle => 'Hali maqsad yo‘q';

  @override
  String get noGoalsBody => 'Katta maqsad qo‘ying — Kunim uni bosqichlarga bo‘lib, sur\'atingizni kuzatadi.';

  @override
  String get noGoalsInTab => 'Bu yerda hozircha hech narsa yo‘q';

  @override
  String get paceOnTrack => 'Rejada';

  @override
  String get paceBehind => 'Ortda qolmoqda';

  @override
  String get paceOverdue => 'Muddati o‘tgan';

  @override
  String get targetReached => 'Maqsadga yetildi!';

  @override
  String get contribute => 'Pul qo‘shish';

  @override
  String get contributeTitle => 'Maqsadga pul qo‘shish';

  @override
  String get contributeNeedsWallet => 'Pul qo‘shish uchun maqsadga jamg‘arma hamyonini biriktiring';

  @override
  String get noSourceWallets => 'Shu valyutadagi boshqa hamyon yo‘q';

  @override
  String get milestonesTitle => 'Bosqichlar';

  @override
  String get addMilestone => 'Bosqich qo‘shish';

  @override
  String get milestoneHint => 'Yangi bosqich';

  @override
  String get noMilestones => 'Maqsadni kichik qadamlarga bo‘ling';

  @override
  String get linkedTasksTitle => 'Vazifalar';

  @override
  String get noTasksForGoal => 'Bu maqsadga bog‘langan vazifa yo‘q';

  @override
  String get markCompleted => 'Yakunlandi deb belgilash';

  @override
  String get reactivate => 'Qayta faollashtirish';

  @override
  String get confirmDeleteGoal => 'Maqsad o‘chiriladi. Bog‘langan vazifa va amallar saqlanib qoladi, faqat maqsaddan ajratiladi.';

  @override
  String get goalCompletedNote => 'Tabriklaymiz! Maqsad yakunlandi.';

  @override
  String get moreActions => 'Boshqa amallar';

  @override
  String manualProgressLabel(int percent) {
    return 'Bajarilganlik: $percent%';
  }

  @override
  String requiredPerMonth(String amount) {
    return 'Oyiga $amount kerak';
  }

  @override
  String contributed(String amount) {
    return '$amount qo‘shildi';
  }

  @override
  String amountOfTarget(String current, String target) {
    return '$current / $target';
  }

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count kun qoldi', zero: 'Bugun muddat');
    return '$_temp0';
  }

  @override
  String get assistantNewChat => 'Yangi suhbat';

  @override
  String get assistantHistory => 'Suhbatlar';

  @override
  String get assistantInputHint => 'Xabar yozing…';

  @override
  String get assistantSend => 'Yuborish';

  @override
  String get assistantEmptyTitle => 'Nimadan boshlaymiz?';

  @override
  String get assistantEmptyBody =>
      'Xarajat yozing, vazifa qo‘shing yoki balansni so‘rang. Hech narsa siz tasdiqlamaguningizcha o‘zgarmaydi.';

  @override
  String get assistantSuggestBalance => 'Balansim qancha?';

  @override
  String get assistantSuggestSpending => 'Shu oy nimaga ko‘p sarfladim?';

  @override
  String get assistantSuggestTask => 'Ertaga soat 10 da shifokorga borishni eslat';

  @override
  String get assistantThinking => 'O‘ylayapman…';

  @override
  String assistantUsage(int used, int limit) {
    return 'Bugun $used/$limit';
  }

  @override
  String get assistantLimitReached => 'Bugungi AI xabarlar limiti tugadi. Ertaga davom etishingiz yoki tarifni oshirishingiz mumkin.';

  @override
  String get assistantUnavailable => 'AI hozir javob bera olmadi. Xabaringiz saqlanib qoldi — qayta yuboring.';

  @override
  String get assistantNoHistory => 'Hali suhbatlar yo‘q';

  @override
  String get assistantUntitled => 'Nomsiz suhbat';

  @override
  String get assistantDeleteTitle => 'Suhbat o‘chirilsinmi?';

  @override
  String get assistantDeleteBody => 'Suhbat tarixdan o‘chadi. Tasdiqlangan amallar o‘z joyida qoladi.';

  @override
  String get actionConfirm => 'Tasdiqlash';

  @override
  String get actionReject => 'Bekor qilish';

  @override
  String get actionEditTitle => 'Taklifni tahrirlash';

  @override
  String get actionExecuted => 'Bajarildi';

  @override
  String get actionRejected => 'Bekor qilindi';

  @override
  String get actionExpired => 'Muddati o‘tdi';

  @override
  String get actionFailed => 'Bajarilmadi';

  @override
  String get actionToolTransaction => 'Tranzaksiya';

  @override
  String get actionToolTask => 'Yangi vazifa';

  @override
  String get actionToolCompleteTask => 'Vazifani yakunlash';

  @override
  String get actionToolContribute => 'Maqsadga hissa';

  @override
  String get actionToolOther => 'Amal';

  @override
  String get actionNeedsConfirm => 'Tasdiqlashingizni kutmoqda';

  @override
  String get notificationsTitle => 'Bildirishnomalar';

  @override
  String get notificationsMarkAllRead => 'Hammasini o‘qilgan deb belgilash';

  @override
  String get notificationsEmptyTitle => 'Hozircha bildirishnoma yo‘q';

  @override
  String get notificationsEmptyBody => 'Eslatmalar, byudjet ogohlantirishlari va to‘lov kunlari shu yerda chiqadi.';

  @override
  String notificationsUnread(int count) {
    return '$count ta o‘qilmagan';
  }

  @override
  String get notificationsEnabledLabel => 'Push bildirishnomalar';

  @override
  String get notificationsEnabledHint => 'O‘chirilsa ham xabarlar tarixda qoladi';

  @override
  String get quietHoursLabel => 'Sokin soatlar';

  @override
  String get quietHoursOff => 'O‘chiq';

  @override
  String quietHoursRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get quietHoursHint => 'Bu vaqtda push kelmaydi';

  @override
  String get quietHoursFrom => 'Boshlanishi';

  @override
  String get quietHoursTo => 'Tugashi';

  @override
  String get quietHoursClear => 'Olib tashlash';

  @override
  String get savedOffline => 'Internet yo‘q — saqlandi, aloqa tiklanganda yuboriladi';

  @override
  String get syncTitle => 'Sinxronlash';

  @override
  String syncPending(int count) {
    return 'Yuborilishi kutilmoqda: $count';
  }

  @override
  String get syncAllSynced => 'Hammasi sinxronlangan';

  @override
  String syncLastSynced(String time) {
    return 'Oxirgi sinxronlash: $time';
  }

  @override
  String get syncOffline => 'Server bilan aloqa yo‘q. O‘zgarishlar qurilmada saqlanadi.';

  @override
  String get syncNow => 'Hozir sinxronlash';

  @override
  String get syncConflictsTitle => 'Hal qilinishi kerak';

  @override
  String get syncConflictChanged => 'Bu yozuv boshqa qurilmada ham o‘zgartirilgan';

  @override
  String get syncConflictDeleted => 'Bu yozuv boshqa qurilmada o‘chirilgan';

  @override
  String get syncConflictRejected => 'Server bu o‘zgarishni qabul qilmadi';

  @override
  String get syncMine => 'Mening versiyam';

  @override
  String get syncServer => 'Serverdagi';

  @override
  String get syncKeepServer => 'Serverdagisi qolsin';

  @override
  String get syncKeepMine => 'Meniki qolsin';

  @override
  String get syncDiscard => 'Bekor qilish';

  @override
  String get syncEntityTransactions => 'Tranzaksiya';

  @override
  String get syncEntityTasks => 'Vazifa';

  @override
  String get syncEntityGoals => 'Maqsad';

  @override
  String get habitsTitle => 'Odatlar';

  @override
  String get habitsEmptyTitle => 'Birinchi odatingizni qo‘shing';

  @override
  String get habitsEmptyBody => 'Har kuni kichik qadam — katta natija. Belgilab boring, streak o‘sib boradi.';

  @override
  String get habitsUpgrade => 'Odatlar Plus va Pro tariflarida. Eski odatlaringizni ko‘rish va o‘chirish mumkin.';

  @override
  String get habitsArchived => 'Arxiv';

  @override
  String get habitNew => 'Yangi odat';

  @override
  String get habitEdit => 'Odatni tahrirlash';

  @override
  String get habitName => 'Nomi';

  @override
  String get habitDaily => 'Har kuni';

  @override
  String get habitWeekly => 'Tanlangan kunlari';

  @override
  String get habitWeekdaysRequired => 'Kamida bitta kunni tanlang';

  @override
  String get habitTarget => 'Kuniga necha marta';

  @override
  String get habitReminder => 'Eslatma';

  @override
  String get habitNoReminder => 'Yo‘q';

  @override
  String get habitAppearance => 'Belgi va rang';

  @override
  String habitStreakDays(int count) {
    return '$count kun';
  }

  @override
  String get habitCurrentStreak => 'Joriy streak';

  @override
  String get habitLongestStreak => 'Eng uzun';

  @override
  String get habitCompletion => '30 kunda';

  @override
  String habitProgress(int count, int target) {
    return '$count/$target';
  }

  @override
  String get habitNotToday => 'Bugun reja yo‘q';

  @override
  String get habitHistory => 'So‘nggi 5 hafta';

  @override
  String get habitArchive => 'Arxivlash';

  @override
  String get habitUnarchive => 'Arxivdan chiqarish';

  @override
  String get habitDeleteConfirm => 'Odat va uning barcha belgilari o‘chiriladi.';

  @override
  String get habitMarkDone => 'Bajarildi deb belgilash';

  @override
  String habitsToday(int done, int total) {
    return 'Bugun $done/$total';
  }

  @override
  String get memoryTitle => 'Xotira';

  @override
  String get memorySearchHint => 'Qaydlardan qidirish';

  @override
  String get memoryEmptyTitle => 'Hali qayd yo‘q';

  @override
  String get memoryEmptyBody => 'Fikrlar, havolalar va muhim narsalarni saqlang — keyin qidiruv yoki AI topib beradi.';

  @override
  String get memoryUpgrade => 'Xotira Pro tarifida. Eski qaydlaringizni ko‘rish, qidirish va o‘chirish mumkin.';

  @override
  String get memoryNoResults => 'Hech narsa topilmadi';

  @override
  String get memoryNew => 'Yangi qayd';

  @override
  String get memoryAll => 'Hammasi';

  @override
  String get noteTitleLabel => 'Sarlavha';

  @override
  String get noteContentLabel => 'Matn';

  @override
  String get noteUrlLabel => 'Havola';

  @override
  String get noteTagsLabel => 'Teg qo‘shish';

  @override
  String get noteTagAdd => 'Qo‘shish';

  @override
  String get noteTypeText => 'Qayd';

  @override
  String get noteTypeLink => 'Havola';

  @override
  String get notePin => 'Tepaga qadash';

  @override
  String get noteUnpin => 'Qadashni olish';

  @override
  String get notePinned => 'Qadalgan';

  @override
  String get noteEmptyError => 'Sarlavha yoki matn kiriting';

  @override
  String get noteUrlInvalid => 'To‘g‘ri havola kiriting (https://…)';

  @override
  String get noteDeleteTitle => 'Qayd o‘chirilsinmi?';

  @override
  String get noteDeleteBody => 'Qayd ro‘yxatdan va qidiruvdan olib tashlanadi.';

  @override
  String get accountMenu => 'Hisob va tarif';

  @override
  String get accountTitle => 'Hisob';

  @override
  String get profileEdit => 'Profilni tahrirlash';

  @override
  String get profileCurrency => 'Asosiy valyuta';

  @override
  String get profileTimezone => 'Vaqt mintaqasi';

  @override
  String get profileSaved => 'Saqlandi';

  @override
  String get passwordChange => 'Parolni almashtirish';

  @override
  String get passwordCurrent => 'Joriy parol';

  @override
  String get passwordNew => 'Yangi parol';

  @override
  String get passwordChanged => 'Parol o‘zgardi. Boshqa qurilmalardan chiqildi.';

  @override
  String get sessionsTitle => 'Faol qurilmalar';

  @override
  String get sessionsCurrent => 'Shu qurilma';

  @override
  String get sessionsRevoke => 'Chiqarish';

  @override
  String get sessionsRevokeTitle => 'Qurilma chiqarilsinmi?';

  @override
  String sessionsRevokeBody(String name) {
    return '$name qayta kirishi kerak bo‘ladi.';
  }

  @override
  String sessionsLastSeen(String date) {
    return 'Oxirgi faollik: $date';
  }

  @override
  String get sessionsUnknownDevice => 'Noma\'lum qurilma';

  @override
  String get planTitle => 'Tarif';

  @override
  String get plansTitle => 'Tariflar';

  @override
  String get planCurrent => 'Joriy tarif';

  @override
  String get planChoose => 'Tanlash';

  @override
  String planPerMonth(String price) {
    return '$price / oy';
  }

  @override
  String get planFree => 'Bepul';

  @override
  String get planUnlimited => 'cheksiz';

  @override
  String get planFeatureHabits => 'Odatlar va streak';

  @override
  String get planFeatureMemory => 'Xotira: qaydlar va AI qidiruv';

  @override
  String get planFeatureVoice => 'Ovozli yordamchi';

  @override
  String get planFeatureAnalytics => 'Kengaytirilgan tahlil';

  @override
  String planLimitGoals(String count) {
    return 'Faol maqsadlar: $count';
  }

  @override
  String planLimitAi(String count) {
    return 'AI xabarlar: kuniga $count';
  }

  @override
  String planLimitAnalytics(String count) {
    return 'Tahlil tarixi: $count oy';
  }

  @override
  String get planSeePlans => 'Tariflarni ko‘rish';

  @override
  String get exportTitle => 'Ma\'lumotlarimni yuklab olish';

  @override
  String get exportBody => 'Barcha ma\'lumotlaringiz ZIP arxivda (JSON + CSV). Havola 24 soat amal qiladi.';

  @override
  String get exportStart => 'Arxiv tayyorlash';

  @override
  String get exportPreparing => 'Tayyorlanmoqda…';

  @override
  String get exportDownload => 'Yuklab olish';

  @override
  String get exportFailed => 'Arxivni tayyorlab bo‘lmadi. Qayta urinib ko‘ring.';

  @override
  String get deleteAccountTitle => 'Hisobni o‘chirish';

  @override
  String get deleteAccountBody =>
      'Hisob va barcha ma\'lumotlar 30 kundan keyin butunlay o‘chiriladi. Shu muddat ichida bekor qilish mumkin. Boshqa qurilmalardan chiqiladi.';

  @override
  String deletionPending(String date) {
    return 'Hisob $date kuni o‘chiriladi.';
  }

  @override
  String get deletionRestore => 'O‘chirishni bekor qilish';

  @override
  String get deletionRestored => 'Hisob tiklandi';

  @override
  String get recurringTitle => 'Takroriy to‘lovlar';

  @override
  String get recurringNew => 'Yangi takroriy to‘lov';

  @override
  String get recurringEdit => 'Takroriy to‘lov';

  @override
  String get recurringEmptyTitle => 'Takroriy to‘lov yo‘q';

  @override
  String get recurringEmptyBody => 'Internet, ijara, maosh — bir marta kiriting, Kunim o‘zi yozib qo‘yadi yoki eslatadi.';

  @override
  String get recurringFrequency => 'Takrorlanishi';

  @override
  String get recurringDaily => 'Har kuni';

  @override
  String get recurringWeekly => 'Har hafta';

  @override
  String get recurringMonthly => 'Har oy';

  @override
  String get recurringYearly => 'Har yil';

  @override
  String get recurringStarts => 'Birinchi to‘lov sanasi';

  @override
  String get recurringEnds => 'Tugash sanasi';

  @override
  String get recurringNoEnd => 'Muddatsiz';

  @override
  String get recurringAuto => 'Avtomatik yozib qo‘yish';

  @override
  String get recurringAutoHint => 'O‘chiq bo‘lsa, faqat eslatma keladi';

  @override
  String recurringNext(String date) {
    return 'Keyingisi: $date';
  }

  @override
  String get recurringPaused => 'To‘xtatilgan';

  @override
  String get recurringPause => 'To‘xtatish';

  @override
  String get recurringResume => 'Davom ettirish';

  @override
  String get recurringDeleteBody => 'Oldin yozilgan tranzaksiyalar o‘chirilmaydi.';

  @override
  String get habitsOfflineCopy => 'Internet yo‘q: oxirgi saqlangan holat. Belgilashlar aloqa tiklanganda yuboriladi.';

  @override
  String get syncEntityHabitLogs => 'Odat belgisi';

  @override
  String get assistantUsingTools => 'Ma\'lumotlaringizni tekshiryapman…';

  @override
  String get assistantConnectionLost => 'Aloqa uzildi. Suhbat serverdan qayta yuklandi.';

  @override
  String get noteNewText => 'Matn yoki havola';

  @override
  String get noteNewDocument => 'Hujjat yoki rasm';

  @override
  String get noteNewVoice => 'Ovozli qayd';

  @override
  String get noteTypeVoice => 'Ovozli qayd';

  @override
  String get noteTypeDocument => 'Hujjat';

  @override
  String get noteUploading => 'Yuklanmoqda…';

  @override
  String get noteFileOpen => 'Ochish';

  @override
  String get noteFilePlay => 'Tinglash';

  @override
  String noteFileTooBig(String limit) {
    return 'Fayl $limit dan katta bo‘lmasligi kerak';
  }

  @override
  String get voiceRecording => 'Yozilmoqda';

  @override
  String get voiceSave => 'Tugatish va saqlash';

  @override
  String get voiceMicDenied => 'Mikrofonga ruxsat berilmagan. Uni telefon sozlamalaridan yoqing.';

  @override
  String get voiceEmpty => 'Yozuv bo‘sh chiqdi. Qaytadan urinib ko‘ring.';

  @override
  String get assistantListening => 'Gapiring…';

  @override
  String get assistantVoiceStart => 'Ovoz bilan yozish';

  @override
  String get assistantVoiceStop => 'To‘xtatish';

  @override
  String get assistantVoiceUpgrade => 'Ovozli yordamchi Pro tarifida.';

  @override
  String get assistantVoiceUnavailable => 'Bu qurilmada nutqni aniqlash xizmati yo‘q.';

  @override
  String get assistantVoiceLanguageMissing => 'Telefoningizda bu til uchun nutqni aniqlash o‘rnatilmagan — qurilma tili ishlatiladi.';

  @override
  String get assistantSpeak => 'Ovoz chiqarib o‘qish';

  @override
  String get assistantSpeakStop => 'O‘qishni to‘xtatish';

  @override
  String get assistantSpeakLanguageMissing => 'Telefoningizda bu til uchun ovoz o‘rnatilmagan — javob qurilma ovozida o‘qiladi.';
}
