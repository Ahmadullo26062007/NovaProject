# NOVA — Test va xavfsizlik auditi (bosqich 20)

Sana: 2026-12-22 · Qamrov: `backend/` (Laravel API), `mobile/` (Flutter) · Natija: **0 ta critical/high** topilma ochiq.

## 1. Avtomatik tekshiruvlar

| Tekshiruv | Vosita | Natija |
|---|---|---|
| Backend testlari (haqiqiy PostgreSQL) | `make backend-test` | 327 ta test, hammasi yashil |
| Statik tahlil | PHPStan (`phpstan.neon`) | 0 xato |
| Kod uslubi | Pint | toza |
| Flutter | `flutter analyze`, `flutter test` | 0 issue, hammasi yashil |
| PHP bog‘liqliklari | `composer audit` | 1 ta **medium** (league/commonmark GHSA-3jp3-hwvj-8g9p) → 2.11.1 ga yangilandi, endi 0 |
| Dart bog‘liqliklari | `flutter pub outdated` | ma'lum zaiflik yo‘q; 13 ta tranzitiv paket lock doirasida yangilandi |
| Butun API yuzasi | `tests/Feature/Security/ApiSurfaceTest.php` | pastda |
| Prod konfiguratsiya | `php artisan nova:security:check` | deploy gate (pastda) |

`ApiSurfaceTest` yangi route yoki model qo‘shilganda ham avtomatik ishlaydi:
- token talab qilmaydigan route'lar faqat ruxsat etilgan ro‘yxatda (auth, health, plans, imzolangan export URL);
- public auth endpoint'lar `throttle` ostida;
- har bir `{param}` yo `OwnedBinding` (`user_id` bilan), yo qo‘lda tekshirilgan ro‘yxatda (`date`, `device`, `export`, `payment`);
- har bir route'ga tasodifiy yoki noto‘g‘ri id bilan murojaat — 404/422, hech qachon 200/500;
- har bir himoyalangan route'ga tokensiz va soxta token bilan murojaat — 401;
- `user_id` ustuni bor hech bir modelda `user_id` mass-assignable emas.

## 2. OWASP API Security Top 10 (2023)

| # | Xavf | Holat | Dalil / nazorat |
|---|---|---|---|
| API1 | Broken Object Level Authorization | ✅ | `OwnedBinding`, `ownedBy()`, begona resurs → 404; har modulda isolation testi + umumiy sweep |
| API2 | Broken Authentication | ✅ | Sanctum, token muddati (`SANCTUM_EXPIRATION`), OTP xeshlangan (HMAC) va urinishlar cheklangan, login/OTP throttle, sessiyani bekor qilish |
| API3 | Broken Object Property Level Authorization | ✅ | FormRequest whitelist, `$guarded` (`user_id`, `revision`, …), resurslar maxfiy maydonlarni qaytarmaydi (`content_hash`, parol, tokenlar) |
| API4 | Unrestricted Resource Consumption | ✅ | `api` 120/daq, `sync` 30/daq, `memory-search` 30/daq, AI chat limiti, `per_page ≤ 100`, push batch ≤ 100, qidiruv ≤ 2000 qayd; o‘lchovda 429 tasdiqlandi |
| API5 | Broken Function Level Authorization | ✅ | Admin endpoint yo‘q; tarif funksiyalari server tomonida (`426 UPGRADE_REQUIRED`) |
| API6 | Unrestricted Access to Sensitive Business Flows | ✅ | AI yozish → faqat `ai_pending_actions` (tasdiqsiz bajarilmaydi), pul amallari idempotent, to‘lov → 501 (soxta to‘lov yo‘q) |
| API7 | SSRF | ✅ | Server foydalanuvchi bergan URL'ni ochmaydi (link qaydlar faqat saqlanadi, `http/https` validatsiya); tashqi chaqiruvlar faqat sozlangan provayder URL'lariga |
| API8 | Security Misconfiguration | ✅ | `SecurityHeaders` middleware, JSON-only xatolar (stack trace yo‘q), `nova:security:check` gate |
| API9 | Improper Inventory Management | ✅ | Yagona `/api/v1`, `docs/API.md` har bosqichda yangilanadi; sweep test hujjatlanmagan public route'ni ushlaydi |
| API10 | Unsafe Consumption of APIs | ✅ | LLM tool argumentlari `rules()` bilan qayta validatsiya; prompt-injection testlari (`AssistantSecurityTest`); FCM/Voyage javoblari tekshiriladi (o‘lcham, status) |

## 3. Qo‘lda ko‘rib chiqish

- **SQL injection:** foydalanuvchi qiymati `DB::raw`/`*Raw` ga interpolatsiya qilinmaydi. Topilgan interpolatsiyalar: migratsiya konstantalari va `WalletLedger` dagi `int $delta` — xavfsiz.
- **Maxfiy ma'lumot log'larda:** OTP kodlar faqat `log` SMS drayverida yoziladi va u prod'da istisno tashlaydi; `MAIL_MAILER=log` gate tomonidan bloklanadi. Qayd matni audit/log'ga yozilmaydi. `sensitive_keys` so‘rov loglaridan tozalanadi.
- **Shifrlash:** `notes.content` — Laravel `encrypted` cast; embedding hash — HMAC (matn emas).
- **Mass assignment:** `OtpCode` va `SyncMutation` `guarded = []` edi (ekspluatatsiya qilib bo‘lmasdi — faqat server ma'lumoti), endi aniq `$fillable` / `['*']`.

## 4. Topilmalar

| ID | Daraja | Tavsif | Holat |
|---|---|---|---|
| F-1 | Medium | league/commonmark — xotira tugashi (markdown) | ✅ 2.11.1 |
| F-2 | Low | `OtpCode`, `SyncMutation` — barcha maydonlar mass-assignable | ✅ tuzatildi, test qo‘shildi |
| F-3 | Info | Prod konfiguratsiyasini avtomatik tekshirish yo‘q edi | ✅ `nova:security:check` |
| F-4 | Info | pgvector yo‘li lokalda sinalmagan | ⏳ staging'da `pgvector/pgvector:pg17` bilan tekshirish |
| F-5 | Info | SMS provayderi, FCM va Voyage kalitlari yo‘q | ⏳ tashqi credential'lar kerak |

## 5. Yuklama

Lokal o‘lchov (`ab`, 8 parallel, PHP built-in server 4 worker, opcache/config cache **yo‘q** — prod'dan sekinroq):

| Endpoint | req/s | p50 | p95 |
|---|---|---|---|
| `GET /dashboard` | 22 | 313 ms | 573 ms |
| `GET /transactions?per_page=30` | 43 | 166 ms | 299 ms |
| `GET /health` | 123 | 58 ms | 149 ms |

Rate limiter'lar (health 60/daq, sync va qidiruv 30/daq, api 120/daq) yuklama ostida 429 qaytardi — kutilgan xulq.
Haqiqiy maqsad (50 VU, p95 dashboard < 500 ms, xato < 1 %) staging'da `infra/k6/api_load.js` bilan tekshiriladi (bosqich 21).
