# NOVA — Product Requirements Document (PRD)

> **Your Life. One Place.**
> Versiya: 0.1 (draft) · Sana: 2026-12-21 · Holat: Bosqich 1

---

## 1. Mahsulot haqida

**NOVA** — Personal Life Operating System. Oddiy odam o‘z pullari, vazifalari, maqsadlari,
odatlari va muhim ma'lumotlarini **bitta ilovada** boshqaradi. Barcha modullarni yagona
**Central AI Assistant** bog‘laydi: foydalanuvchi oddiy tilda yozadi, NOVA tushunadi,
tegishli modulga amal tayyorlaydi va tasdiqdan keyin bajaradi.

### 1.1. Muammo

| Muammo | Hozirgi holat |
|---|---|
| Pul, vazifa, maqsad — har biri alohida ilovada | 4–5 ta ilova, ma'lumotlar bog‘lanmagan |
| Xarajat kiritish zerikarli | Ko‘pchilik 1–2 haftadan keyin tashlab qo‘yadi |
| Maqsadlar abstrakt qoladi | Pul/vazifa bilan bog‘lanmagan, progress ko‘rinmaydi |
| Mahalliy kontekst yo‘q | UZS, o‘zbek tili, Click/Payme, mahalliy odatlar hisobga olinmagan |

### 1.2. Yechim

1. **Yagona ma'lumot modeli** — tranzaksiya maqsadga, vazifa maqsadga, eslatma vazifaga bog‘lanadi.
2. **AI-first kiritish** — "Bugun 150 ming ovqatga sarfladim" → tasdiqlash kartasi → 1 bosish.
3. **Premium UX** — tez, toza, animatsiyali; har kuni ochgisi keladigan ilova.
4. **Mahalliylashtirish** — UZS asosiy valyuta, o‘zbek/rus/ingliz tillari.

### 1.3. Maqsadli foydalanuvchilar (personas)

| Persona | Tavsif | Asosiy ehtiyoj |
|---|---|---|
| **Aziz, 27, IT mutaxassis** | Karta + naqd, oylik maosh, kredit | Pul qayerga ketayotganini bilish, noutbukka jamg‘arish |
| **Malika, 22, talaba** | Stipendiya + part-time, imtihonlar | Vazifa va deadline'lar, kichik byudjet |
| **Jasur, 35, kichik biznes egasi** | Ko‘p qarz/haqdorlik, oila xarajatlari | Qarzlar nazorati, oylik hisobot |

### 1.4. Muvaffaqiyat ko‘rsatkichlari (North Star va KPI)

- **North Star:** haftada ≥ 4 kun faol foydalanuvchilar (WAU-4) ulushi.
- D1 / D7 / D30 retention: 50% / 30% / 18% (beta maqsadi).
- Kuniga o‘rtacha kiritilgan tranzaksiya (faol foydalanuvchi uchun) ≥ 2.
- AI orqali yaratilgan amallar ulushi ≥ 30%.
- Free → Plus konversiya ≥ 3% (90 kun ichida).
- Crash-free sessions ≥ 99.5%.

---

## 2. Qamrov (Scope)

### 2.1. MVP (Beta) — kiradi

| Modul | Holat |
|---|---|
| Auth (register, login, OTP, forgot password, logout, devices) | MVP |
| Dashboard (sozlanuvchi widgetlar) | MVP |
| Money (wallets, transactions, categories, budgets, debts, recurring, analytics) | MVP |
| Planner (tasks, calendar, reminders, recurring tasks) | MVP |
| Goals (goals, milestones, progress, task linking) | MVP |
| Central AI Assistant (chat, tools, pending actions) | MVP |
| Notifications (FCM, reminders, scheduler) | MVP |
| Offline mode + sync | MVP |
| Subscriptions (tarif va limitlar, to‘lovsiz) | MVP |
| Settings (til, tema, valyuta, xavfsizlik, export, delete account) | MVP |

### 2.2. Keyingi bosqich

