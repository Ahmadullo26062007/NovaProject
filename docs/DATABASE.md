# NOVA — Database dizayni

> PostgreSQL 17 · Versiya 0.1 · Sana: 2026-12-21

---

## 1. Umumiy qoidalar

| Qoida | Tafsilot |
|---|---|
| **Primary key** | `uuid` (UUID **v7** — vaqt bo‘yicha tartiblangan, B-tree indeksga do‘st). ID'ni server ham, **offline klient ham** yaratishi mumkin (idempotency uchun muhim). |
| **Egalik** | Foydalanuvchiga tegishli **har bir** jadvalda `user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE`. Tizim kategoriyalari ham har bir foydalanuvchiga nusxa sifatida yoziladi → "NULL egasi" holati yo‘q. |
| **Pul** | `*_minor BIGINT` — valyutaning eng kichik birligida (UZS: tiyin, 1 so‘m = 100). **Float/real/double hech qachon ishlatilmaydi.** Har bir summa yonida `currency char(3)` (ISO 4217). PHP'da `brick/money`, Dart'da `decimal`. |
| **Vaqt** | `timestamptz` (UTC'da saqlanadi). Kalendar sanalari (byudjet oyi, `scheduled_for`) — `date`. Foydalanuvchi vaqt mintaqasi `users.timezone`. |
| **Soft delete** | Sinxronlanadigan jadvallarda `deleted_at` — offline klientlarga "tombstone" yetkazish uchun. Hisob o‘chirilganda esa **hard delete** (cascade). |
| **Revision** | Sinxronlanadigan jadvallarda `revision BIGINT NOT NULL` — global `nova_revision_seq` ketma-ketligidan **trigger** orqali har INSERT/UPDATE'da beriladi. Ikki vazifa: (1) change feed (`GET /sync/changes?since=`), (2) optimistic concurrency (klient `base_revision` yuboradi). |
| **Enum'lar** | `varchar` + `CHECK` constraint (Postgres native ENUM o‘zgartirish qiyin). PHP tomonida backed enum. |
| **JSON** | Faqat `jsonb`; qidiriladigan maydonlar uchun GIN indeks. |
| **Matn qidiruvi** | `citext` (email), keyinchalik `pg_trgm` (tranzaksiya izohi), `pgvector` (Memory). |
| **Nomlash** | Jadval — ko‘plik `snake_case`; FK — `<singular>_id`; indeks — `idx_<table>_<cols>`. |

### 1.1. Sinxronlanadigan jadvallar (syncable)

`wallets, categories, transactions, budgets, debts, debt_payments, recurring_transactions,
tasks, goals, goal_milestones, reminders, habits, habit_logs, notes`

Ularning barchasida: `id, user_id, revision, revision_xid, created_at, updated_at, deleted_at`.

`revision_xid bigint` — qatorni oxirgi yozgan tranzaksiya ID'si. Uni o‘sha trigger qo‘yadi (bosqich 17). Change feed kursori `(revision_xid, revision)` bo‘yicha ishlaydi. **IX** `(user_id, revision_xid, revision)`. Ro‘yxat kodda: `Syncable::TABLES`.

---

## 2. ER diagramma

```mermaid
erDiagram
    users ||--|| user_settings : has
    users ||--o{ wallets : owns
    users ||--o{ categories : owns
    users ||--o{ transactions : owns
    users ||--o{ budgets : owns
    users ||--o{ debts : owns
    users ||--o{ recurring_transactions : owns
    users ||--o{ tasks : owns
    users ||--o{ goals : owns
    users ||--o{ reminders : owns
    users ||--o{ habits : owns
    users ||--o{ notes : owns
    users ||--o{ ai_conversations : owns
    users ||--o{ devices : owns
    users ||--o{ notifications : receives
    users ||--o{ subscriptions : has
    users ||--o{ audit_logs : "actor of"

    wallets ||--o{ transactions : "source wallet"
    wallets ||--o{ transactions : "transfer target"
    categories ||--o{ transactions : classifies
    categories ||--o{ budgets : limits
    categories ||--o{ categories : parent
    recurring_transactions ||--o{ transactions : generates
    debts ||--o{ debt_payments : "repaid by"
    debt_payments |o--o| transactions : "money movement"
    goals ||--o{ goal_milestones : has
    goals ||--o{ tasks : "linked tasks"
    goals ||--o{ transactions : "contributions"
    goals |o--o| wallets : "savings wallet"
    tasks ||--o{ reminders : "remindable"
    habits ||--o{ habit_logs : logs
    ai_conversations ||--o{ ai_messages : contains
    ai_conversations ||--o{ ai_pending_actions : proposes
    plans ||--o{ subscriptions : "plan"
```

---

## 3. Jadvallar

Belgilar: **PK** primary key · **FK** foreign key · **U** unique · **IX** index · **CK** check.

### 3.1. Identity

#### `users`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| name | varchar(100) | |
| email | citext NULL, **U** | `email` yoki `phone` dan kamida bittasi (CK) |
| phone | varchar(20) NULL, **U** | E.164 (`+998901234567`) |
| email_verified_at, phone_verified_at | timestamptz NULL | |
| password | varchar(255) | bcrypt/argon2id hash |
| avatar_path | varchar NULL | |
| locale | varchar(5) default `uz` | CK: `uz, ru, en` |
| timezone | varchar(64) default `Asia/Tashkent` | |
| base_currency | char(3) default `UZS` | |
| status | varchar(20) default `active` | CK: `active, pending_deletion, suspended` |
| deletion_requested_at | timestamptz NULL | 30 kun grace → hard delete job |
| last_login_at | timestamptz NULL | |
| created_at, updated_at | timestamptz | |

#### `user_settings` (1:1)
| Ustun | Tur | Izoh |
|---|---|---|
| user_id | uuid PK, FK→users CASCADE | |
| theme | varchar(10) default `system` | CK: `light, dark, system` |
| week_starts_on | smallint default 1 | 1 = dushanba |
| notifications_enabled | boolean default true | |
| quiet_hours_start, quiet_hours_end | time NULL | |
| dashboard_widgets | jsonb | `[{"key":"balance","visible":true,"order":1}, …]` |
| ai_preferences | jsonb default `{}` | ton, javob tili |
| biometric_lock | boolean default false | klient uchun flag |
| created_at, updated_at | timestamptz | |

#### `personal_access_tokens` (Sanctum, UUID morph)
Standart Sanctum jadvali; `tokenable` → `uuidMorphs`. Har bir qurilmaga alohida token, `expires_at` bilan.

#### `otp_codes`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| identifier_hash | char(64) **IX** | `sha256(lower(email|phone))` — raqam/email ochiq saqlanmaydi |
| purpose | varchar(20) | CK: `register, login, reset_password, change_contact` |
| code_hash | varchar(255) | kod hash'lanadi |
| attempts | smallint default 0 | maks. 5 |
| expires_at, consumed_at | timestamptz | |
| created_at | timestamptz | |

### 3.2. Money

#### `wallets`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | **IX** `(user_id, is_archived)` |
| name | varchar(60) | **U** `(user_id, lower(name)) WHERE deleted_at IS NULL` |
| type | varchar(20) | CK: `cash, card, bank, savings, other` |
| currency | char(3) | |
| initial_balance_minor | bigint default 0 | |
| balance_minor | bigint default 0 | **Kesh qiymat** — faqat `WalletLedger` servisi o‘zgartiradi |
| include_in_total | boolean default true | |
| is_archived | boolean default false | |
| color, icon | varchar NULL | |
| sort_order | int default 0 | |
| revision, created_at, updated_at, deleted_at | | |

> **Invariant:** `balance_minor = initial_balance_minor + Σ(effekt)` (o‘chirilmagan tranzaksiyalar).
> Effekt: income `+amount`, expense `−amount`, transfer manba hamyonida `−amount`, qabul qiluvchida `+transfer_amount`.
> `php artisan nova:money:reconcile` invariantni tekshiradi va farqni audit log'ga yozadi.

#### `categories`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| parent_id | uuid NULL FK→categories SET NULL | 1 daraja ichma-ich |
| type | varchar(10) | CK: `income, expense` |
| name | varchar(60) | |
| system_key | varchar(40) NULL | default kategoriya kaliti (`food`, `transport`…) — tarjima uchun |
| icon, color | varchar | |
| is_archived | boolean | |
| sort_order | int | |
| revision, created_at, updated_at, deleted_at | | |

**U** `(user_id, type, lower(name)) WHERE deleted_at IS NULL`; **U** `(user_id, system_key) WHERE system_key IS NOT NULL`.
Ro‘yxatdan o‘tishda 17 ta default kategoriya (`DefaultCategories`) foydalanuvchi tilida nusxalanadi.

#### `transactions`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | klient yaratishi mumkin (offline) |
| user_id | uuid FK | |
| type | varchar(10) | CK: `income, expense, transfer` |
| wallet_id | uuid FK→wallets RESTRICT | manba hamyon |
| transfer_wallet_id | uuid NULL FK→wallets RESTRICT | faqat `transfer` uchun (CK) |
| category_id | uuid NULL FK→categories SET NULL | `transfer` da NULL |
| amount_minor | bigint | CK `> 0` |
| currency | char(3) | = wallet.currency |
| transfer_amount_minor | bigint NULL | turli valyutali transfer uchun |
| occurred_at | timestamptz | |
| note | varchar(500) NULL | |
| goal_id | uuid NULL FK→goals SET NULL | maqsadga hissa |
| recurring_transaction_id | uuid NULL FK SET NULL | |
| recurring_occurrence | date NULL | takroriy qoidaning qaysi sanasi uchun yaratilgan |
| source | varchar(10) | CK: `manual, ai, recurring, debt, import` |
| revision, created_at, updated_at, deleted_at | | |

**IX:** `(user_id, occurred_at DESC, id)` (asosiy ro‘yxat, cursor pagination),
`(user_id, wallet_id, occurred_at)`, `(user_id, category_id, occurred_at)`, `(user_id, revision)`.

> Kelajakda (10M+ qator): `occurred_at` bo‘yicha oylik partitioning.

#### `budgets`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| category_id | uuid NULL FK CASCADE | NULL = umumiy oylik byudjet |
| period | varchar(10) default `monthly` | CK: `monthly` (keyin `weekly`) |
| amount_minor | bigint | CK `> 0` |
| currency | char(3) | |
| alert_thresholds | jsonb default `[80,100]` | % |
| starts_on | date | oyning 1-kuni |
| ends_on | date NULL | |
| revision, created_at, updated_at, deleted_at | | |

**U** `(user_id, category_id, period) NULLS NOT DISTINCT WHERE deleted_at IS NULL`.

#### `debts`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| direction | varchar(10) | CK: `lent` (men berdim), `borrowed` (men oldim) |
| counterparty_name | varchar(100) | |
| counterparty_phone | varchar(20) NULL | |
| amount_minor | bigint | CK `> 0` |
| paid_minor | bigint default 0 | kesh; CK `paid_minor <= amount_minor` |
| currency | char(3) | |
| wallet_id | uuid NULL FK SET NULL | boshlang‘ich pul harakati |
| initial_transaction_id | uuid NULL UNIQUE FK→transactions SET NULL | qarz berilganda/olinganda yaratilgan tranzaksiya (`source = debt`); summa o‘zgarsa shu tranzaksiya ham o‘zgaradi |
| issued_at | date | |
| due_date | date NULL | eslatma uchun |
| status | varchar(10) | CK: `open, paid, cancelled` |
| note | varchar(500) NULL | |
| revision, created_at, updated_at, deleted_at | | |

**IX** `(user_id, status, due_date)`.

#### `debt_payments`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| debt_id | uuid FK→debts CASCADE | |
| amount_minor | bigint | CK `> 0` |
| paid_at | timestamptz | |
| wallet_id | uuid NULL FK SET NULL | |
| transaction_id | uuid NULL FK→transactions SET NULL, **U** | hamyondagi pul harakati |
| note | varchar(255) NULL | |
| revision, created_at, updated_at, deleted_at | | |

#### `recurring_transactions`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| type | varchar(10) | CK: `income, expense` |
| wallet_id | uuid FK CASCADE | |
| category_id | uuid NULL FK SET NULL | |
| amount_minor, currency | | |
| note | varchar(255) NULL | |
| frequency | varchar(10) | CK: `daily, weekly, monthly, yearly` |
| interval | smallint default 1 | har N davrda |
| day_of_month | smallint NULL | 1–31 (oy oxiriga clamp) |
| weekdays | jsonb NULL | weekly uchun `[1,3,5]` (1 = dushanba) |
| starts_on | date | |
| ends_on | date NULL | |
| next_run_on | date **IX** `(is_active, next_run_on)` | scheduler shu bo‘yicha oladi |
| last_run_on | date NULL | |
| auto_create | boolean default true | false → faqat eslatma |
| is_active | boolean | |
| revision, created_at, updated_at, deleted_at | | |

> Idempotency: `transactions` da **U** `(recurring_transaction_id, recurring_occurrence)` — bitta qoida bitta sana uchun ikki marta tranzaksiya yarata olmaydi.

### 3.3. Planner

#### `tasks`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| goal_id | uuid NULL FK→goals SET NULL | |
| title | varchar(200) | |
| description | text NULL | |
| status | varchar(15) | CK: `pending, in_progress, completed, cancelled` |
| priority | varchar(10) | CK: `low, medium, high, urgent` |
| scheduled_for | date NULL | qaysi kunga rejalashtirilgan |
| due_at | timestamptz NULL | deadline |
| all_day | boolean default true | |
| completed_at | timestamptz NULL | |
| recurrence_rule | varchar(255) NULL | RRULE subset |
| recurrence_parent_id | uuid NULL FK→tasks CASCADE | seriya nusxasi |
| sort_order | int | |
| source | varchar(10) | `manual, ai, recurring` |
| revision, created_at, updated_at, deleted_at | | |

**IX:** `(user_id, scheduled_for)`, `(user_id, status, due_at)`, `(user_id, goal_id)`, `(user_id, revision)`.
**U** `(recurrence_parent_id, scheduled_for) WHERE deleted_at IS NULL AND recurrence_parent_id IS NOT NULL` — seriyaning bir kunida bitta tirik nusxa (seriya tahririda o‘chirilgan nusxa o‘rniga yangisi yaratilishi mumkin; bitta kunni o‘chirish esa `status = cancelled` — istisno sifatida qoladi).

#### `reminders`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| remindable_type, remindable_id | varchar, uuid NULL | `task, debt, recurring_transaction, goal, habit` yoki mustaqil |
| title | varchar(200) | |
| body | varchar(500) NULL | |
| remind_at | timestamptz | |
| status | varchar(10) | CK: `scheduled, sent, cancelled, failed` |
| sent_at | timestamptz NULL | |
| revision, created_at, updated_at, deleted_at | | |

**IX** `(status, remind_at)` — scheduler har daqiqada `remind_at <= now()` larni oladi; `(remindable_type, remindable_id)`.

### 3.4. Goals

#### `goals`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| title | varchar(150) | |
| description | text NULL | |
| type | varchar(15) | CK: `financial, habit, learning, general` |
| status | varchar(15) | CK: `active, completed, archived, cancelled` |
| progress_mode | varchar(15) | CK: `amount, milestones, manual` |
| target_amount_minor | bigint NULL | `amount` rejimida majburiy (CK) |
| current_amount_minor | bigint default 0 | kesh: bog‘langan tranzaksiyalar yig‘indisi |
| currency | char(3) NULL | |
| wallet_id | uuid NULL FK→wallets SET NULL | jamg‘arma hamyoni |
| manual_progress | smallint default 0 | CK 0–100 |
| starts_on | date | |
| target_date | date NULL | CK `>= starts_on` |
| completed_at | timestamptz NULL | |
| icon, color | varchar NULL | |
| revision, created_at, updated_at, deleted_at | | |

**IX** `(user_id, status)`.

#### `goal_milestones`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | (egalikni tez tekshirish uchun denormalizatsiya) |
| goal_id | uuid FK CASCADE | |
| title | varchar(150) | |
| target_date | date NULL | |
| is_completed | boolean | |
| completed_at | timestamptz NULL | |
| sort_order | int | |
| revision, created_at, updated_at, deleted_at | | |

### 3.5. Habits (bosqich 18)

#### `habits`
`id, user_id, name, description, icon, color, frequency (daily|weekly), weekdays jsonb,
target_per_day smallint, reminder_time time NULL, current_streak int, longest_streak int,
is_archived, revision, created_at, updated_at, deleted_at`

#### `habit_logs`
`id, user_id, habit_id FK CASCADE, logged_on date, count smallint, note, revision, timestamps, deleted_at`
**U** `(habit_id, logged_on)` — o‘chirilgan (soft-delete) belgi o‘sha kuni qayta belgilansa, yangi qator yaratilmaydi, eski qator tiklanadi.
`current_streak`/`longest_streak` — har belgilashda yangilanadigan kesh. API ularni "bugun"ga nisbatan jonli hisoblaydi (API.md §2.12).

### 3.6. Memory (bosqich 19)

#### `notes`
`id, user_id, type (text|voice|document|link), title, content text (**encrypted at rest**, Laravel
`encrypted` cast), url, file_path, mime_type, size_bytes, tags jsonb (GIN), is_pinned,
revision, timestamps, deleted_at, content_hash char(64), embedded_at`.
- `embedding vector(1024)` + `notes_embedding_hnsw` (cosine) — **faqat pgvector o‘rnatilgan serverda** qo‘shiladi; migratsiya `pg_available_extensions` ni tekshiradi. Docker image: `pgvector/pgvector:pg17`.
- `content_hash` — embedding qilingan matnning HMAC'i (`APP_KEY` bilan). Matnning o‘zi emas: o‘zgarmagan qayd qayta embed qilinmaydi.
- Model bu ustunni oddiy so‘rovlarda yuklamaydi (`Note::COLUMNS`, global scope `without_embedding`).
- `file_path, mime_type, size_bytes` — `voice`/`document` qaydlarning fayli (bosqich 25). `file_path` private diskdagi ichki yo‘l; API'da hech qachon ko‘rsatilmaydi. O‘chirishda `file_path` null bo‘ladi va fayl darhol o‘chiriladi.
- `notes` change feed'ga hali kirmaydi (Memory onlayn ishlaydi).

### 3.7. AI

#### `ai_conversations`
`id, user_id, title, last_message_at, created_at, updated_at, deleted_at` · **IX** `(user_id, last_message_at DESC)`.

#### `ai_messages`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| conversation_id | uuid FK CASCADE | **IX** `(conversation_id, created_at)` |
| user_id | uuid FK | |
| role | varchar(10) | CK: `user, assistant, tool` |
| content | text NULL | |
| tool_calls | jsonb NULL | assistant'ning tool chaqiruvlari `[{id,name,input}]` |
| provider_content | jsonb NULL | provayderning xom bloklari (Anthropic: thinking + tool_use) — keyingi so‘rovda **o‘zgarishsiz** qayta yuboriladi (prompt cache, preserved thinking) |
| tool_call_id, tool_name | varchar NULL | `tool` rolidagi natija uchun |
| provider, model | varchar NULL | |
| input_tokens, output_tokens | int NULL | xarajatni kuzatish |
| created_at | timestamptz | mikrosekund aniqlikda — bitta turn ichidagi tartib deterministik |

#### `ai_pending_actions`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| conversation_id | uuid FK CASCADE | |
| message_id | uuid NULL FK→ai_messages SET NULL | |
| tool_name | varchar(60) | masalan `create_transaction` |
| payload | jsonb | **validatsiyadan o‘tgan** argumentlar |
| summary | varchar(500) | foydalanuvchiga ko‘rsatiladigan matn |
| status | varchar(10) | CK: `pending, confirmed, rejected, expired, executed, failed` |
| result | jsonb NULL | yaratilgan obyekt `{type,id}` |
| error | varchar(500) NULL | |
| expires_at | timestamptz | default +24 soat |
| decided_at, executed_at | timestamptz NULL | |
| created_at, updated_at | timestamptz | |

**IX** `(user_id, status, created_at)`. Tasdiqlash `SELECT … FOR UPDATE` + status `pending` tekshiruvi → ikki marta bajarilmaydi.

#### `ai_usage_daily` (qo‘shimcha)
`user_id, usage_date date, messages int, input_tokens bigint, output_tokens bigint` · **PK** `(user_id, usage_date)`.

### 3.8. Notifications va qurilmalar

#### `devices`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | klient tomonidan yaratilgan qurilma ID'si |
| user_id | uuid FK | |
| platform | varchar(10) | CK: `android, ios, web` |
| fcm_token | text NULL **U** | |
| name, app_version, os_version | varchar NULL | |
| locale | varchar(5) | |
| token_id | bigint NULL FK→personal_access_tokens SET NULL | qaysi sessiyaga bog‘liq |
| last_seen_at | timestamptz | |
| created_at, updated_at | | |

#### `notifications`
`id uuid, user_id FK, type varchar(60), title, body, data jsonb, channel (push|in_app),
dedup_key varchar(150) NULL, read_at, sent_at, created_at` · **IX** `(user_id, read_at, created_at DESC)`,
**U** `(user_id, dedup_key) WHERE dedup_key IS NOT NULL`. Kalit namunalari: `reminder:{id}:{remind_at}`, `budget:{id}:{YYYY-MM}:{foiz}`,
`debt:{id}:{sana}:{today|tomorrow}`, `recurring:{id}:{sana}:{…}`. `channel = push` — yaratilganda push ruxsat etilgan;
`sent_at` — kamida bitta qurilmaga yetkazilgan.

### 3.9. Billing

#### `plans` (qo‘shimcha, seed qilinadi)
`code varchar(20) PK (free|plus|pro), name, price_minor bigint, currency, interval (month),
limits jsonb ({"ai_messages_per_day":5,"active_goals":3,…}), features jsonb, is_active, sort_order, timestamps`

#### `subscriptions`
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid FK | |
| plan_code | varchar(20) FK→plans | |
| status | varchar(15) | CK: `active, trialing, past_due, cancelled, expired` |
| provider | varchar(15) | CK: `system, click, payme, manual` |
| provider_reference | varchar NULL | |
| current_period_start, current_period_end | timestamptz NULL | Free uchun NULL |
| cancel_at_period_end | boolean | |
| cancelled_at | timestamptz NULL | |
| created_at, updated_at | | |

**U** `(user_id) WHERE status IN ('active','trialing','past_due')` — bir vaqtda bitta faol obuna.
Kelajakda: `payments` (provider tranzaksiyalari, webhook idempotency).

### 3.10. Xavfsizlik va infratuzilma

#### `audit_logs` (append-only)
| Ustun | Tur | Izoh |
|---|---|---|
| id | uuid PK | |
| user_id | uuid NULL FK SET NULL | |
| actor | varchar(10) | `user, ai, system` |
| action | varchar(80) | `transaction.created`, `auth.login`, `ai_action.confirmed` |
| subject_type, subject_id | varchar, uuid NULL | |
| changes | jsonb NULL | `{old:{…}, new:{…}}` — **maxfiy maydonlar olib tashlangan** |
| ip_address | inet NULL | |
| user_agent | varchar(255) NULL | |
| request_id | uuid NULL | |
| created_at | timestamptz | **IX** `(user_id, created_at DESC)`, `(subject_type, subject_id)` |

#### `idempotency_keys`
`user_id, key varchar(100), request_hash char(64), status_code smallint, response text, created_at, expires_at`
· **PK** `(user_id, key)` · 24 soat saqlanadi. `response` — `text` (jsonb emas: replay baytma-bayt bir xil bo‘lishi uchun).

#### `sync_mutations` (bosqich 17)
`id uuid` (mutation id), `user_id` FK CASCADE, `entity varchar(40)`, `op varchar(10)`, `record_id uuid`, `status varchar(12)` (`applied|duplicate|conflict|rejected`), `result jsonb`, `created_at` · **PK** `(user_id, id)` · 30 kun saqlanadi (`nova:sync:prune`, har kuni 03:30).

#### `data_exports`
`id, user_id, status (queued|processing|ready|failed|expired), file_path, expires_at, timestamps`.

#### Laravel servis jadvallari
`failed_jobs`, `job_batches` (queue Redis'da; DB'da faqat muvaffaqiyatsizlar). Cache va sessiya — Redis.

---

## 4. Tranzaksion yaxlitlik (moliya)

Har bir moliyaviy o‘zgarish **bitta DB transaction** ichida:

```
BEGIN;
  SELECT … FROM wallets WHERE id IN (:old_wallet, :new_wallet) ORDER BY id FOR UPDATE;  -- deadlock'dan qochish uchun tartib bilan
  -- 1) eski effektni qaytarish (update/delete holatida)
  -- 2) tranzaksiya qatorini yozish
  -- 3) yangi effektni qo‘llash
  -- 4) goal.current_amount_minor / debt.paid_minor keshini yangilash
  -- 5) audit_logs ga yozish
COMMIT;
```

- Balans hech qachon klientdan qabul qilinmaydi — har doim serverda hisoblanadi.
- `nova:wallets:reconcile` (kunlik 04:00) — invariantni tekshiradi; `--fix` farqni tuzatadi va log'ga yozadi.
- Testlar: create/update(summa, hamyon, tur o‘zgarishi)/delete × income/expense/transfer matritsasi, har testdan keyin invariant tekshiriladi.

**Amalga oshirish (bosqich 5):**
- `App\Modules\Money\Support\WalletLedger` — balansni o‘zgartiradigan yagona joy. Hamyonlar `ORDER BY id FOR UPDATE` bilan
  qulflanadi, delta SQL'da atomik qo‘shiladi (`balance_minor + :delta`). DB transaction'dan tashqarida chaqirilsa — `LogicException`.
- Qarz tranzaksiyalari (`source = debt`) faqat qarz orqali o‘zgaradi/o‘chadi (to‘g‘ridan-to‘g‘ri PATCH/DELETE → 409).
- Maqsadga bog‘langan tranzaksiyalar (`goal_id`) o‘zgarganda `TransactionsChanged` hodisasi `goals.current_amount_minor` ni
  noldan qayta hisoblaydi (kirim/transfer +, chiqim −).
- Takroriy qoidalar `nova:recurring:run` (har 15 daqiqa) bilan yaratiladi; o‘tkazib yuborilgan kunlar to‘ldiriladi (maks. 62),
  `(recurring_transaction_id, recurring_occurrence)` unique — ikki marta yaratilmaydi. Hamyon arxivlansa qoida pauza qilinadi.
- Unique buzilishi kutiladigan yozuvlar savepoint (`DB::transaction` ichida) bilan yoziladi — PostgreSQL'da tashqi tranzaksiya buzilmaydi.
- Jonli tekshiruv: 30 parallel ulanishda 60 ta chiqim → balans aniq, lost update yo‘q.

## 5. Migratsiya qoidalari

- Har bir o‘zgarish — yangi migration; ishlab chiqarishdagi migrationlar **tahrirlanmaydi**.
- Katta jadvallarda indeks — `CREATE INDEX CONCURRENTLY` (`withinTransaction = false`).
- Ustun o‘chirish — 2 bosqichda (kod ishlatmay qo‘yadi → keyingi relizda drop).

## 6. Amalga oshirish holati (bosqich 4)

- Barcha jadvallar migratsiya qilingan (33 ta jadval, 14 ta sinxronlanadigan jadvalda `revision` trigger).
- Sinxronlanadigan modellar `App\Support\Models\SyncableModel` dan meros oladi: UUID v7, soft delete,
  `user_id`/`revision` mass-assignment'dan himoyalangan, saqlangandan so‘ng `revision` DB'dan qayta o‘qiladi.
- Ro‘yxatdan o‘tishda `UserRegistered` hodisasi: `user_settings`, default kategoriyalar, Free obuna (bitta DB transaction ichida).
- `plans` — ma'lumotnoma, migratsiya orqali yoziladi (Free / Plus 49 000 / Pro 99 000 so‘m).
- Shifrlangan ustunlar: `notes.content`, `debts.counterparty_phone` (Laravel `encrypted` cast, `APP_KEY`).
- Demo: `php artisan migrate:fresh --seed` → `demo@nova.local` / `password`.
