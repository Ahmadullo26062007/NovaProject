# NOVA — REST API spetsifikatsiyasi

> Base URL: `https://api.nova.uz/api/v1` (local: `http://localhost:8000/api/v1`) · Versiya 0.1

---

## 1. Umumiy qoidalar

### 1.1. Headerlar

| Header | Majburiy | Izoh |
|---|---|---|
| `Authorization: Bearer <token>` | himoyalangan endpointlar | Sanctum personal access token |
| `Accept: application/json` | ha | |
| `Accept-Language: uz \| ru \| en` | yo‘q | Xato xabarlari tili (default: foydalanuvchi `locale`i, keyin `uz`) |
| `Idempotency-Key: <uuid>` | POST/PATCH/DELETE'da **tavsiya**, offline sync'da **majburiy** | 8–100 belgi `[A-Za-z0-9_-:.]`. Foydalanuvchi bo‘yicha. Bir xil kalit + bir xil so‘rov → saqlangan javob baytma-bayt qaytadi, `Idempotent-Replayed: true` (24 soat). Faqat **2xx** javoblar saqlanadi — 422 dan keyin tuzatilgan so‘rovni shu kalit bilan qayta yuborish mumkin |
| `X-Device-Id: <uuid>` | mobil | Qurilma identifikatori |
| `X-Client-Version: 1.0.0+12` | mobil | Majburiy yangilanish tekshiruvi |
| `X-Request-Id` | yo‘q | UUID bo‘lsa qabul qilinadi, aks holda server UUID v7 yaratadi; javob headerida va `meta.request_id` da qaytadi |

### 1.2. Javob formati (yagona)

**Muvaffaqiyatli:**
```json
{
  "success": true,
  "data": { "id": "0193f…", "name": "Naqd" },
  "meta": { "request_id": "8f2c…" }
}
```

**Ro‘yxat (cursor pagination):**
```json
{
  "success": true,
  "data": [ … ],
  "meta": {
    "request_id": "8f2c…",
    "pagination": { "next_cursor": "eyJ…", "prev_cursor": null, "per_page": 30, "has_more": true }
  }
}
```