- **Habits** (bosqich 18), **Memory** (bosqich 19), ovozli yordamchi (Pro).
- To‘lov integratsiyasi: Click, Payme (haqiqiy credential'lar olingandan keyin).
- Web versiya (API va design system bunga tayyor holda quriladi).
- Ko‘p valyuta (USD, EUR) — schema hozirdan tayyor, UI keyin.

### 2.3. Qamrovga kirmaydi (Non-goals)

- Bank hisoblariga avtomatik ulanish (open banking) — keyinroq ko‘rib chiqiladi.
- Ko‘p foydalanuvchili (oila/jamoa) hisoblar — v2.
- Investitsiya/kripto portfeli.

---

## 3. Funksional talablar

Har bir talab ID bilan belgilangan (`MON-01` …) — test va issue'larda shu ID ishlatiladi.

### 3.1. Authentication va profil (`AUTH`)

| ID | Talab |
|---|---|
| AUTH-01 | Email **yoki** telefon raqam (+998) va parol bilan ro‘yxatdan o‘tish |
| AUTH-02 | OTP (6 xonali, 5 daqiqa amal qiladi, maks. 5 urinish) bilan tasdiqlash |
| AUTH-03 | Login → Sanctum token (har bir qurilmaga alohida token) |
| AUTH-04 | Logout (joriy qurilma) va "barcha qurilmalardan chiqish" |
| AUTH-05 | Parolni tiklash (OTP orqali) |
| AUTH-06 | Profil: ism, avatar, til, valyuta, vaqt mintaqasi (default `Asia/Tashkent`) |
| AUTH-07 | Sozlamalar: tema (light/dark/system), bildirishnomalar, dashboard widgetlari |
| AUTH-08 | Hisobni o‘chirish (parol bilan tasdiqlash, 30 kunlik grace period, keyin to‘liq o‘chirish) |
| AUTH-09 | Ma'lumotlarni eksport qilish (JSON + CSV, ZIP, queue orqali) |

### 3.2. Dashboard (`DASH`)

| ID | Talab |
|---|---|
| DASH-01 | Salomlashish (kun vaqtiga qarab) va bugungi sana (foydalanuvchi tilida) |
| DASH-02 | Umumiy balans (barcha faol hamyonlar, asosiy valyutada) |
| DASH-03 | Joriy oy daromadi va xarajati, o‘tgan oyga nisbatan o‘zgarish % |
| DASH-04 | Bugungi vazifalar (maks. 5, "hammasini ko‘rish") |
| DASH-05 | Yaqinlashayotgan to‘lovlar (recurring + qarzlar, 7 kun ichida) |
| DASH-06 | Maqsadlar progressi (top 3) |
| DASH-07 | Odatlar statistikasi (Habits moduli yoqilganda) |
| DASH-08 | AI tavsiyalari (kuniga 1–3 ta, qisqa) |
| DASH-09 | Widgetlarni yoqish/o‘chirish va tartibini o‘zgartirish (`user_settings.dashboard_widgets`) |
| DASH-10 | Bitta so‘rov bilan butun summary (`GET /api/v1/dashboard`) — p95 < 300ms |

### 3.3. Money (`MON`)

| ID | Talab |
|---|---|
| MON-01 | Hamyonlar: naqd, karta, bank hisobi, jamg‘arma; har biri o‘z valyutasida |
| MON-02 | Daromad / xarajat / hamyonlar orasida o‘tkazma (transfer) qo‘shish |
| MON-03 | Tranzaksiyani tahrirlash va o‘chirish — **balans har doim to‘g‘ri qayta hisoblanadi** |
| MON-04 | Tranzaksiyalar tarixi: filter (sana, hamyon, kategoriya, tur), qidiruv, cursor pagination |
| MON-05 | Kategoriyalar: tizim kategoriyalari (default) + foydalanuvchi kategoriyalari, ikonka va rang |
| MON-06 | Oylik byudjet (umumiy yoki kategoriya bo‘yicha), 80% va 100% da ogohlantirish |
| MON-07 | Qarzlar: "men berdim" / "men oldim", muddat, qisman qaytarish tarixi |
| MON-08 | Jamg‘arma: `savings` turidagi hamyon va/yoki maqsadga bog‘langan hamyon |
| MON-09 | Takroriy daromad/xarajat (kunlik, haftalik, oylik, yillik) — scheduler avtomatik yaratadi |
| MON-10 | Statistika: kategoriyalar bo‘yicha taqsimot, oylar dinamikasi, o‘rtacha kunlik xarajat |
| MON-11 | Asosiy valyuta UZS; schema ko‘p valyutaga tayyor |
| MON-12 | **Float taqiqlanadi**: summalar butun "minor unit"larda (BIGINT) saqlanadi, API'da decimal string |

### 3.4. Planner (`PLN`)

| ID | Talab |
|---|---|
| PLN-01 | Vazifa yaratish/tahrirlash/o‘chirish |
| PLN-02 | Holatlar: `pending`, `in_progress`, `completed`, `cancelled` |
| PLN-03 | Muhimlik: `low`, `medium`, `high`, `urgent` |
| PLN-04 | Sana, vaqt, deadline; kunlik va haftalik ko‘rinish; kalendar (oy) |
| PLN-05 | Eslatmalar (bir nechta), push notification orqali |
| PLN-06 | Takrorlanuvchi vazifalar (RRULE subset: DAILY, WEEKLY+BYDAY, MONTHLY) |
| PLN-07 | Vazifani maqsadga bog‘lash |

### 3.5. Goals (`GOL`)

| ID | Talab |
|---|---|
| GOL-01 | Maqsad: nom, tavsif, turi (`financial`, `habit`, `learning`, `general`), boshlanish/tugash sanasi |
| GOL-02 | Moliyaviy maqsad: maqsad summasi, hozirgi summa, bog‘langan hamyon |
| GOL-03 | Milestone'lar (tartiblangan, bajarilgan/bajarilmagan) |
| GOL-04 | Progress: moliyaviy (summa), milestone (bajarilganlar ulushi) yoki qo‘lda |
| GOL-05 | Maqsadga bog‘langan vazifalar |
| GOL-06 | AI orqali reja: AI milestone va vazifalar taklif qiladi → foydalanuvchi tasdiqlaydi |
| GOL-07 | Free tarifda maksimal 3 ta faol maqsad |

### 3.6. Habits (`HAB`) — bosqich 18

Odat yaratish, kunlik belgilash, streak, haftalik statistika, eslatmalar.

### 3.7. Memory (`MEM`) — bosqich 19

Matnli/ovozli qaydlar, hujjatlar, havolalar, teglar, AI orqali semantik qidiruv (pgvector).

### 3.8. Central AI Assistant (`AI`)

| ID | Talab |
|---|---|
| AI-01 | Suhbatlar (conversations) va xabarlar tarixi |
| AI-02 | Tabiiy tilda (uz/ru/en) so‘rovni tushunish |
| AI-03 | **Read tool'lar** (faqat o‘qish) darhol bajariladi: balans, oylik xarajat, vazifalar, maqsadlar |
| AI-04 | **Write tool'lar** (yaratish/o‘zgartirish/o‘chirish) **hech qachon darhol bajarilmaydi** — `ai_pending_actions` yaratiladi |
| AI-05 | Foydalanuvchi pending action'ni tasdiqlaydi yoki rad etadi; tasdiqlashda payload'ni tahrirlash mumkin |
| AI-06 | Pending action 24 soatdan keyin `expired` bo‘ladi |
| AI-07 | AI hech qachon SQL bajarmaydi; faqat backend'dagi ro‘yxatdan o‘tgan tool'lar |
| AI-08 | Har bir tool `user_id` bilan qattiq cheklangan — boshqa foydalanuvchi ma'lumoti hech qachon kontekstga tushmaydi |
| AI-09 | Provider abstraction: provider `.env` orqali almashtiriladi (default: Anthropic Claude) |
| AI-10 | Kunlik xabar limiti tarif bo‘yicha (Free: 5) |
| AI-11 | Oylik hisobot va shaxsiy tavsiyalar |

**Namuna oqimlar:**

| Foydalanuvchi | AI harakati |
|---|---|
| "Bugun 150 ming so‘m ovqatga sarfladim" | `create_transaction` → pending: xarajat, 150 000 UZS, "Oziq-ovqat", asosiy hamyon, bugun → tasdiqlash kartasi |
| "Bu oy qancha pul sarfladim?" | `get_spending_summary(period=this_month)` → haqiqiy raqamlar bilan javob |
| "Ertaga internet to‘lovini qilishim kerak" | `create_task` + `create_reminder` → pending (ertaga 10:00) |
| "3 oy ichida noutbuk olishni xohlayman" | Narxni so‘raydi → `create_goal` (financial, 3 oy) + oylik jamg‘arma rejasi → pending |

### 3.9. Notifications (`NOT`)

Qurilma ro‘yxatdan o‘tkazish (FCM token), eslatmalar, byudjet ogohlantirishlari, qarz muddati,
recurring to‘lovlar; bildirishnomalar tarixi; o‘qilgan deb belgilash; "sokin soatlar" (quiet hours).

### 3.10. Offline (`OFF`)

| ID | Talab |
|---|---|
| OFF-01 | Asosiy ma'lumotlar (hamyonlar, oxirgi 90 kun tranzaksiyalar, vazifalar, maqsadlar) lokal SQLite'da |
| OFF-02 | Offline'da tranzaksiya va vazifa yaratish/tahrirlash — outbox navbatiga yoziladi |
| OFF-03 | Internet qaytganda avtomatik sinxronlash |
| OFF-04 | Idempotency: ID'lar klientda (UUID v7) yaratiladi + `Idempotency-Key` header — takroriy yaratilish imkonsiz |
| OFF-05 | Konflikt qoidalari aniq (DEVELOPMENT.md §8) va ma'lumot hech qachon jim yo‘qolmaydi |

### 3.11. Obuna (`SUB`)

| Imkoniyat | Free (0) | Plus (49 000 so‘m/oy) | Pro (99 000 so‘m/oy) |
|---|---|---|---|
| Money (asosiy) | ✓ | ✓ | ✓ |
| Planner | ✓ | ✓ | ✓ |
| Faol maqsadlar | 3 | Cheksiz | Cheksiz |
| AI xabar / kun | 5 | 100 | 500 |
| Kengaytirilgan statistika | — | ✓ | ✓ |
| Habits | — | ✓ | ✓ |
| Memory | — | — | ✓ |
| Ovozli yordamchi | — | — | ✓ |
| Data export | ✓ | ✓ | ✓ |

Limitlar **faqat backend**da (`plans` jadvali + `config/nova/plans.php`) boshqariladi.
To‘lov integratsiyasi keyingi bosqichda; hozircha soxta to‘lov **yaratilmaydi**.

---

## 4. Nofunksional talablar

| Kategoriya | Talab |
|---|---|
| **Ishlash** | API p95 < 300ms (dashboard), < 150ms (CRUD); ilova sovuq start < 2s |
| **Masshtab** | Stateless API (gorizontal), Redis cache/queue, Postgres indekslar, cursor pagination; millionlab foydalanuvchiga mo‘ljallangan |
| **Ishonchlilik** | Moliyaviy yozuvlar faqat DB transaction ichida; balans rekonsiliatsiya buyrug‘i |
| **Xavfsizlik** | Batafsil: DEVELOPMENT.md §9 |
| **Maxfiylik** | Ma'lumotlar eksporti va to‘liq o‘chirish; log'larda PII/secret yo‘q |
| **Mahalliylashtirish** | uz (default), ru, en — barcha matnlar ARB / `lang/` orqali |
| **Accessibility** | Kontrast WCAG AA, dynamic text scaling, screen reader label'lari |
| **Platformalar** | Android 8+ (API 26), iOS 15+; Web — keyinroq |

---

## 5. Dizayn printsiplari

1. **Calm by default** — ekranda faqat kerakli narsa; ikkinchi darajali ma'lumot bir bosishda.
2. **One-thumb** — asosiy amallar pastki yarmida, FAB "Quick add" har doim yaqin.
3. **Numbers first** — pul summalari katta, tabular raqamlar, aniq rang semantikasi (daromad/xarajat).
4. **Motion with meaning** — animatsiya faqat holat o‘zgarishini tushuntirish uchun (200–350ms).
5. **AI as a layer, not a tab only** — AI har bir ekrandan chaqiriladi va tasdiqlash kartalari orqali ishlaydi.

Batafsil: `docs/DESIGN_SYSTEM.md`.

---

## 6. Ochiq savollar

| # | Savol | Hozirgi qaror |
|---|---|---|
| 1 | SMS provider (Eskiz / Playmobile)? | Abstraction + `log` driver; credential olinganda ulanadi |
| 2 | LLM provider? | Anthropic Claude (default), abstraction orqali almashtiriladi |
| 3 | Narxlar gipotezasi | Beta'da A/B test qilinmaydi, keyin qayta ko‘rib chiqiladi |
| 4 | Ma'lumotlar qayerda saqlanadi (data residency)? | Production hosting tanlanganda hal qilinadi (O‘zR qonunchiligi: shaxsiy ma'lumotlar lokalizatsiyasi) |
