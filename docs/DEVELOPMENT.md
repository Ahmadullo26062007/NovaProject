# NOVA — Development Guide

> Arxitektura, muhit, konvensiyalar va bosqichma-bosqich ish rejasi · Sana: 2026-12-21

---

## 1. Ishlab chiqish muhiti (2026-12-21 holatiga tekshirilgan)

| Vosita | Versiya | Holat |
|---|---|---|
| PHP | 8.4.28 | ✅ (CLI) |
| Composer | 2.9.5 | ✅ |
| Laravel | 13.48 | ✅ `backend/` |
| Flutter / Dart | 3.47.7 / 3.13.5 | ✅ |
| Android SDK / Java | 36 / OpenJDK 21 | ✅ |
| Docker / Compose | 29.1 / 2.40 | ✅ |
| PostgreSQL | 17 (Docker, port **5433**) | ✅ `nova-postgres` |
| Redis | 7.4 (Docker, port **6380**) | ✅ `nova-redis` |
| PHP `pdo_pgsql` | — | ⚠️ **o‘rnatish kerak**: `sudo apt install php8.4-pgsql` |
| PHP `redis` (phpredis) | — | ixtiyoriy; hozircha `predis` (sof PHP) ishlatiladi |
| Xcode (iOS) | — | Linux'da mavjud emas → iOS build macOS/CI'da |

> 5432 va 6379 portlari boshqa lokal loyihalar bilan band — NOVA ataylab 5433/6380 da ishlaydi.

### 1.1. Birinchi marta ishga tushirish

```bash
make up              # Postgres + Redis (docker compose)
make backend-setup   # composer install, .env, key, migrate --seed
make backend-serve   # http://localhost:8000
make backend-test    # PHPUnit (nova_test bazasida)
make mobile-setup    # flutter pub get + codegen
make mobile-run      # emulyator/qurilmada
```

---

## 2. Repository strukturasi (monorepo)

```
NovaProject/
├── backend/                 # Laravel 13 API (modular monolith)
├── mobile/                  # Flutter ilova (Android, iOS; keyin Web)
├── design/                  # Logo, app icon, brend assetlari (SVG manba)
├── docs/
│   ├── PRD.md               # Mahsulot talablari
│   ├── DATABASE.md          # Schema
│   ├── API.md               # REST API
│   ├── DEVELOPMENT.md       # Shu fayl
│   ├── DESIGN_SYSTEM.md     # Ranglar, tipografiya, komponentlar
│   └── adr/                 # Architecture Decision Records
├── infra/docker/            # Lokal infratuzilma konfiguratsiyasi
├── .github/workflows/       # CI (backend + mobile)
├── docker-compose.yml
├── Makefile                 # Umumiy buyruqlar
└── README.md
```