**Xato:**
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Kiritilgan ma'lumotlar noto‘g‘ri.",
    "fields": { "amount": ["Summa 0 dan katta bo‘lishi kerak."] }
  },
  "meta": { "request_id": "8f2c…" }
}
```

### 1.3. Xato kodlari

| HTTP | `error.code` | Qachon |
|---|---|---|
| 400 | `BAD_REQUEST` | Noto‘g‘ri so‘rov tuzilishi |
| 401 | `UNAUTHENTICATED` | Token yo‘q/eskirgan/bekor qilingan |
| 401 | `INVALID_CREDENTIALS` | Login yoki parol noto‘g‘ri (mavjud bo‘lmagan foydalanuvchi bilan bir xil javob) |
| 403 | `ACCOUNT_NOT_VERIFIED` | Hisob tasdiqlanmagan; yangi OTP yuborilgan (`error.details.otp`) |
| 403 | `ACCOUNT_SUSPENDED` | Hisob bloklangan |
| 403 | `FORBIDDEN` | Ruxsat yo‘q (policy) |
| 403 | `PLAN_LIMIT_REACHED` | Tarif limiti (`error.details.limit`, `error.details.upgrade_to`) |
| 404 | `NOT_FOUND` | Topilmadi **yoki boshqa foydalanuvchiniki** (mavjudligi oshkor qilinmaydi) |
| 405 | `METHOD_NOT_ALLOWED` | Manzil mavjud, lekin HTTP metod noto‘g‘ri |
| 409 | `CONFLICT` | Revision mos emas (`error.details.server_record`) |
| 409 | `IDEMPOTENCY_KEY_REUSED` | Kalit boshqa body bilan qayta ishlatildi |
| 409 | `IDEMPOTENCY_KEY_IN_PROGRESS` | Shu kalitli so‘rov hali bajarilmoqda (parallel retry) |
| 410 | `ACTION_EXPIRED` | AI pending action muddati o‘tgan |
| 413 | `PAYLOAD_TOO_LARGE` | So‘rov hajmi juda katta |
| 422 | `VALIDATION_FAILED` | Validatsiya |
| 422 | `INVALID_OTP` | Kod noto‘g‘ri / muddati o‘tgan / urinishlar tugagan (`error.details.reason`: `invalid`, `expired`, `too_many_attempts`) |
| 426 | `UPGRADE_REQUIRED` | Klient versiyasi juda eski |
| 429 | `TOO_MANY_REQUESTS` | Rate limit (`Retry-After` header) |
| 500 | `SERVER_ERROR` | Ichki xato (tafsilot faqat log'da) |
| 501 | `NOT_IMPLEMENTED` | Imkoniyat hali ulanmagan (masalan to‘lov) |
| 503 | `SERVICE_UNAVAILABLE` | Texnik ishlar / AI provider ishlamayapti |

### 1.4. Ma'lumot turlari

| Tur | Format | Misol |
|---|---|---|
| ID | UUID v7 (string) | `"0193f6c2-7d1a-7c3e-9b1e-5b2f8a1c4d10"` |
| Pul | **decimal string** + valyuta | `{"amount": "150000.00", "currency": "UZS"}` |
| Vaqt | ISO-8601 UTC | `"2026-12-21T09:30:00Z"` |
| Sana | `YYYY-MM-DD` | `"2026-12-21"` |
| Revision | integer | `48213` |

> Pul **hech qachon** JSON number sifatida yuborilmaydi (float yaxlitlash xatolari). Server `"150000"`, `"150000.5"`, `"150000.50"` ni qabul qiladi; valyuta minor unit'idan ortiq kasr — 422.

### 1.5. Rate limitlar

| Guruh | Limit |
|---|---|
| `auth` (login, register, otp) | 5/daqiqa IP+identifikator bo‘yicha, OTP yuborish 3/10 daqiqa |
| `api` (umumiy) | 120/daqiqa foydalanuvchi bo‘yicha |
| `ai` | 20/daqiqa + tarif bo‘yicha kunlik limit |
| `sync` | 30/daqiqa |
| `export` | 3/kun |

### 1.6. Umumiy query parametrlar

`?cursor=` · `?per_page=` (1–100, default 30) · `?sort=-occurred_at` · `?filter[field]=value` · `?include=category,wallet`

---

## 2. Endpointlar

Belgilar: 🔓 public · 🔒 auth · ⭐ tarif bilan cheklangan

### 2.1. Health

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET | `/health` | 🔓 | 200: `{status:"ok", version, time, checks:{database,redis,queue:{ok,latency_ms}}}`; nosozlikda 503 `SERVICE_UNAVAILABLE`, ma'lumot `error.details` da. 60/daqiqa IP bo‘yicha |

### 2.2. Auth ✅ (bosqich 3)

`identifier` — email yoki telefon. Telefon E.164 ga normallashtiriladi: `+998 90 123-45-67`, `998901234567`, `90 123 45 67` → `+998901234567`.
`device` — `{id: uuid (o‘rnatish ID'si), platform: android|ios|web, name?, app_version?, os_version?}`. Har bir qurilmada **bitta** faol token: qayta kirish eski tokenni bekor qiladi.

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| POST | `/auth/register` | 🔓 | `{name, email \| phone (faqat bittasi), password, password_confirmation, locale?}` → **201** `{otp:{identifier(masklangan), channel: email\|sms, expires_in, resend_in}}`. Tasdiqlanmagan ro‘yxat qayta boshlanishi mumkin; tasdiqlangan email/telefon → 422 |
| POST | `/auth/otp/send` | 🔓 | `{identifier, purpose: register\|reset_password}` → javob hisob bor-yo‘qligidan qat'i nazar **bir xil**. Cooldown 60s → 429 + `Retry-After` |
| POST | `/auth/otp/verify` | 🔓 | `{identifier, code, device}` → `{token, token_type:"Bearer", expires_at, user}` |
| POST | `/auth/login` | 🔓 | `{identifier, password, device}` → `{token, …}`. 10 xato urinish → 15 daqiqa qulf (429) |
| POST | `/auth/password/forgot` | 🔓 | `{identifier}` → har doim bir xil `{message}` |
| POST | `/auth/password/reset` | 🔓 | `{identifier, code, password, password_confirmation}` → barcha tokenlar bekor qilinadi |
| POST | `/auth/logout` | 🔒 | joriy token |
| POST | `/auth/logout-all` | 🔒 | barcha tokenlar |
| GET | `/auth/me` | 🔒 | `{user, settings, subscription:{plan:{code, price, limits, features}, status, …}}` — ilova ishga tushganda bitta so‘rov |

OTP: 6 raqam, 5 daqiqa, 5 urinish, yangi kod eskisini bekor qiladi; 30 daqiqada maks. 5 ta. Kod va identifikator DB'da faqat HMAC sifatida saqlanadi; yetkazish — shifrlangan queue job.
Token: `<id>|nova_<40 belgi>`, 90 kun amal qiladi.

### 2.3. Profil va sozlamalar ✅ (bosqich 4)

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET/PATCH | `/profile` | 🔒 | name, avatar, locale, timezone, base_currency |
| POST | `/profile/avatar` | 🔒 | multipart, maks. 2MB, jpg/png/webp |
| PUT | `/profile/password` | 🔒 | `{current_password, password, password_confirmation}` → boshqa tokenlar bekor |
| GET/PATCH | `/settings` | 🔒 | `theme`, `week_starts_on` (1\|7), `notifications_enabled`, `quiet_hours_start/end` (`HH:MM`, juft), `dashboard_widgets[] {key, visible, order}` (kalitlar: balance, month_summary, today_tasks, upcoming_payments, goals, habits, insights), `ai_preferences {tone, reply_language}` (qisman yangilanadi), `biometric_lock` |
| GET | `/sessions` | 🔒 | faol qurilmalar/tokenlar |
| DELETE | `/sessions/{id}` | 🔒 | bitta qurilmani chiqarish |
| POST | `/account/export` | 🔒 | ZIP eksport (queue) → `data_exports` |
| GET | `/account/exports/{id}` | 🔒 | holat + `download_url` (imzolangan, 15 daqiqa; ZIP: har bir jadval JSON + `transactions.csv`; arxiv 24 soat saqlanadi) |
| DELETE | `/account` | 🔒 | `{password}` → `pending_deletion`, 30 kundan keyin o‘chiriladi |
| POST | `/account/restore` | 🔒 | grace period ichida bekor qilish |

### 2.4. Dashboard ✅ (bosqich 10)

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET | `/dashboard` | 🔒 | Barcha widgetlar bitta javobda. Faqat yoqilgan widgetlar hisoblanadi, o‘chirilgani `null` |

```json
{
  "date": "2026-12-21",
  "greeting": {"part_of_day": "afternoon", "name": "Aziz"},
  "currency": "UZS",
  "widgets": [{"key": "balance", "visible": true, "order": 1}, …],
  "balance": {"total": "10000000.00", "currency": "UZS", "other_currencies": [{"currency": "USD", "total": "500.00"}], "wallets_count": 3},
  "month_summary": {"from": "2026-12-01", "to": "2026-12-21", "currency": "UZS", "income": "9000000.00", "expense": "1500000.00",
                    "net": "7500000.00", "previous_expense": "2000000.00", "expense_change_bp": -2500},
  "today_tasks": {"total": 3, "completed": 1, "overdue_count": 1, "items": [TaskResource, …]},
  "upcoming_payments": [{"date": "2026-12-23", "kind": "recurring|debt", "id": "…", "type": "expense", "title": "Internet", "amount": "250000.00", "currency": "UZS"}],
  "goals": [GoalResource, …],
  "habits": {"total": 3, "scheduled_today": 2, "done_today": 1, "best_streak": 12, "items": [{"id", "name", "icon", "color", "target_per_day", "today": {…}, "current_streak"}]},
  "insights": [{"type": "budget_exceeded|budget_warning|overdue_tasks", "severity": "critical|warning", "text": "…", "data": {…}}]
}
```

Qoidalar:
- `greeting.part_of_day`: 05–12 `morning`, 12–18 `afternoon`, qolgani `evening` (foydalanuvchi vaqt zonasida).
- `balance.total` — asosiy valyutadagi `include_in_total` va arxivlanmagan hamyonlar. Boshqa valyutalar `other_currencies` da, konvertatsiya qilinmaydi.
- `month_summary`: shu oy boshidan **hozirgacha**. `expense_change_bp` — o‘tgan oyning xuddi shu oralig‘i bilan solishtirish, basis points (−2500 = −25,00 %), o‘tgan oyda xarajat bo‘lmasa `null`. Float ishlatilmaydi.
- `today_tasks.items`: eng ko‘pi 8 ta, avval bajarilmaganlar (Planner tartibida), bekor qilinganlar kirmaydi.
- `upcoming_payments`: bugundan 7 kun ichida, eng ko‘pi 6 ta: takrorlanuvchi to‘lovlar va muddati yaqin ochiq qarzlar.
- `goals`: eng ko‘pi 3 ta faol maqsad, muddati eng yaqini birinchi.
- `habits`: bugun rejadagi yoki bajarilgan odatlar (eng ko‘pi 6 ta). Tarifda odatlar bo‘lmasa (Free) — `null`.
- `insights`: qoidaga asoslangan maslahatlar, matn `Accept-Language` bo‘yicha. Byudjet ogohlantirishi `alert_thresholds` ning eng kichigidan, oshib ketish ≥100 %. `critical` maslahatlar birinchi keladi.
- Widget tartibi va ko‘rinishi `PATCH /settings` → `dashboard_widgets`.

### 2.5. Money ✅ (bosqich 5)

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET/POST | `/wallets` | 🔒 | `meta.totals[]` — valyuta bo‘yicha jami (faqat `include_in_total`, arxivlanmagan); `?include_archived=1`. Balans yozib bo‘lmaydi — faqat `initial_balance` |
| GET/PATCH/DELETE | `/wallets/{id}` | 🔒 | tranzaksiyasi bor hamyon — faqat arxivlanadi (409, `details.suggestion = archive`); amallari bor hamyon valyutasi o‘zgarmaydi |
| GET/POST | `/categories` | 🔒 | `?filter[type]=expense` |
| PATCH/DELETE | `/categories/{id}` | 🔒 | o‘chirilsa tranzaksiyalar `category_id = NULL` emas, **qayta tayinlash** majburiy: `?reassign_to=` |
| GET/POST | `/transactions` | 🔒 | filter: `wallet_id, category_id, type, from, to, goal_id, q` |
| GET/PATCH/DELETE | `/transactions/{id}` | 🔒 | PATCH body / DELETE query'da `base_revision` (ixtiyoriy): eskirgan bo‘lsa 409 + `details.server_record`. `source = debt` bo‘lganlari — 409 (qarz orqali o‘zgaradi) |
| GET/POST | `/budgets` | 🔒 | javobda `spent`, `remaining`, `percent` |
| PATCH/DELETE | `/budgets/{id}` | 🔒 | |
| GET/POST | `/debts` | 🔒 | `?filter[status]=open&filter[direction]=lent` |
| GET/PATCH/DELETE | `/debts/{id}` | 🔒 | |
| GET/POST | `/debts/{id}/payments` | 🔒 | `{amount, paid_at?, wallet_id?}`; qoldiqdan oshsa 422; to‘lov qarzni yopadi (`status=paid`); `wallet_id` berilsa kirim/chiqim yaratiladi |
| DELETE | `/debts/{id}/payments/{paymentId}` | 🔒 | |
| GET/POST | `/recurring-transactions` | 🔒 | |
| PATCH/DELETE | `/recurring-transactions/{id}` | 🔒 | |
| GET | `/analytics/summary` | 🔒 | `?from&to` → income, expense, net, avg daily |
| GET | `/analytics/by-category` | 🔒 | `?type=expense&from&to` |
| GET | `/analytics/trend` | 🔒⭐ | `?months=` (default 6, tarif limitigacha qisqaradi; Free: 3, Plus+: 24; oshsa 426 `UPGRADE_REQUIRED`) |

**POST `/transactions`** misoli:
```json
{
  "id": "0193f6c2-7d1a-7c3e-9b1e-5b2f8a1c4d10",
  "type": "expense",
  "wallet_id": "…",
  "category_id": "…",
  "amount": "150000",
  "occurred_at": "2026-12-21T12:30:00+05:00",
  "note": "Tushlik"
}
```
`id` ixtiyoriy — klient bergan bo‘lsa va shu ID allaqachon shu foydalanuvchida mavjud bo‘lsa, **yangi yozuv yaratilmaydi**, mavjud qaytariladi (200).
ID boshqa foydalanuvchiga tegishli bo‘lsa — 409 `CONFLICT` (ma'lumot oshkor qilinmaydi).

Qoidalar (barcha kanallar uchun bir xil — REST, AI, sync; `TransactionRules`):
- `amount` — faqat string (`"150000"`, `"150000.5"`); JSON son, manfiy, `0`, valyutadan ko‘p kasr → 422.
- Summa hamyon valyutasida; `transfer_amount` — qabul qiluvchi hamyon valyutasida (valyutalar farq qilsa majburiy, bir xil bo‘lsa `amount` ga teng).
- `category_id` turi tranzaksiya turiga mos bo‘lishi kerak; transferda kategoriya bo‘lmaydi.
- Arxivlangan hamyonga yangi amal qo‘shilmaydi; begona hamyon/kategoriya/maqsad → 422.
- Ro‘yxat: `?filter[wallet_id|category_id|goal_id|type|from|to|q]`, saralash `-occurred_at`, cursor pagination.
- `DELETE` muvaffaqiyatli bo‘lsa — `200 {"success":true,"data":null}` (barcha endpointlarda shunday).

### 2.6. Planner ✅ (bosqich 6)

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET/POST | `/tasks` | 🔒 | filter: `date, from, to, status, priority, goal_id` |
| GET/PATCH/DELETE | `/tasks/{id}` | 🔒 | `?scope=single\|series` (takrorlanuvchilar uchun), `base_revision` |
| POST | `/tasks/{id}/complete` | 🔒 | |
| POST | `/tasks/{id}/reopen` | 🔒 | |
| GET | `/planner/day?date=` | 🔒 | `{date, tasks[], overdue[] (faqat bugun), payments[], summary:{total, completed}}` |
| GET | `/planner/week?start=` | 🔒 | `start` haftaning istalgan kuni — `week_starts_on` sozlamasi bo‘yicha hafta boshiga keltiriladi; `days[7]{date, tasks[], payments[]}` |
| GET | `/calendar?month=2026-12` | 🔒 | faqat bo‘sh bo‘lmagan kunlar: `days[]{date, tasks, completed, payments}` |
| GET/POST | `/reminders` | 🔒 | `{title, body?, remind_at, remindable_type?: task, remindable_id?}`; `?filter[status\|task_id]`; o‘tgan vaqt → 422 |
| PATCH/DELETE | `/reminders/{id}` | 🔒 | |

**Vazifa qoidalari:**
- Holatlar: `pending, in_progress, completed, cancelled`; `completed_at` holat bilan avtomatik boshqariladi. Yaratishda `status` berilmaydi.
- Vazifaning "kuni" — `scheduled_for`, bo‘lmasa `due_at` ning foydalanuvchi vaqt zonasidagi sanasi. Bekor qilinganlar ko‘rinishlarda chiqmaydi.
- Ro‘yxat filtrlari: `?filter[date|from|to|status|priority|goal_id]`.
- Vazifa bajarilsa/bekor qilinsa/o‘chirilsa — uning rejalashtirilgan eslatmalari `cancelled` bo‘ladi.
- `payments[]` elementi: `{kind: recurring|debt, id, type: income|expense, title, amount, currency}`.

**Takrorlanuvchi vazifalar** (`recurrence_rule`, RRULE subset): `FREQ=DAILY|WEEKLY|MONTHLY`, `INTERVAL`, `BYDAY` (faqat WEEKLY),
`BYMONTHDAY` (faqat MONTHLY), `UNTIL=YYYYMMDD` yoki `COUNT`. Server qoidani kanonik ko‘rinishda saqlaydi (`freq=weekly;byday=we,mo` → `FREQ=WEEKLY;BYDAY=MO,WE`).
- Seriyaning o‘z vazifasi — birinchi nusxa (`scheduled_for` majburiy). Keyingi nusxalar 60 kun oldinga oddiy vazifa sifatida yaratiladi
  (`recurrence_parent_id`, `source = recurring`), `nova:tasks:materialize` har kuni oynani uzaytiradi. O‘tgan kunlar to‘ldirilmaydi.
- `DELETE ?scope=single` — faqat shu kun bekor qilinadi (`cancelled`, qayta yaratilmaydi); `scope=series` — seriya va bajarilmagan nusxalari o‘chadi, bajarilganlari tarix sifatida qoladi.
- `PATCH ?scope=series` — umumiy maydonlar (title, description, priority, goal_id, all_day, due_at vaqti) kelajakdagi bajarilmagan nusxalarga o‘tadi;
  qoida yoki boshlanish sanasi o‘zgarsa kelajakdagi bajarilmagan nusxalar yangi jadval bilan almashtiriladi. Nusxada `recurrence_rule` o‘zgartirib bo‘lmaydi (422).

### 2.7. Goals ✅ (bosqich 7)

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET/POST | `/goals` | 🔒⭐ | Free: maks. 3 faol (oshsa 403 `PLAN_LIMIT_REACHED`, `details:{limit:"active_goals", allowed:3}`); `?filter[status\|type]` |
| GET/PATCH/DELETE | `/goals/{id}` | 🔒 | qayta faollashtirish (`status: active`) ham limitga tekshiriladi; o‘chirilsa vazifa/tranzaksiyalar faqat ajratiladi |
| GET | `/goals/{id}/progress` | 🔒 | `{percent, mode, current, target, currency, target_reached, milestones:{total, completed}, tasks:{total, completed}, pace:{days_left, overdue, on_track, required_per_month}\|null}` |
| POST | `/goals/{id}/contribute` | 🔒 | `{from_wallet_id, amount, note?, id?}` → maqsad hamyoniga `transfer` (`goal_id` bilan, ledger orqali); javob `{goal, transaction}`. Faqat faol `amount` maqsad, `wallet_id` majburiy, valyutalar bir xil |
| GET/POST | `/goals/{id}/milestones` | 🔒 | |
| PATCH/DELETE | `/goals/{id}/milestones/{mid}` | 🔒 | |
| PUT | `/goals/{id}/milestones/reorder` | 🔒 | `{ids:[…]}` |

**Maqsad qoidalari:**
- `progress_mode`: `amount` (`target_amount` majburiy; `type=financial` uchun default), `milestones`, `manual` (`manual_progress` 0–100).
- `current_amount` = maqsadga bog‘langan tranzaksiyalar (kirim/transfer +, chiqim −, maqsad valyutasida), har o‘zgarishda noldan qayta hisoblanadi.
- `percent` va sur'at butun sonlarda: `on_track` ⇔ bajarilgan ulush ≥ o‘tgan vaqt ulushi; `required_per_month` = qolgan summa / qolgan oylar (30 kun, yuqoriga yaxlitlanadi).
- `status=completed` → `percent=100`, `pace=null`. Bog‘langan amallari bor maqsad valyutasi o‘zgarmaydi.

### 2.8. AI

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET/POST | `/ai/conversations` | 🔒 | ro‘yxat `last_message_at DESC` (cursor); POST `{title?}` |
| GET/PATCH/DELETE | `/ai/conversations/{id}` | 🔒 | PATCH `{title}`; DELETE — soft delete |
| GET | `/ai/conversations/{id}/messages` | 🔒 | cursor, **yangisi birinchi**; faqat `user`/`assistant` (tool trafigi ko‘rinmaydi); har xabarda `pending_actions[]` |
| POST | `/ai/conversations/{id}/messages` | 🔒⭐ | `{content}` (≤ 4000 belgi) → assistant javobi + `pending_actions[]`; `throttle:ai` (20/daq) |
| POST | `/ai/conversations/{id}/messages/stream` | 🔒 | Xuddi shu turn, `text/event-stream` ko‘rinishida (pastga qarang) |
| GET | `/ai/pending-actions` | 🔒 | `?filter[status]=pending`, `?conversation_id=` |
| GET | `/ai/pending-actions/{id}` | 🔒 | |
| POST | `/ai/pending-actions/{id}/confirm` | 🔒 | `{payload_overrides?}` → qayta validatsiya → bajariladi, `status=executed`, `result:{type,id}` |
| POST | `/ai/pending-actions/{id}/reject` | 🔒 | `status=rejected` |
| GET | `/ai/usage` | 🔒 | `{date, used, limit, remaining}` (`limit=null` — cheksiz) |

**POST `/ai/conversations/{id}/messages`** javobi (`201`):
```json
{
  "message": {"id":"…","conversation_id":"…","role":"assistant","content":"150 000 so‘mlik oziq-ovqat xarajatini tayyorladim. Tasdiqlaysizmi?","created_at":"…"},
  "pending_actions": [{
    "id": "…", "conversation_id": "…", "message_id": "…", "tool_name": "create_transaction", "status": "pending",
    "summary": "Xarajat: 150 000 UZS · Oziq-ovqat · Naqd · 21.12.2026 15:00",
    "payload": {"type":"expense","amount":"150000.00","wallet_id":"…","category_id":"…","occurred_at":"2026-12-21T15:00:00+05:00"},
    "result": null, "expires_at": "2026-12-22T10:00:00Z", "decided_at": null, "executed_at": null, "created_at": "…"
  }],
  "usage": {"used": 3, "limit": 5}
}
```

**POST `/ai/conversations/{id}/messages/stream`** — server-sent events (`200`, `text/event-stream`):

| event | data | Ma'nosi |
|---|---|---|
| `delta` | `{text}` | Javob matnining navbatdagi bo‘lagi (model yozgan sari) |
| `tool` | `{name}` | Model tool ishlatyapti (ma'lumot o‘qish yoki tasdiq kartasini tayyorlash). Shu paytgacha kelgan matn — kirish so‘zi |
| `round` | `{round}` | Tool'lardan keyin yangi round: klient javobni boshidan yig‘adi |
| `done` | `/messages` javobi bilan bir xil (`message`, `pending_actions`, `usage`) | Saqlangan turn. Oqim yopiladi |
| `error` | `{code, message, status, details}` | Turn ichidagi xato (`SERVICE_UNAVAILABLE`, `PLAN_LIMIT_REACHED`, …), JSON xatolari bilan bir xil kodlar. Oqim yopiladi |

- So‘rov xatolari (401, 404 begona suhbat, 422 validatsiya, 429 throttle) oqim ochilmasdan oddiy JSON bo‘lib qaytadi.
- `Idempotency-Key` bu yerda javobni qayta bermaydi (faqat JSON javoblar saqlanadi). Kalit faqat parallel dublikatni bloklaydi.
- Oqim `done`/`error` siz uzilsa, turn serverda baribir tugagan bo‘lishi mumkin. Klient xabarni qayta yubormaydi, `GET …/messages` ni qayta yuklaydi.
- nginx: bu yo‘lda `fastcgi_buffering off`, `fastcgi_read_timeout 180s` (`infra/deploy/nginx/nova.conf`). Javobda `X-Accel-Buffering: no` ham bor.

**Pending action `payload`** — tool argumentlarining normallashgan shakli (`payload_overrides` ham faqat shu kalitlarni qabul qiladi):

| `tool_name` | payload |
|---|---|
| `create_transaction` | `type (income\|expense), amount, wallet_id, category_id?, occurred_at?, note?` (summa hamyon valyutasida) |
| `create_task` | `title, description?, scheduled_for?, due_at?, priority?, goal_id?, remind_at?` |
| `complete_task` | `task_id` |
| `contribute_to_goal` | `goal_id, from_wallet_id, amount, note?` |

**Xatolar:** limit tugagan — `403 PLAN_LIMIT_REACHED` (`details: {limit:"ai_messages_per_day", allowed, resets_at}`);
qaror qabul qilingan — `409 CONFLICT` (`details.status`); muddati o‘tgan (24 soat) — `410 ACTION_EXPIRED`;
qayta validatsiya — `422` (taklif `pending` qoladi); provayder javob bermadi — `503 SERVICE_UNAVAILABLE`
(yoki `429`): javobsiz qolgan foydalanuvchi xabari o‘chiriladi va limitdan qaytariladi — mijoz shu matnni qayta yuborishi mumkin. Begona suhbat/taklif — `404`.

### 2.9. Notifications va qurilmalar

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| POST | `/devices` | 🔒 | `{id, platform, fcm_token, name?, app_version?, os_version?}` — shu qurilmaga push tokenini biriktiradi (upsert). `fcm_token: null` — push to‘xtaydi. Begona qurilma ID'si → `404`. Bir token faqat bitta qurilmada: boshqasida bo‘lsa, u yerdan olib tashlanadi. Javob: `{id, platform, push_enabled}` (token qaytarilmaydi) |
| DELETE | `/devices/{id}` | 🔒 | Shu qurilmaga push yuborishni to‘xtatadi (`fcm_token = null`). Sessiyani tugatish — `DELETE /sessions/{id}` |
| GET | `/notifications` | 🔒 | cursor, yangisi birinchi, `?filter[unread]=1`; `meta.unread_count` (qo‘ng‘iroqcha belgisi uchun `per_page=1` yetarli) |
| POST | `/notifications/{id}/read` | 🔒 | |
| POST | `/notifications/read-all` | 🔒 | `{updated}` |

Bildirishnoma: `{id, type, title, body, data, read_at, created_at}`. `type` va `data` (ilova shu bo‘yicha kerakli ekranni ochadi):

| `type` | Qachon | `data` |
|---|---|---|
| `reminder` | `reminders.remind_at` keldi (har daqiqa) | `reminder_id, remindable_type?, remindable_id?` |
| `budget_threshold` | Oylik byudjet chegarasi (`alert_thresholds`, masalan 80/100 %) birinchi marta oshganda | `budget_id, threshold` |
| `debt_due` | Qarz muddati bugun/ertaga (mahalliy soat 09:00 dan keyin) | `debt_id` |
| `recurring_due` | Takroriy to‘lov ertaga; qo‘lda kiritiladiganlari bugun ham | `recurring_id` |

Push faqat `notifications_enabled = true` va sokin soatlardan tashqarida yuboriladi. Aks holda xabar faqat tarixga yoziladi (`channel = in_app`). Bir hodisa ikki marta xabar bermaydi (`dedup_key`).

### 2.10. Sync (offline)

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET | `/sync/changes?since=<cursor>&limit=500` | 🔒 | `{changes:{wallets:[…],transactions:[…],…}, deleted:{tasks:[id,…]}, next_since, has_more}` |
| POST | `/sync/push` | 🔒 | `{mutations:[…≤100]}` → `{results:[…]}` (tartib saqlanadi) |

Limit: `throttle:sync` — 30 so‘rov/daqiqa (foydalanuvchi bo‘yicha). Ichki REST chaqiruvlari `api` limitiga qo‘shilmaydi.

**`GET /sync/changes`**
- `since` — shaffof kursor `"{xid}.{revision}"`, birinchi marta `0` yoki yuborilmaydi. Noto‘g‘ri format → `422`.
- Yozuvlar REST resurslari bilan bir xil shaklda: `wallets, categories, transactions, budgets, debts, debt_payments, recurring_transactions, tasks, reminders, goals, goal_milestones, habits, habit_logs`. Feed'dagi `habits` jonli statistikasiz keladi (`today`, `days` yo‘q; streak — oxirgi saqlangan qiymat). Soft-delete qilinganlar `deleted` da, faqat ID bilan.
- `has_more=true` bo‘lsa, `next_since` bilan yana so‘raladi. Yangi narsa bo‘lmasa, o‘sha kursor qaytadi.
- Kursor hech qachon hali commit bo‘lmagan tranzaksiyadan o‘tib ketmaydi (ADR-004).

**`POST /sync/push`** — mutatsiya:

| Maydon | | Izoh |
|---|---|---|
| `id` | uuid | mutation id. Takror kelsa → saqlangan natija + `replayed:true` (foydalanuvchi bo‘yicha, 30 kun) |
| `entity` | | Yozish mumkin: `transactions, tasks, goals`, `habit_logs` (pastga qarang). Qolganlari → `rejected` / `ENTITY_READ_ONLY` |
| `op` | `create\|update\|delete` | |
| `record_id` | uuid | yozuv ID'si (yangi yozuvda klient UUID v7) |
| `base_revision` | int? | tahrir boshlangan versiya |
| `data` | object | REST maydonlari (`POST`/`PATCH` dagidek) |
| `base` | object? | tahrir boshlangan qiymatlar (field-level merge uchun) |
| `client_updated_at` | ISO 8601? | Planner/Goals'da last-write-wins uchun |

Natija: `{id, record_id, status, record?, reason?, fields?, server_record?, discarded?, error?}`

| `status` | Ma'nosi |
|---|---|
| `applied` | Qo‘llandi. `record` — yangi holat. `discarded` — LWW'da eskirgan maydonlar |
| `duplicate` | Allaqachon bor yoki o‘chirilgan. Hech narsa o‘zgarmadi |
| `conflict` | `reason: changed` (ikki tomon bir maydonni o‘zgartirgan; `fields`, `server_record`) yoki `deleted` |
| `rejected` | Validatsiya/huquq xatosi: `error{code, message, fields}`. `ID_CONFLICT` — ID boshqa foydalanuvchiniki (hech narsa oshkor qilinmaydi) |
| `error` | Vaqtinchalik server xatosi. Eslab qolinmaydi; klient shu joydan to‘xtaydi va keyin qayta yuboradi |

Har bir mutatsiya REST bilan bir xil route, FormRequest va Action orqali o‘tadi: validatsiya, egalik, audit va balans bir xil.

**Odat belgisi (`habit_logs`)** — kun bo‘yicha mutlaq qiymat:
- Shakl: `{entity:"habit_logs", op:"update", record_id:<habit id>, data:{date:"Y-m-d", count, note?}}`.
- Yuborilishi `PUT /habits/{id}/logs/{date}` bilan bir xil: tarif, sana oralig‘i va `count` validatsiyasi ham o‘sha.
- Takrorlash yoki tartib o‘zgarishi zarar qilmaydi: oxirgi yuborilgan qiymat qoladi.
- `record` — o‘sha kunning log'i, `count=0` bo‘lsa `null` (kun o‘chadi).
- Xatolar: begona yoki yo‘q odat → `rejected/NOT_FOUND`; o‘chirilgan odat → `conflict/deleted`; noto‘g‘ri sana → `rejected/INVALID_DATE`; `update` dan boshqa op → `ENTITY_READ_ONLY`.

Konflikt qoidalari: `DEVELOPMENT.md` §8.

### 2.12. Habits ✅ (bosqich 18)

Plus/Pro funksiyasi. Free tarifda yaratish, tahrirlash va belgilash → **426 `UPGRADE_REQUIRED`** `details:{feature:"habits"}`. Ko‘rish va o‘chirish har doim mumkin: tarif tushirilsa ham ma'lumot foydalanuvchida qoladi.

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET | `/habits?filter[archived]=0\|1` | 🔒 | ro‘yxat (eng ko‘pi 200) + `meta.plan_allows` |
| POST | `/habits` | 🔒 | `{id?, name, description?, icon?, color?, frequency: daily\|weekly, weekdays?: [1..7], target_per_day: 1..100, reminder_time?: "HH:MM"}`. `weekly` uchun `weekdays` majburiy (ISO, 1 = dushanba) |
| GET | `/habits/{id}` | 🔒 | + so‘nggi 35 kun (`days`) |
| PATCH | `/habits/{id}` | 🔒 | qisman yangilash, `is_archived`, `base_revision` → 409 |
| DELETE | `/habits/{id}` | 🔒 | odat va belgilari soft-delete qilinadi |
| PUT | `/habits/{id}/logs/{Y-m-d}` | 🔒 | `{count: 0..1000, note?}` — o‘sha kunning **mutlaq** soni (takrorlansa natija o‘zgarmaydi). `0` — belgini olib tashlaydi. Sana foydalanuvchi vaqt zonasidagi bugun yoki o‘tgan 365 kun ichida; kelajak → 422 |
| GET | `/habits/{id}/logs?from&to` | 🔒 | standart: so‘nggi 90 kun |

`HabitResource`: `{id, name, description, icon, color, frequency, weekdays, target_per_day, reminder_time, is_archived, current_streak, longest_streak, today:{date, count, done, scheduled}, completion_rate_30d, days:[{date, count, done, scheduled}] (7 yoki 35), revision, …}`

Streak qoidalari (`Habits/Support/StreakCalculator`) — foydalanuvchi vaqt zonasidagi kunlar bo‘yicha:
- Kun **bajarilgan** hisoblanadi, agar `count ≥ target_per_day`.
- Streakni faqat **rejadagi** kun uzadi. `weekly` odatda boshqa kunlar o‘tkazib yuboriladi. Rejadan tashqari bajarilgan kun ham hisobga kiradi.
- Bugun hali tugamagan, shuning uchun bajarilmagan bugun streakni uzmaydi.
- `completion_rate_30d` — butun foiz (pastga yaxlitlanadi), bugun faqat bajarilgan bo‘lsa hisoblanadi. Hali reja bo‘lmasa `null`.
- Streak o‘qishda hisoblanadi: kun o‘tishi bilan o‘z-o‘zidan kamayadi. `habits.current_streak`/`longest_streak` ustunlari har belgilashda yangilanadi (AI va tez o‘qish uchun).

Eslatma: `reminder_time` → `nova:habits:remind` (har daqiqa). Bugun rejada bo‘lsa va hali bajarilmagan bo‘lsa yuboriladi; kuniga bitta (`dedup_key habit:{id}:{sana}`). Tarif tushirilsa, eslatmalar to‘xtaydi.

### 2.13. Memory ✅ (bosqich 19)

Pro funksiyasi. Yaratish va tahrirlash Free/Plus'da → **426 `UPGRADE_REQUIRED`** `details:{feature:"memory"}`. Ko‘rish, qidirish va o‘chirish har doim mumkin.
Turlar: `text`, `link` (JSON bilan) va `voice`, `document` (fayl bilan, bosqich 25).

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET | `/notes?filter[tag]&filter[pinned]&filter[type]&per_page&cursor` | 🔒 | qadalganlar birinchi, keyin eng yangilari + `meta.plan_allows` |
| POST | `/notes` | 🔒 | `{id?, type: text\|link, title?, content?, url?, tags?: [≤10], is_pinned?}`. `text` uchun sarlavha yoki matn shart; `link` uchun `url` (faqat http/https). Matn ≤ 20 000 belgi |
| POST | `/notes/files` | 🔒 | multipart: `file` (≤ 20 MB), `id?`, `kind?: voice\|document`, `title?`, `content?` (izoh), `tags[]?`, `is_pinned?`. Turi fayl **mazmunidan** aniqlanadi (audio → `voice`, qolgani → `document`). 10/daqiqa |
| GET | `/notes/{id}` | 🔒 | fayli bor qaydda `file: {mime_type, size_bytes}`, aks holda `file: null` |
| GET | `/notes/{id}/file` | 🔒 | `{url, mime_type, size_bytes, expires_at}` — 15 daqiqalik imzolangan havola. Faylsiz qayd → 404 |
| GET | `/notes/{id}/file/download?expires&signature` | imzo | faylning o‘zi. Token kerak emas (pleyer/ko‘ruvchi ocha oladi); imzo buzilgan yoki muddati o‘tgan → 403, qayd o‘chirilgan → 404 |
| PATCH | `/notes/{id}` | 🔒 | `type` va fayl o‘zgarmaydi (sarlavha, izoh, teglar, qadash o‘zgaradi); `base_revision` → 409 |
| DELETE | `/notes/{id}` | 🔒 | soft delete; fayl darhol o‘chiriladi |
| GET | `/notes/search?q&tag&limit` | 🔒 | `[{note, match: keyword\|semantic, snippet}]`, `meta.mode`. 30/daqiqa |
| GET | `/notes/tags` | 🔒 | `[{tag, count}]`, ko‘pi birinchi |

Qoidalar:
- Teglar normallanadi: `#` olib tashlanadi, kichik harf, apostrof bitta shaklga (`o‘ o' oʻ` → `o'`), bo‘shliq → `-`, takrorlar olib tashlanadi.
- `content` bazada **shifrlangan** (Laravel `encrypted`). Shuning uchun so‘z bo‘yicha qidiruv PHP'da, faqat shu foydalanuvchining oxirgi 2000 qaydi ustida ishlaydi. Har bir so‘z mos kelishi shart; vazn: sarlavha 3, teg 2, matn 1.
- Semantik qidiruv (`meta.mode = semantic`) ikki shart bajarilganda yoqiladi: PostgreSQL'da pgvector bor (`notes.embedding vector(1024)`, HNSW) va embeddings provayderi sozlangan (`NOVA_EMBEDDINGS_DRIVER=voyage`). Natijalar so‘z bo‘yicha topilganlar bilan birlashtiriladi: aniq moslik doim yuqorida. Provayder ishlamasa, so‘z bo‘yicha qidiruv ishlayveradi.
- Audit'ga matn yozilmaydi, faqat o‘zgargan maydon nomlari.

Fayllar (ovozli va hujjatli qaydlar):
- Ruxsat etilgan turlar `config/nova.php` → `memory.files.voice|document` ro‘yxatida: m4a/aac/mp3/ogg/opus/wav/webm, PDF, txt/csv/md, Word/Excel/ODF, JPEG/PNG/WebP/HEIC. Mazmun HTML yoki boshqa narsa bo‘lsa (nomi `.pdf` bo‘lsa ham) → 422.
- Android yozuvlari MP4 konteynerda keladi va `video/mp4` deb aniqlanadi. Bu tur faqat `kind=voice` bilan qabul qilinadi va `audio/mp4` sifatida saqlanadi.
- Fayl private diskda `notes/{user_id}/{uuid}.{ext}` nomi bilan saqlanadi (`NOVA_MEMORY_DISK`). Mijoz bergan fayl nomi hech qayerda ishlatilmaydi va saqlanmaydi.
- Foydalanuvchi uchun umumiy joy: `NOVA_MEMORY_QUOTA_MB` (standart 1024). Oshsa → 403 `PLAN_LIMIT_REACHED` `details:{limit:"memory_storage_mb", allowed}`.
- Yuklab olishda `X-Content-Type-Options: nosniff` va `Content-Security-Policy: default-src 'none'; sandbox` yuboriladi. Audio, rasm va PDF `inline`, qolganlari `attachment` bo‘ladi.
- Ma'lumot eksporti (`/account/export`) fayllarni `files/{note_id}.{ext}` sifatida o‘z ichiga oladi; `notes.json` dagi `file` maydoni shu nomni ko‘rsatadi.
- Hisob o‘chirilganda (purge) `notes/{user_id}` papkasi butunlay o‘chiriladi.

### 2.11. Subscription

| Metod | Yo‘l | | Izoh |
|---|---|---|---|
| GET | `/plans` | 🔓 | tariflar va limitlar |
| GET | `/subscription` | 🔒 | joriy tarif + foydalanish |
| POST | `/subscription/checkout` | 🔒 | **501 `NOT_IMPLEMENTED`** — to‘lov provayderi ulanmagan (soxta to‘lov yo‘q) |

---

## 3. Avtorizatsiya modeli

1. `auth:sanctum` — barcha 🔒 endpointlar.
2. **Route model binding** foydalanuvchi bo‘yicha cheklangan: `{wallet}` faqat `auth()->user()->wallets()` ichidan qidiriladi → begona ID → **404**.
3. Policy'lar (`WalletPolicy`, `TransactionPolicy` …) — ikkinchi himoya qatlami.
4. FormRequest'larda bog‘langan ID'lar (`wallet_id`, `category_id`, `goal_id`) **foydalanuvchiga tegishliligi** tekshiriladi (`Rule::exists(...)->where('user_id', …)`).
5. Tarif limitlari — `EnsurePlanAllows` middleware / `PlanLimiter` servisi.

## 4. Versiyalash

- `/api/v1` — breaking change bo‘lmaydi; yangi maydonlar qo‘shilishi mumkin (klient noma'lum maydonlarni e'tiborsiz qoldiradi).
- Breaking change → `/api/v2`, v1 kamida 6 oy qo‘llab-quvvatlanadi.
- OpenAPI 3.1 sxemasi: `backend/docs/openapi.yaml` (bosqich 2 dan boshlab kod bilan birga yangilanadi).