**Nega monorepo?** API va mobil klient bir vaqtda o‘zgaradi (API kontrakt + klient bitta PR'da),
hujjatlar bitta joyda, CI oddiy. Web klient keyinchalik `web/` papkasi sifatida qo‘shiladi.

---

## 3. Backend arxitekturasi

### 3.1. Modular monolith

```
backend/app/
├── Modules/
│   ├── Identity/        # users, auth, OTP, settings, devices, sessions, account
│   ├── Money/           # wallets, categories, transactions, budgets, debts, recurring, analytics
│   ├── Planner/         # tasks, reminders, calendar
│   ├── Goals/           # goals, milestones, progress
│   ├── Habits/          # (bosqich 18)
│   ├── Memory/          # (bosqich 19)
│   ├── Assistant/       # Central AI: providers, tools, conversations, pending actions
│   ├── Notifications/   # FCM, notification history
│   ├── Billing/         # plans, subscriptions, limits, payment gateway abstraction
│   ├── Sync/            # offline change feed, push, idempotency
│   └── Dashboard/       # read-only agregatsiya
└── Support/             # Modul-agnostik: ApiResponse, Money VO, BaseModel, middleware, exceptions
```

Har bir modul ichida:

```
Modules/Money/
├── Actions/             # Biznes amallar (CreateTransaction, DeleteTransaction …) — YAGONA haqiqat manbai
├── Enums/
├── Events/  Listeners/
├── Http/
│   ├── Controllers/     # Yupqa: request → Action → Resource
│   ├── Requests/        # Validatsiya + egalik tekshiruvi
│   └── Resources/       # API Resource (javob shakli)
├── Jobs/
├── Models/
├── Policies/
├── Services/            # WalletLedger, BudgetCalculator …
├── routes.php           # /api/v1 ostida yuklanadi
└── MoneyServiceProvider.php
```

**Qoidalar:**
1. **Controller'da biznes logika yo‘q.** REST controller, AI tool va sync push — barchasi **bir xil Action**'ni chaqiradi.
   Shu tufayli AI orqali yaratilgan xarajat REST orqali yaratilgandek validatsiya, balans va audit'dan o‘tadi.
2. Modullar bir-birining **Model**'ini o‘qishi mumkin, lekin boshqa modul ma'lumotini **yozish** faqat o‘sha modulning Action'i orqali.
3. Modullararo reaksiyalar — Event'lar orqali (`TransactionCreated` → Goals progress, Budget alert).
4. Har bir model `BelongsToUser` trait'iga ega: `scopeOwnedBy()`, `user()` relation.

### 3.2. So‘rov hayot sikli

```
Request → ForceJson → RequestId → SetLocale → auth:sanctum → throttle → Idempotency
        → FormRequest (validatsiya + egalik) → Controller → Action (DB::transaction) → Resource → ApiResponse
Exception → Handler → yagona xato formati (API.md §1.2)
```

### 3.3. Asosiy paketlar

| Paket | Maqsad |
|---|---|
| `laravel/sanctum` | Token auth |
| `brick/money`, `brick/math` | Aniq pul arifmetikasi |
| `predis/predis` | Redis klient (extension'siz) |
| `kreait/laravel-firebase` | FCM HTTP v1 (bosqich 16) |
| `laravel/pint` | Kod formati (PSR-12 + Laravel preset) |
| `larastan/larastan` | Statik tahlil (level 6+) |

AI uchun: `anthropic-ai/sdk` (rasmiy Anthropic PHP SDK) — provider abstraction `App\Modules\Assistant\Llm\LlmProvider`
(bosqich 14), driverlar: `anthropic` (default, `claude-opus-5-5`), `fake` (testlar va kalitsiz lokal demo).
`openai` drayveri kalit paydo bo‘lganda shu interfeys orqali qo‘shiladi.

---

## 4. Flutter arxitekturasi

### 4.1. Feature-first + Clean Architecture

```
mobile/lib/
├── main.dart  app.dart  bootstrap.dart
├── core/
│   ├── config/          # env (dev/staging/prod), flavor
│   ├── network/         # Dio, interceptors (auth, locale, idempotency, retry), ApiResult
│   ├── storage/         # flutter_secure_storage (token), shared prefs
│   ├── database/        # Drift (SQLite) — offline kesh + outbox
│   ├── sync/            # SyncEngine, outbox, conflict resolver, connectivity
│   ├── router/          # go_router, auth guard, shell (bottom nav)
│   ├── theme/           # NOVA design tokens → ThemeData (light/dark)
│   ├── l10n/            # ARB fayllar (uz, ru, en) → gen-l10n
│   ├── money/           # Money VO (Decimal), formatter (UZS)
│   └── widgets/         # Design system: NovaButton, NovaCard, NovaInput, NovaEmptyState …
└── features/
    └── money/
        ├── data/        # DTO, remote/local datasource, repository impl
        ├── domain/      # entity, repository interface, use-case
        └── presentation/ # screens, widgets, controllers (Riverpod)
```

### 4.1.1. Bosqich 8 da amalga oshirilgani

- `core/theme` — `NovaTheme.light()/dark()`, `NovaColors` (ThemeExtension, `context.nova`), tokenlar, Inter/Manrope variable shriftlar (assets ichida, tarmoqsiz).
- `core/l10n` — ARB (uz shablon, ru, en) → `lib/core/l10n/gen`; `context.l10n`. Til: saqlangan tanlov → qurilma tili → uz.
- `core/money` — `Money` (Decimal, float yo‘q), `MoneyFormat`: uz `150 000 so‘m`, ru `150 000 сум`, en `UZS 150,000`.
- `core/network` — `ApiClient` (Dio): Bearer, `Accept-Language`, GET bo‘lmagan har bir so‘rovga `Idempotency-Key` (UUID v7); ulanish xatosida 2 marta qayta urinish **o‘sha kalit bilan** (ikki marta yozilmaydi); xato konverti → `ApiException(kind, code, message, fields)`; 401 → avtomatik chiqish.
- `core/storage` — `SecureTokenStorage` (token faqat shu yerda), `AppPreferences` (tema, til, device id, keshlangan profil — sirsiz).
- `core/database` — Drift `AppDatabase` (bosqich 17 da to‘liq: §8.4). Web'da ishlatishdan oldin `web/` ga `sqlite3.wasm` va `drift_worker.js` qo‘shiladi.
- `core/router` — go_router: splash → login → `StatefulShellRoute` (Asosiy/Pul/Reja/Maqsadlar + markaziy (+)); keng ekranda NavigationRail. Guard — sof funksiya `authRedirect` (unit-test).
- `core/widgets` — NovaButton, NovaCard/NovaStatCard, NovaInput (summa va telefon maskasi), NovaAmountText, empty/error/skeleton, NovaLogo; `/gallery` (debug).
- Ikonka: `assets/brand/app-icon-*.png` (SVG'dan headless Chrome bilan). Qayta generatsiya: `dart pub global activate flutter_launcher_icons && dart pub global run flutter_launcher_icons` (paket `flutter_svg` bilan versiya ziddiyati sabab dev-dependency emas).
- Testlar: unit (Money, ApiClient, redirect, Drift), widget, golden (`test/widgets/goldens`, light/dark; yangilash: `flutter test --update-goldens`), login va navigatsiya oqimi (soxta backend adapter bilan).

### 4.1.2. Bosqich 9 — autentifikatsiya oqimi

- Onboarding (birinchi ishga tushirishda, `nova.onboarded`), 3 sahifa + til tanlash → Register yoki Login.
- Register → `POST /auth/register` (`email` **yoki** `phone`) → OTP ekrani (`/verify`, 6 xona, avtomatik yuborish, qayta yuborish taymeri `resend_in`) → `POST /auth/otp/verify` → token → Home.
- Login: `ACCOUNT_NOT_VERIFIED` bo‘lsa server yangi kod yuboradi (`details.otp`) → OTP ekrani.
- Parolni tiklash: `/forgot-password` → `/reset-password` (kod + yangi parol) → Login + xabar. Server hisob bor-yo‘qligini oshkor qilmaydi, ilova ham har doim keyingi qadamga o‘tadi.
- Kod ekranlari argumentlarni `extra` orqali oladi; web'da sahifa yangilansa — Login'ga qaytadi.
- Sessiya faqat `401 UNAUTHENTICATED` da yopiladi (`INVALID_CREDENTIALS` ham 401, lekin bu chiqarib yubormaydi).
- Lokal ishlab chiqishda OTP xati navbatda: `php artisan queue:work` (yoki `make backend-queue`) ishlab turishi kerak; kod `storage/logs/laravel.log` da (MAIL_MAILER=log, SMS driver=log).

### 4.1.3. Bosqich 10 — Dashboard

- Backend: `app/Modules/Dashboard` → `Actions/BuildDashboard` (faqat o‘qish; REST va kelajakdagi AI tool bitta Action'dan foydalanadi), `GET /dashboard` (docs/API.md §2.4). O‘chirilgan widgetlar hisoblanmaydi.
- `UserPeriod::monthToDate` / `previousMonthToDate` — "o‘tgan oyning shu davri" bilan adolatli solishtirish (qisqa oylarda oxirgi kunga qisqartiriladi).
- Flutter: `features/home` — `DashboardController` (pull-to-refresh, vazifani optimistik belgilash va xatoda qaytarish), kartalar (balans, oy xulosasi, bugungi vazifalar, yaqin to‘lovlar, maqsadlar, maslahatlar), sozlash oynasi (sudrab tartiblash + yoqish/o‘chirish → `PATCH /settings`; `habits` bosqich 18 gacha tahrirlanmaydi, lekin sozlamasi saqlanadi).
- Foizlar butun sonda keladi (`expense_change_bp`) va `PercentFormat.fromBp` bilan ko‘rsatiladi — float yo‘q.
- Riverpod'ning avtomatik provider retry'i o‘chirilgan (`noProviderRetry`): transport qayta urinishlarini ApiClient bajaradi, ekranlar esa "Qayta urinish" tugmasini ko‘rsatadi.

### 4.1.4. Bosqich 11 — Flutter Money

- `features/money`: `data/` (modellar, `MoneyRepository`, provider'lar), `presentation/` (tablar va formalar), `widgets/money_visuals.dart`.
- Ekran: Amallar | Hamyonlar | Byudjet | Qarzlar. "Qo‘shish" tugmasi ochiq tabga mos formani ochadi; "+" menyusidagi "Kirim yoki chiqim" ham shu formaga ulangan.
- Amallar: kunlar bo‘yicha guruhlangan cheksiz ro‘yxat (`cursor` sahifalash), tur filtri va izoh bo‘yicha qidiruv (server tomonda, 350 ms debounce), pull-to-refresh.
- Yangi amalning `id` si (UUID v7) forma ochilganda bir marta yaratiladi — xatodan keyin qayta saqlash ikki marta yozmaydi. Tahrirlash/o‘chirish `base_revision` yuboradi; `409` + `server_record` bo‘lsa ma'lumot qayta yuklanadi, ustidan yozilmaydi. `source=debt` amallar faqat o‘qish uchun.
- O‘tkazma: bir xil hamyon taqiqlangan; valyutalar farq qilsa "tushadigan summa" (`transfer_amount`) so‘raladi.
- Hamyon tarixi bo‘lsa o‘chirish `409 suggestion=archive` qaytaradi → ilova arxivlashni taklif qiladi.
- Pul hamma joyda `Decimal`/decimal string; qarz foizi butun sonli bo‘lish bilan hisoblanadi.
- Har yozuvdan keyin `invalidateMoney(ref)` — hamyonlar, amallar, byudjet, qarzlar, oy xulosasi va dashboard yangilanadi.

### 4.1.5. Bosqich 12 — Flutter Planner

- `features/planner`: `data/` (modellar, `PlannerRepository`, provider'lar), `presentation/task_form.dart`, `planner_screen.dart`.
- Ko‘rinishlar: Kun (`/planner/day` — progress, muddati o‘tganlar faqat bugun, rejadagi to‘lovlar), Hafta (`/planner/week`; hafta boshini server `week_starts_on` bo‘yicha aniqlaydi), Oy (`/calendar` — to‘r; katakka bosilsa shu kun ochiladi). Oldingi/keyingi va "Bugun" navigatori.
- Belgilash optimistik (`complete`/`reopen`), rad etilsa qaytariladi va xabar chiqadi.
- Forma: sarlavha, muhimlik, sana (`scheduled_for`) va ixtiyoriy vaqt (`due_at` lokal offset bilan, `all_day=false`), takrorlash (`FREQ=DAILY|WEEKLY;BYDAY|MONTHLY;BYMONTHDAY`; forma tahrirlamaydigan `INTERVAL/UNTIL/COUNT` saqlanib qoladi), eslatma (o‘z vaqtida / 10 daq / 1 soat / 1 kun oldin → `/reminders`, o‘tgan vaqt yuborilmaydi), faol maqsad, tavsif.
- Takrorlanuvchi vazifani tahrirlash/o‘chirishda "Faqat shu kun / Butun seriya" so‘raladi (`scope`). Seriya nusxasi `recurrence_rule` yubormaydi. `base_revision` + 409 → qayta yuklash.
- Oy to‘rida hafta boshi lokaldan (`MaterialLocalizations.firstDayOfWeekIndex`) olinadi.
- Umumiy yordamchilar: `core/widgets/nova_sheets.dart` (confirmDialog, showFormSheet, FormSheetBody, showSnack), `core/utils/date_time.dart` (`isoWithOffset`); testlarda `test/helpers/fake_backend.dart`.

### 4.1.6. Bosqich 13 — Flutter Goals

- `features/goals`: `data/` (modellar, `GoalsRepository`, provider'lar), `goals_screen.dart` (Faol | Yakunlangan | Arxiv), `goal_detail_screen.dart` (`/goals/:id`), `presentation/` (forma, pul qo‘shish, kartalar).
- Forma: nom, tur (moliyaviy/odat/o‘qish/umumiy), progress rejimi — `amount` (maqsad summasi, valyuta, ixtiyoriy jamg‘arma hamyoni), `milestones`, `manual` (0–100). Tur tanlansa rejim taklif qilinadi (moliyaviy → summa), foydalanuvchi o‘zi tanlasa — o‘zgarmaydi. Faqat tanlangan rejim maydonlari yuboriladi.
- Batafsil: progress halqasi, sur'at (`Rejada / Ortda qolmoqda / Muddati o‘tgan`), "oyiga N kerak", bosqichlar (qo‘shish, belgilash, o‘chirish, sudrab tartiblash → `PUT …/milestones/reorder`), bog‘langan vazifalar (belgilash, shu maqsadga yangi vazifa).
- "Pul qo‘shish" → `POST /goals/{id}/contribute`: manba — shu valyutadagi boshqa hamyon; `id` sheet ochilganda bir marta yaratiladi. Jamg‘arma hamyoni yo‘q bo‘lsa — tushuntirish.
- Menyu: yakunlash, arxivlash, qayta faollashtirish (`PLAN_LIMIT_REACHED` bo‘lsa server xabari ko‘rsatiladi), o‘chirish (vazifa/amallar faqat ajratiladi).
- Dashboard'dagi har bir maqsad o‘z sahifasini ochadi; "+" menyusida "Maqsad". Planner yozuvlari maqsad sahifalarini ham yangilaydi.
- Testlarda router kerak bo‘lsa — `themedRouter(GoRouter)` (`test/helpers/test_app.dart`).

### 4.1.7. Bosqich 15 — Flutter AI chat

- `features/assistant`: `data/` (modellar, `AssistantRepository`, `conversationsProvider`, `aiUsageProvider`), `assistant_screen.dart` (`/assistant` — yangi suhbat, `/assistant/c/:id` — mavjud), `conversations_screen.dart` (`/assistant/history`), `presentation/` (`action_card.dart`, `chat_widgets.dart`).
- Chat shell'dan tashqarida, to‘liq ekran: Home sarlavhasidagi ✨ tugma va "+" menyusidagi "AI yordamchi" orqali ochiladi.
- Ilova LLM bilan to‘g‘ridan-to‘g‘ri gaplashmaydi: faqat `/ai/*`. Suhbat birinchi xabar bilan yaratiladi. Yuborish `receiveTimeout` 3 daqiqa (bir navbatda bir nechta tool raundi bo‘lishi mumkin).
- Xabarlar "yangisi birinchi" keladi va teskari `ListView`da ko‘rsatiladi; tepaga scroll → keyingi sahifa (cursor). Javobda faqat `**qalin**` belgisi qo‘llab-quvvatlanadi.
- **AI Action Card**: tool ikonkasi, server `summary`si, holat (kutilmoqda / Bajarildi / Bekor qilindi / Muddati o‘tdi / Bajarilmadi). Hech narsa "Tasdiqlash"siz bajarilmaydi. Tahrirlash — bitta maydon: pul tool'larida `amount`, yangi vazifada `title` → `payload_overrides`. `422` → karta `pending` qoladi, xato ko‘rsatiladi; `409/410` → serverdagi holat qayta olinadi. Bajarilgach tegishli modul (Money/Planner/Goals/Dashboard) yangilanadi.
- Limit: sarlavhada `Bugun N/limit`. `PLAN_LIMIT_REACHED` → banner, matn maydonga qaytadi, yozish bloklanadi. `503/429`/tarmoq → "qayta yuboring" banneri, matn qaytadi (server bu holda foydalanuvchi xabarini ham o‘chiradi — takror bo‘lmaydi).
- Money ekranidagi "Bugun" sarlavhasi va forma sanasi `clock.now()` dan olinadi — golden testlar `withClock` bilan sanaga bog‘liq emas.

### 4.1.8. Bosqich 16 — Flutter bildirishnomalar

- `features/notifications`:
  - `data/` — modellar, `NotificationsRepository`, `unreadCountProvider`, `notificationSettingsProvider`, `push_registration.dart`;
  - `notifications_screen.dart` (`/notifications`, shell'dan tashqarida);
  - `presentation/` — `NotificationBell`, `NotificationSettingsSection`.
- Home sarlavhasida qo‘ng‘iroqcha va o‘qilmaganlar soni (`GET /notifications?per_page=1` → `meta.unread_count`). Xabarga bosilganda u o‘qilgan deb belgilanadi va tegishli ekran ochiladi: eslatma → Reja; byudjet, qarz va recurring → Pul.
- Sozlamalarda push yoqish/o‘chirish va sokin soatlar (`PATCH /settings`).
- **Push token**: `PushTokenSource` interfeysi, hozircha `NoPushTokenSource` (token yo‘q). Kirgandan keyin va token yangilanganda `pushRegistrationProvider` tokenni `POST /devices` ga yuboradi. Firebase loyihasi (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`) qo‘shilganda `firebase_messaging` shu interfeys orqali ulanadi. Unga qadar xabarlar ilova ichidagi tarixda ko‘rinadi.

### 4.1.9. Bosqich 18 — Flutter odatlar

- `features/habits`:
  - `HabitsScreen` (`/habits`): bugungi belgilash optimistik bajariladi, xatoda qaytariladi. Maqsad 1 bo‘lsa tugma almashtirish (toggle), aks holda har bosishda +1 qo‘shadi; maqsadga yetgach 0 ga qaytadi.
  - `HabitDetailScreen` (`/habits/:id`): joriy va eng uzun streak, 30 kunlik foiz, 5 haftalik tarix; tahrirlash, arxivlash, o‘chirish.
  - `HabitForm`: nom, har kuni yoki hafta kunlari, kunlik maqsad, eslatma vaqti, belgi va rang.
- Free tarifda banner chiqadi, "Yangi odat" tugmasi va belgilash o‘chadi. Home'dagi "Odatlar" kartasi va Quick add'dagi "Odatlar" bandi; `habit_reminder` bildirishnomasi `/habits` ni ochadi.

### 4.1.10. Bosqich 19 — Flutter Xotira

- `features/memory`:
  - `MemoryScreen` (`/memory`): qidiruv maydoni (350 ms debounce, ≥2 belgi), teglar bo‘yicha filtr, qadalganlar tepada.
  - `NoteEditorScreen` (`/memory/new`, `/memory/:id`): matn yoki havola, teglar (server bilan bir xil normallashtiriladi), qadash, o‘chirish.
- Pro bo‘lmasa: banner chiqadi, qaydlar faqat o‘qiladi, "Yangi qayd" yashiriladi; o‘chirish mumkin. Kirish nuqtasi — Quick add → "Xotira".

### 4.1.11. Bosqich 22 — Hisob, tarif, sessiyalar, takroriy to‘lovlar

- `features/account`. Kirish: Sozlamalar → "Hisob va tarif" (`/profile`).
  - `ProfileScreen`:
    - Profilni tahrirlash: ism, asosiy valyuta, vaqt mintaqasi (`PATCH /profile`).
    - Parolni almashtirish (`PUT /profile/password`): boshqa qurilmalar chiqariladi.
    - Ma'lumot eksporti: `POST /account/export`, so‘ng har 3 soniyada `GET /account/exports/{id}`; tayyor bo‘lgach imzolangan havola `url_launcher` bilan tashqarida ochiladi.
    - Hisobni o‘chirish: parol so‘raladi → 30 kunlik `pending_deletion`.
  - `DeletionBanner`: profil va Home tepasida turadi, "O‘chirishni bekor qilish" tugmasi bor (`POST /account/restore`).
  - `SessionsScreen` (`/profile/sessions`): shu qurilma tepada turadi va chiqarilmaydi; boshqalari tasdiq bilan `DELETE /sessions/{id}`.
  - `PlansScreen` (`/plans`):
    - Limitlar va imkoniyatlar `GET /plans` dan olinadi. "Ovozli yordamchi" qurilgunicha ko‘rsatilmaydi.
    - "Tanlash" → `POST /subscription/checkout`. To‘lov provayderi ulanmaguncha server 501 `NOT_IMPLEMENTED` va tarjima qilingan xabar qaytaradi. Ilova `NOT_IMPLEMENTED` ni server xatosi emas, biznes xatosi deb ko‘rsatadi. Soxta to‘lov yo‘q.
  - Odatlar va Xotiradagi "Pro/Plus kerak" bannerlarida "Tariflarni ko‘rish" tugmasi bor.
- `features/money/recurring_screen.dart` (`/recurring`; Pul ekranining app bar'idan ham ochiladi):
  - Ro‘yxat: keyingi sana ko‘rinadi; to‘xtatish va davom ettirish (`PATCH {is_active}`).
  - Forma: kirim/chiqim, summa, hamyon, kategoriya, takrorlanish, boshlanish va tugash sanasi, avtomatik yozish, izoh.
  - Oylik qoidada `day_of_month` boshlanish sanasidan olinadi, haftalikda `weekdays` ham. `next_run_on` ni server hisoblaydi.

### 4.1.12. Bosqich 24 — AI javoblari oqim bilan (SSE)

- Backend:
  - `LlmProvider::stream(request, onText)`. Anthropic provider: `beta->messages->createStream` + `MessageAccumulator::forBetaMessages()`. So‘rov parametrlari `complete()` bilan bir xil (`params()`), javob ham bir xil `LlmResponse` (thinking bloklari replay uchun saqlanadi).
  - `RunAssistantTurn` ixtiyoriy `emit` callback qabul qiladi: `delta`, `tool`, `round` hodisalari yuboriladi. Tool loop, `ai_pending_actions` va limitlar o‘zgarmagan.
  - `ConversationController::stream` — `StreamedResponse`, oxirida `done` yoki `error`.
- Flutter:
  - `core/network/sse.dart` — baytlar har qanday joyda bo‘linsa ham ishlaydigan parser.
  - `ApiClient.postEvents`. Ichki oqim xatolari ushlanishi uchun `yield*` emas, `await for` ishlatiladi.
  - `AssistantRepository.sendStream` oqimni oxirigacha o‘qiydi (erta cancel qilmaydi).
  - Chat ekrani matnni yozilayotgan paytda ko‘rsatadi, tool vaqtida "Ma'lumotlaringizni tekshiryapman…" yozuvi chiqadi.
  - Javob o‘rtasida aloqa uzilsa, xabar qayta yuborilmaydi: suhbat serverdan qayta yuklanadi.

### 4.1.13. Bosqich 25 — Ovozli va hujjatli qaydlar

- Backend:
  - `StoreNoteFile` action: tarif tekshiruvi, joy kvotasi, `NoteFiles` orqali saqlash. Bazaga yozib bo‘lmasa, fayl ham o‘chiriladi.
  - `NoteController::storeFile`, `file` (imzolangan havola), `download` (imzo bilan himoyalangan route; parametr `{noteId}`, chunki `{note}` binding foydalanuvchiga bog‘langan).
  - `DeleteNote` faylni o‘chiradi, `PurgeAccount` papkani o‘chiradi, `BuildDataExport` fayllarni arxivga qo‘shadi.
  - Prod limitlari: `php.ini` (`upload_max_filesize 20M`, `post_max_size 22M`), nginx `client_max_body_size 22m`.
- Flutter:
  - `data/note_capture.dart`: `noteFilePickerProvider` (`file_picker`) va `VoiceRecorder` (`record`, AAC/m4a, mono). Testlarda ikkalasi soxta bilan almashtiriladi.
  - `presentation/note_capture_sheets.dart`: "Yangi qayd" oynasi (matn/havola, hujjat, ovoz), ovoz yozish oynasi (vaqt, ovoz darajasi, 10 daqiqa chegarasi) va yuklash.
  - Muharrirda `NoteFileCard`: "Tinglash"/"Ochish" imzolangan havolani tizim pleyeri yoki ko‘ruvchisida ochadi.
  - Web build'da ovoz yozish yo‘q (`voiceRecordingSupportedProvider`); hujjat yuklash ishlaydi.
  - `ApiClient.upload` (multipart). Qayta urinishda `FormData.clone()` ishlatiladi, chunki multipart tanani bir marta yuborish mumkin.
  - Ruxsatlar: Android `RECORD_AUDIO` va `INTERNET` (release build'da yo‘q edi), iOS `NSMicrophoneUsageDescription`.

### 4.1.14. Bosqich 26 — AI yordamchiga ovoz bilan yozish

- Telefonning o‘z nutqni aniqlash xizmati ishlatiladi (`speech_to_text`). NOVA serveriga audio yuborilmaydi, faqat foydalanuvchi yuborgan matn boradi. Shuning uchun backend o‘zgarmadi va server kaliti kerak emas.
- `features/assistant/data/speech_input.dart`: `SpeechInput` interfeysi (testlarda soxtasi ishlatiladi). Til ilova tiliga moslanadi (`uz/ru/en`); qurilmada bu til bo‘lmasa, qurilma tili ishlatiladi va bu haqda ogohlantiriladi.
- Composer'da mic tugmasi bor. Aytilgan so‘zlar maydonga oldin yozilgan matndan keyin qo‘shiladi. **O‘zi yuborilmaydi**: foydalanuvchi matnni ko‘rib, "Yuborish"ni bosadi.
- Tarif: `plan.features.voice` (Pro). Har ekran uchun bir marta tekshiriladi. Ruxsat bo‘lmasa, "Tariflar" havolasi bilan xabar chiqadi.
- Web build'da tugma yo‘q (`speechInputSupportedProvider`).
- Ruxsatlar: Android `<queries>` → `android.speech.RecognitionService`, iOS `NSSpeechRecognitionUsageDescription` (+ mikrofon).

### 4.1.15. Bosqich 27 — Javobni ovoz chiqarib o‘qish

- Telefonning o‘z TTS dvigateli ishlatiladi (`flutter_tts`). Matn qurilmadan tashqariga chiqmaydi, backend o‘zgarmadi.
- `features/assistant/data/speech_output.dart`: `SpeechOutput` interfeysi. `spokenText()` `**` belgilarini olib tashlaydi va Android chegarasi (4000) uchun matnni 3900 belgigacha, gap oxirida qisqartiradi. O‘rnini bosgan o‘qishning kech kelgan "cancel" hodisasi yangi o‘qishni yakunlamaydi.
- Har bir yordamchi javobi ostida "Ovoz chiqarib o‘qish" / "O‘qishni to‘xtatish" tugmasi bor. Bir vaqtda bitta javob o‘qiladi; yangi xabar yuborilganda, ovoz bilan yozish boshlanganda yoki ekrandan chiqilganda o‘qish to‘xtaydi.
- Savol ovoz bilan aytilgan bo‘lsa, javob o‘zi o‘qiladi. Yozilgan savol yoki taklif tugmasi uchun — yo‘q.
- Tarif: `plan.features.voice` (Pro), ovoz bilan yozish bilan bitta tekshiruv. Qurilmada ilova tili uchun ovoz bo‘lmasa, qurilma ovozi ishlatiladi va bir marta ogohlantiriladi.
- Web build'da tugma yo‘q (`speechOutputSupportedProvider`). Android `<queries>` → `android.intent.action.TTS_SERVICE`; iOS'da ruxsat kerak emas.

### 4.1.16. Bosqich 28 — Web ilovani joylash

- Release web build API'ni o‘zi ochilgan domendagi `/api/v1` dan oladi (`Env.resolveApiUrl`); debug web — `127.0.0.1:8000`, `NOVA_API_URL` har doim ustun.
- `make web-build` (`scripts/build-web.sh`): `--csp` (eval yo‘q), `--no-web-resources-cdn` (CanvasKit gstatic'dan emas, o‘zimizdan), source map'siz. Natija `infra/deploy/web/` (git'da yo‘q). Skript bo‘sh bo‘lmagan, eski build saqlamagan papkani tozalamaydi.
- nginx: bitta domen — `/api/` → Laravel, qolgani → web ilova (`web-app.conf`: SPA fallback, gzip, `Cache-Control: no-cache` + ETag, qat'iy CSP, HSTS). API javoblari gzip qilinmaydi (BREACH).
- CORS: `config/cors.php`, faqat `api/*`, credentials yo‘q, `X-Request-Id` va `Retry-After` ochiq. Production'da standart — begona origin yo‘q; `*` bo‘lsa `nova:security:check` ogohlantiradi. Lokal `flutter run -d chrome` uchun har qanday origin.
- Tekshirildi: build nginx 1.27 da shu snippet bilan headless Chrome'da CSP xatosiz ochildi; prod `nova.conf` `nginx -t` dan o‘tdi.

### 4.2. Paketlar

| Paket | Maqsad |
|---|---|
| `flutter_riverpod` (+ generator) | State management, DI |
| `go_router` | Navigatsiya, deep link |
| `dio` | HTTP |
| `drift` + `sqlite3_flutter_libs` | Offline DB |
| `flutter_secure_storage` | Token (Keychain / Keystore) |
| `freezed`, `json_serializable` | Immutable modellar |
| `intl`, `flutter_localizations` | i18n |
| `decimal` | Pul |
| `url_launcher` | Eksport arxivini va qayd fayllarini tashqi ilovada ochish |
| `file_picker` | Hujjatli qayd uchun fayl tanlash |
| `record` | Ovozli qayd yozish |
| `speech_to_text` | AI yordamchiga ovoz bilan yozish (qurilmadagi tanib olish) |
| `flutter_tts` | Yordamchi javobini ovoz chiqarib o‘qish (qurilmadagi TTS) |
| `fl_chart` | Grafiklar |
| `firebase_messaging` | Push (bosqich 16) |
| `connectivity_plus` | Tarmoq holati |
| `uuid` | UUID v7 (offline ID) |

---

## 5. Konvensiyalar

### 5.1. Kod
- **PHP:** `declare(strict_types=1)`, final class'lar (Action/Service), typed properties, backed enum'lar. Pint + Larastan CI'da majburiy.
- **Dart:** `very_good_analysis` yoki `flutter_lints` strict; `dart format`; `const` widgetlar.
- **Matnlar:** hardcode taqiqlanadi. Backend — `lang/{uz,ru,en}/*.php`; Flutter — `lib/core/l10n/app_{uz,ru,en}.arb`.
- **Pul:** PHP'da `int` (minor) yoki `Brick\Money`; Dart'da `Decimal`. `float`/`double` — **taqiqlangan** (lint/review).

### 5.2. Git
- Branch: `main` (doim ishlaydigan) ← `feat/<modul>-<qisqa>`, `fix/…`, `docs/…`, `chore/…`.
- Commit: [Conventional Commits](https://www.conventionalcommits.org/) — `feat(money): add wallet transfer`.
- Har bir bosqich oxirida tag: `stage-01`, `stage-02` …
- `.env`, kalitlar, `google-services.json`, keystore — **hech qachon** commit qilinmaydi.

### 5.3. Testlar
| Qatlam | Vosita | Talab |
|---|---|---|
| Backend unit | PHPUnit | Money VO, ledger, recurrence hisoblash |
| Backend feature | PHPUnit + Postgres (`nova_test`) | Har bir endpoint: happy path, validatsiya, **boshqa foydalanuvchi ma'lumotiga kirish → 404** |
| Flutter unit | `flutter_test` | Repository, sync, formatter |
| Flutter widget | `flutter_test` | Ekran holatlari: loading / empty / error / data |
| Flutter integration | `integration_test` | Kritik oqimlar (login → xarajat qo‘shish) |

Testlar haqiqiy **PostgreSQL**'da ishlaydi (SQLite emas) — CHECK, partial unique, `FOR UPDATE` xatti-harakati bir xil bo‘lishi uchun.

---

## 6. Bosqichlar rejasi

Har bir bosqich: **kod → testlar yashil → hujjat yangilangan → commit + tag**. Testlar qizil bo‘lsa keyingi bosqichga o‘tilmaydi.

| # | Bosqich | Asosiy natija | Qabul mezoni |
|---|---|---|---|
| 1 | **Project setup va arxitektura** | Monorepo, hujjatlar, Docker (PG+Redis), Laravel va Flutter skeleton, Makefile, CI skeleton, git | `make up` ishlaydi; Laravel PG'ga ulanadi; skeleton testlari va `flutter analyze` yashil |
| 2 | **Laravel backend foundation** | Modul tuzilmasi, `ApiResponse`, exception handler, RequestId/Locale/ForceJson middleware, UUIDv7 BaseModel, revision trigger, health endpoint, Pint/Larastan | `/api/v1/health` yashil; xato formati testlari |
| 3 | **Authentication** | Sanctum, register/login/OTP/forgot/reset/logout, SMS/Email abstraction (log driver), rate limit | Auth feature testlari, brute-force testlari |
| 4 | **Database va user settings** | Barcha jadvallar migratsiyasi, model + factory + seeder, settings/profile/sessions endpointlari | `migrate:fresh --seed` toza; constraint testlari |
| 5 | **Money backend** | Wallets, categories, transactions (ledger), budgets, debts, recurring, analytics | Balans matritsa testlari, isolation testlari, reconcile buyrug‘i |
| 6 | **Planner backend** | Tasks, statuslar, recurrence, reminders, calendar | Recurrence unit testlari |
| 7 | **Goals backend** | Goals, milestones, progress, task/transaction bog‘lash, plan limiti | Progress hisoblash testlari |
| 8 | **Flutter foundation** | Design system, tema, l10n, router, Dio, secure storage, Drift skeleton, logo/icon | Widget testlari, golden testlar (asosiy komponentlar) |
| 9 | **Flutter authentication** | Splash, onboarding, login, register, OTP, forgot password | Integration test: register → OTP → home |
| 10 | **Flutter Dashboard** | Widgetlar, sozlash | Holat testlari |
| 11 | **Flutter Money** | Barcha Money ekranlari | Add transaction oqimi testi |
| 12 | **Flutter Planner** | Kunlik/haftalik/kalendar, task CRUD, reminders | |
| 13 | **Flutter Goals** | Ro‘yxat, detail, milestone, progress | |
| 14 | **Central AI backend** | LlmProvider abstraction, tool registry, pending actions, limitlar | Fake provider bilan tool/confirm testlari, prompt-injection testlari |
| 15 | **AI Flutter interface** | Chat, tarix, tasdiqlash kartalari | Chat/karta oqimi testlari, golden |
| 16 | **Notifications** | FCM, scheduler (reminders, recurring, budget), tarix | Queue/scheduler testlari ✅ |
| 17 | **Offline sync** | Drift kesh, outbox, `/sync/*`, konflikt UI | Offline→online e2e, takroriy push testlari |
| 18 | **Habits** | Backend + Flutter | Streak testlari |
| 19 | **Memory** | Backend + Flutter, pgvector | |
| 20 | **Testing va security audit** | OWASP API Top 10 tekshiruvi, yuklama testi (k6), dependency audit | Audit hisobot, kritik topilmalar 0 |
| 21 | **Beta release** | Staging/prod infra, Play Console internal testing, TestFlight, monitoring (Sentry) | Beta build tarqatildi |

### 6.1. Bosqich 2–8 batafsil rejasi (backend va Flutter foundation)

**Bosqich 2 — Backend foundation**
1. Paketlar: `laravel/sanctum` (`install:api`), `brick/money`, `predis/predis`, `larastan/larastan`.
2. `app/Support/`: `Http/ApiResponse`, `Exceptions/ApiExceptionRenderer` (bootstrap/app.php `withExceptions`), `Models/BaseModel` (`HasUuids` v7), `Concerns/BelongsToUser`, `Concerns/HasRevision`.
3. Middleware: `ForceJsonResponse`, `AssignRequestId`, `SetLocaleFromHeader`, `IdempotencyMiddleware` (Redis + DB).
4. `ModuleServiceProvider` — har bir modulning `routes.php`ini `/api/v1` prefiksi bilan yuklaydi.
5. Migration: `nova_revision_seq` + `nova_set_revision()` trigger funksiyasi.
6. `GET /api/v1/health` (db, redis, queue tekshiruvi).
7. Testlar: javob formati, 404/422/401/500 formatlari, request id, locale, idempotency.

**Bosqich 3 — Auth**: OTP servisi (hash, TTL, urinishlar), `SmsSender`/`OtpChannel` contract + `log` driver, Sanctum token (qurilma bo‘yicha, `expires_at` 90 kun), `throttle:auth` limitlar, audit log (`auth.login`, `auth.failed`).

**Bosqich 4 — DB va settings**: DATABASE.md dagi barcha jadvallar, factory'lar, `DemoSeeder` (demo foydalanuvchi: 3 hamyon, 150 tranzaksiya, 10 vazifa, 2 maqsad), `CategorySeeder` (default kategoriyalar ro‘yxatdan o‘tishda nusxalanadi).

**Bosqich 8 — Flutter foundation**: `flutter create --org uz.nova --platforms android,ios,web`, paketlar, `NovaTheme` (DESIGN_SYSTEM.md tokenlari), `AppLocalizations` (uz/ru/en), `go_router` shell + 5 tab, Dio + interceptors, `SecureTokenStorage`, design system komponentlari va gallery ekrani (debug).

---

## 7. AI xavfsizlik arxitekturasi (bosqich 14 uchun asos)

```
User message → LlmProvider (system prompt + tool schemas + kontekst)
             ← tool_call(name, args)
ToolRegistry: tool mavjudmi? → args JSON-schema validatsiya → FormRequest qoidalari bilan qayta validatsiya
   ├─ READ tool  → Query (WHERE user_id = auth user) → natija LLM'ga
   └─ WRITE tool → ai_pending_actions(status=pending)  ✋ BAJARILMAYDI
User → POST /ai/pending-actions/{id}/confirm → Action (REST bilan bir xil) → audit(actor=ai)
```

- LLM hech qachon `user_id`ni tanlamaydi — u tool argumentlarida **yo‘q**, server sessiyadan oladi.
- Tool natijalari LLM'ga minimal shaklda (keraksiz PII yo‘q).
- Foydalanuvchi ma'lumoti ichidagi matn (masalan tranzaksiya izohi) **ma'lumot** sifatida belgilanadi — prompt injection himoyasi.
- Provider API kaliti faqat serverda (`.env`), klientga hech qachon berilmaydi.

### 7.1. Amalga oshirish (bosqich 14)

`backend/app/Modules/Assistant/`:

| Qism | Fayl | Vazifa |
|---|---|---|
| Provider | `Llm/LlmProvider.php`, `Llm/Providers/AnthropicProvider.php`, `FakeProvider.php`, `UnconfiguredProvider.php` | Neytral `LlmRequest/LlmResponse`; Anthropic — rasmiy SDK, beta Messages API |
| Tool'lar | `Tools/Read/*` (6), `Tools/Write/*` (4), `Tools/ToolRegistry.php`, `ToolArguments.php` | `rules()` — argumentlar **allowlist**i; noma'lum kalit (`user_id` ham) → xato |
| Oqim | `Actions/RunAssistantTurn.php`, `Support/ToolExecutor.php` | Tool loop serverda (≤ 6 raund, turn'da ≤ 5 pending) |
| Tasdiq | `Actions/DecidePendingAction.php` | `FOR UPDATE` lock → payload qayta validatsiya → Action (`actor=ai`) → audit `ai_action.confirmed` |
| Limit | `Support/AiUsage.php` | `plans.limits.ai_messages_per_day`, foydalanuvchi mahalliy kuni bo‘yicha; atomar `UPDATE … WHERE messages < limit` |
| Prompt | `Prompts/system.md`, `Support/AssistantContext.php` | Statik prompt (hamma uchun bir xil → keshlanadi) + kichik kontekst (sana, TZ, valyuta, til) |

**Tool'lar.** Read: `get_balances`, `get_spending_summary`, `list_transactions`, `list_categories`, `list_tasks`,
`list_goals`, `list_habits`, `search_memory`. Write (faqat pending): `create_transaction` (income/expense — transfer yo‘q), `create_task`, `save_note`
(+ ixtiyoriy `remind_at`), `complete_task`, `contribute_to_goal`.

**Anthropic sozlamalari** (`config/nova.php` → `ai.anthropic`, `.env`):
- `NOVA_AI_MODEL=claude-opus-5-5`, `NOVA_AI_EFFORT=medium` (Opus 5.5 da thinking doim adaptiv; chuqurlik effort bilan).
- Prompt caching: statik system blokida breakpoint + so‘nggi xabarda avtomatik breakpoint. Tarix append-only
  (200 xabargacha), `provider_content` o‘zgarishsiz qayta yuboriladi — prefiks bir xil qoladi.
- Refusal: server-side fallback (`fallbacks: "default"`, beta `server-side-fallback-2026-07-01`; o‘chirish —
  `NOVA_AI_FALLBACKS=false`). `stop_reason=refusal` → lokallashtirilgan rad javobi.
- Xatolar: SDK o‘zi 2 marta qayta urinadi; 429/529 → `429 TOO_MANY_REQUESTS`, boshqasi → `503 SERVICE_UNAVAILABLE`.
  Ishlatilmagan xabar limitdan qaytariladi. Log'ga faqat xato turi yoziladi (kontent va kalit yo‘q).
- Kalit: `ANTHROPIC_API_KEY` faqat server `.env` da. Kalit yo‘q bo‘lsa — `UnconfiguredProvider` (toza 503).
  Lokal demo uchun `NOVA_AI_PROVIDER=fake`.

**Testlar** (`tests/Feature/Assistant`, `tests/Unit/Assistant`): fake provider bilan read/write oqimi, tasdiq/rad/muddat,
ikki marta tasdiqlash (409), limitlar, provider xatosi; izolyatsiya (har endpoint → 404), prompt injection
(yashirin buyruqli izoh, `user_id`/begona ID'lar, `run_sql`), Anthropic so‘rov shakli mock HTTP orqali.

---

### 7.2. Bildirishnomalar (bosqich 16)

- **Yagona kirish nuqtasi** — `Notifications/Actions/NotifyUser`. U har doim tarixga yozadi; push esa faqat bildirishnomalar yoqilgan va sokin soatlardan tashqarida bo‘lsa yuboriladi (`Support/QuietHours`, mahalliy vaqt, yarim tundan o‘tishi mumkin). `dedup_key` bir hodisani bir martaga cheklaydi (`INSERT … ON CONFLICT DO NOTHING`).
- **Push** — `Push/PushSender` interfeysi:
  - `FcmSender` — HTTP v1, service-account JWT (RS256) → OAuth token, 55 daqiqa kesh. `401` bo‘lsa token bir marta yangilanadi. `404`/`UNREGISTERED` bo‘lgan token qurilmadan o‘chiriladi. `400/403` tokenni o‘chirmaydi. `429/5xx`/tarmoq → `PushUnavailable`, job qayta urinadi (30 s, 2 daq, 10 daq).
  - `NullSender` — `NOVA_PUSH_DRIVER=none` yoki `FCM_CREDENTIALS` fayli yo‘q bo‘lsa: faqat ilova ichidagi tarix.
  - Service-account fayli faqat serverda turadi va repoga qo‘shilmaydi. Log'ga token ham, xabar matni ham yozilmaydi.
- **Navbat** — `Jobs/SendPushNotification`, `afterCommit`.
- **Rejalashtiruvchi:**
  - `nova:reminders:dispatch` — har daqiqa. `FOR UPDATE SKIP LOCKED` ishlatiladi. Vazifa yopilgan yoki o‘chirilgan bo‘lsa eslatma `cancelled` bo‘ladi. 6 soatdan ko‘p kechikkan eslatma push'siz, faqat tarixga yoziladi.
  - `nova:notifications:upcoming` — har soat, :05 da; foydalanuvchining mahalliy soati 09:00 dan o‘tgach. Qarzlar: bugun va ertaga. Recurring: ertaga, qo‘lda kiritiladiganlari bugun ham.
- **Byudjet** — `TransactionsChanged` → `CheckBudgetAlertsJob` (navbatda, foydalanuvchi bo‘yicha `ShouldBeUnique`). Foiz `BigInteger` bilan, butun son qilib hisoblanadi (float ishlatilmaydi). Faqat erishilgan eng yuqori chegara e’lon qilinadi.



### 7.3. Habits (bosqich 18)

- `Habits/Support/StreakCalculator` — sof qoidalar (unit-testlar: `tests/Unit/Habits`). `HabitStats` — bir so‘rovda barcha odatlar belgilarini yuklab, "bugun"ga nisbatan jonli statistika.
- `Actions/SaveHabit`, `DeleteHabit`, `LogHabit` (odat qatori `FOR UPDATE` bilan qulflanadi; `(habit_id, logged_on)` unique — o‘chirilgan belgi qayta belgilanganda tiklanadi), `SendHabitReminders`.
- `Support/HabitAccess` — tarif (`plans.features.habits`). REST, AI (`list_habits`, faqat o‘qish) va dashboard bir xil manbadan foydalanadi.
- Offline: `habits`, `habit_logs` change feed'da bor (o‘qish). Offline belgilash keyingi iteratsiyada (`PUT` mutlaq son bo‘lgani uchun outbox'ga oson qo‘shiladi).

### 7.4. Memory (bosqich 19)

- `Actions/SaveNote`, `DeleteNote`. `Support/MemoryAccess` — tarif (`plans.features.memory`, faqat Pro).
- `Support/MemorySearch`: so‘z bo‘yicha qidiruv (matn shifrlangani uchun PHP'da, chegaralangan) + ixtiyoriy semantik qidiruv (`VectorStore`, pgvector `<=>`). So‘rov faqat `user_id = ?` bilan ishlaydi.
- `Embeddings/EmbeddingProvider`: `NullEmbeddings` (standart) yoki `VoyageEmbeddings` (`NOVA_EMBEDDINGS_DRIVER=voyage`, `VOYAGE_API_KEY`). Matn va kalit log'larga yozilmaydi.
- `Jobs/EmbedNote` — saqlangandan keyin navbatda (`afterCommit`), matn o‘zgarmagan bo‘lsa (`content_hash`) o‘tkazib yuboriladi. `php artisan nova:memory:embed` — eski qaydlarni navbatga qo‘yadi.
- **Maxfiylik:** provayder yoqilsa, qayd matni embedding uchun tashqi xizmatga yuboriladi. Prod'da yoqishdan oldin bu maxfiylik siyosatida aytilishi kerak.
- AI: `search_memory` (o‘qish, faqat qisqa parcha qaytaradi) va `save_note` (yozish → `ai_pending_actions`, tasdiqsiz saqlanmaydi).
- pgvector'ni lokalda yoqish: `docker-compose.yml` da `image: pgvector/pgvector:pg17`, keyin `php artisan migrate:fresh` (yoki ustunni qo‘lda qo‘shish). Semantik yo‘l (`VectorStore`, `EmbedNote`) CI'da pgvector bilan tekshirilishi kerak — lokal `postgres:17-alpine` da extension yo‘q.

---

## 8. Offline sinxronlash va konflikt qoidalari

### 8.1. Mexanizm
1. Klient yangi yozuv ID'sini o‘zi yaratadi (UUID v7) → server shu ID bilan saqlaydi.
2. Har bir o‘zgarish lokal **outbox**'ga yoziladi: `{mutation_id, entity, op, record_id, base_revision, data, created_at}`.
3. Internet qaytganda outbox **tartib bilan** `POST /sync/push` ga yuboriladi (batch ≤ 100); `mutation_id` = `Idempotency-Key`.
4. So‘ng `GET /sync/changes?since=<oxirgi revision>` → lokal kesh yangilanadi.

### 8.2. Idempotency
- `create` — `record_id` allaqachon mavjud va shu foydalanuvchiniki → `duplicate` (yangi yozuv yaratilmaydi, balans ikki marta o‘zgarmaydi).
- `record_id` boshqa foydalanuvchiniki → `rejected` (ID to‘qnashuvi, ma'lumot oshkor qilinmaydi).
- `mutation_id` qayta kelsa → saqlangan natija qaytariladi.

### 8.3. Konflikt qoidalari
| Holat | Qoida |
|---|---|
| `update`, server `revision == base_revision` | Qo‘llanadi |
| `update`, server o‘zgargan, **turli maydonlar** | Maydon darajasida birlashtiriladi (field-level merge) |
| `update`, server o‘zgargan, **bir xil maydon** | **Moliya** (`transactions, debts, debt_payments, wallets`): server g‘olib, klient versiyasi `conflict` sifatida qaytadi va foydalanuvchiga ko‘rsatiladi (hal qilmaguncha lokal nusxa saqlanadi). **Planner/Goals**: last-write-wins (`client updated_at`), lekin `status=completed` hech qachon eskiroq o‘zgarish bilan qaytarilmaydi |
| `update` o‘chirilgan yozuvga | `conflict` — foydalanuvchiga "qayta tiklash yoki bekor qilish" taklif qilinadi |
| `delete` o‘zgargan yozuvga | O‘chirish qo‘llanadi (soft delete — 30 kun ichida qaytarish mumkin) |
| Balans | **Hech qachon sinxronlanmaydi** — har doim serverda tranzaksiyalardan hisoblanadi |

**Asosiy tamoyil: ma'lumot hech qachon jim yo‘qolmaydi.** Rad etilgan/konfliktli mutatsiyalar lokal "conflicts" jadvalida qoladi.

### 8.4. Amalga oshirilishi (bosqich 17)

**Backend — `app/Modules/Sync`**
- `BuildChangeFeed`:
  - Kursor `(revision_xid, revision)` bo‘yicha. Faqat `pg_snapshot_xmin` dan eski (yakunlangan) tranzaksiyalar qatorlari beriladi: sekin tranzaksiya o‘tkazib yuborilmaydi (ADR-004).
  - Joriy tranzaksiyaning o‘z yozuvlari ham kiradi.
  - Bitta ochiq qolgan ulanish feed'ni vaqtincha ushlab turadi, lekin ma'lumot yo‘qotmaydi.
- `ApplyMutations`:
  - Mutatsiyalar tartib bilan qo‘llanadi. Natijalar `sync_mutations` jadvalida saqlanadi (`nova:sync:prune` 30 kundan keyin o‘chiradi).
  - Eskirgan tahrirda klient o‘zgartirmagan maydonlar (`data == base`) tashlab yuboriladi. Qolgani §8.3 bo‘yicha: pul — `conflict`, Planner/Goals — LWW.
- `InternalDispatcher` mutatsiyani shu foydalanuvchining tokeni bilan oddiy REST route orqali bajaradi: bir xil FormRequest, Action, audit va 404/izolyatsiya. Qo‘shimcha biznes logika yo‘q.
- Offline'da faqat `transactions`, `tasks` (bitta takror), `goals` va odat belgilari (`habit_logs`) yoziladi. Qolganlar faqat o‘qiladi. Balans hech qachon klientdan kelmaydi.
- Odat belgilari (bosqich 23):
  - `HabitsRepository.setCount` `onlineOrQueue` orqali ishlaydi va kunning mutlaq `count` qiymatini navbatga qo‘yadi.
  - Odatlar ro‘yxatidagi `today` va hafta qatorini server hisoblaydi. Shu sabab oxirgi `GET /habits` javobi `sync_state` ga snapshot sifatida yoziladi.
  - Aloqa bo‘lmasa ro‘yxat snapshotdan olinadi va ustiga outbox'dagi belgilar qo‘yiladi. Ekranda "oxirgi saqlangan holat" banneri chiqadi.
  - Snapshot avvalgi kundan qolgan bo‘lsa, `today` qurilma sanasiga suriladi, shunda belgi to‘g‘ri kunga yoziladi.
  - Streak'lar sinxronlashdan keyin server tomonidan qayta hisoblanadi.

**Flutter — `core/sync`, `core/database`**
- Drift v2 jadvallari: `outbox_entries`, `cached_records` (REST JSON), `sync_conflicts`, `sync_state` (kursor, egasi).
- `SyncEngine.run()`:
  - Outbox 100 talik batch bilan yuboriladi.
  - `error` yoki tarmoq xatosi bo‘lsa to‘xtaydi: tartib buzilmaydi. Keyin feed tortiladi.
  - Bir vaqtda faqat bitta run ishlaydi.
- Repository yozuvi (`createTransaction`, `updateTransaction`, `deleteTransaction`, `createTask`, `updateTask`, `deleteTask`, `setDone`):
  - Tarmoq xatosida `onlineOrQueue` mutatsiyani outbox'ga yozadi va `SavedOffline` tashlaydi.
  - Ekran buni muvaffaqiyat deb qabul qiladi: "Internet yo‘q — saqlandi".
- Offline o‘qish keshdan: Reja kuni (vazifalar, muddati o‘tganlar) va tranzaksiyalar ro‘yxatining birinchi sahifasi (qidiruv serverda).
- `syncSchedulerProvider`: kirgandan keyin, ilovaga qaytganda va har 2 daqiqada ishga tushadi.
  - Boshqa foydalanuvchi kirsa, lokal baza tozalanadi.
  - Token muddati tugaganda (401) yuborilmagan o‘zgarishlar o‘chirilmaydi.
- `/sync` ekrani (Home'dagi indikator orqali): kutilayotganlar soni, "Hozir sinxronlash" va konfliktlar.
  - Konflikt kartasida "Mening versiyam" va "Serverdagi" ko‘rsatiladi.
  - "Meniki qolsin" mutatsiyani server versiyasi ustidan qayta yuboradi; "Serverdagisi qolsin" yoki "Bekor qilish" uni tashlaydi.
- Web: Drift'ga `web/sqlite3.wasm` va `web/drift_worker.js` kerak (hali qo‘shilmagan). Ular bo‘lmasa web'da sync o‘chiq ishlaydi, ilova yiqilmaydi.

---

## 9. Xavfsizlik

| Talab | Amalga oshirish |
|---|---|
| Password hashing | `argon2id` (Laravel `Hash`), min 8 belgi, `Password::defaults()->uncompromised()` (prod) |
| Authentication | Sanctum token, qurilma bo‘yicha, `expires_at`, parol o‘zgarganda boshqa tokenlar bekor |
| Rate limiting | `RateLimiter::for('auth'|'api'|'ai'|'sync')` — Redis |
| Authorization | Scoped route binding + Policy + FormRequest egalik tekshiruvi; **har bir endpointda isolation testi** |
| Token saqlash (klient) | `flutter_secure_storage` (iOS Keychain, Android EncryptedSharedPreferences/Keystore) |
| SQL injection | Faqat Eloquent/Query Builder binding; raw SQL faqat parametrli; AI SQL bajarmaydi |
| Input validation | FormRequest har bir endpointda; pul — string regex + minor unit konvertatsiya |
| HTTPS | Prod'da majburiy (HSTS, TLS 1.2+); mobil — cleartext taqiqlangan (dev'dan tashqari) |
| Secrets | `.env` (git'da yo‘q), prod'da secret manager; `APP_KEY` rotatsiya rejasi |
| Audit logs | `audit_logs` — auth, moliya, AI tasdiqlari, hisob o‘chirish |
| Log gigienasi | `password, token, code, otp, fcm_token, authorization` maydonlari log va audit'dan **maskalanadi** |
| Data isolation | `user_id` har bir jadvalda; testlar: A foydalanuvchi B'ning resursiga → 404 |
| Hisobni o‘chirish | 30 kun grace → job barcha ma'lumotni hard delete qiladi (cascade) + fayllar |
| Data export | ZIP (JSON+CSV), signed URL, 24 soat amal qiladi |
| Maxfiy maydonlar | `notes.content` — `encrypted` cast; qarz kontragent telefoni — encrypted |
| Headerlar | `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`. CORS: `config/cors.php`, `NOVA_CORS_ORIGINS` (production standarti — hech qaysi begona origin; credentials yo‘q). Web ilova: `infra/deploy/nginx/web-app.conf` dagi CSP |
| Dependency | `composer audit`, `flutter pub outdated`, Dependabot |

---

## 10. Arxitektura qarorlari (ADR)

| # | Qaror | Fayl |
|---|---|---|
| 001 | Monorepo (backend + mobile + docs) | `adr/001-monorepo.md` |
| 002 | Pul — BIGINT minor units + `brick/money` | `adr/002-money-representation.md` |
| 003 | UUID v7 primary key va klient tomonidan yaratilgan ID | `adr/003-uuid-v7.md` |
| 004 | Global revision ketma-ketligi (sync + optimistic concurrency) | `adr/004-revision-sync.md` |
| 005 | AI faqat tool'lar orqali, write → pending action | `adr/005-ai-tools-pending-actions.md` |
| 006 | Lokal infra Docker'da (5433/6380), testlar haqiqiy PostgreSQL'da | `adr/006-local-infra.md` |
