# NOVA — agent uchun loyiha qoidalari

Bu loyiha **savdo.online emas**. Global CLAUDE.md dagi Livewire/Blade/company_id patternlari bu yerda
**qo'llanilmaydi**. Umumiy qoidalar (katta o'zgarishdan oldin plan, mavjud kodni o'rganish, qisqa javob) amal qiladi.

## Stack
- `backend/` — Laravel 13 **REST API** (Livewire/Blade yo'q), PHP 8.4, PostgreSQL 17 (port 5433), Redis (port 6380, predis), Sanctum.
- `mobile/` — Flutter, Riverpod, go_router, Dio, Drift.

## Majburiy qoidalar
- Izolyatsiya: `user_id` (multi-tenant `company_id` emas). Begona resurs → 404. Har bir endpointga isolation testi.
- Pul: `*_minor BIGINT` + `currency`; PHP `brick/money`, Dart `Decimal`. **float/double taqiqlangan.** API'da pul — decimal string.
- PK: UUID v7. Sinxronlanadigan jadvallarda `revision` (trigger) va `deleted_at`.
- Biznes logika — `app/Modules/<Modul>/Actions/`. REST controller, AI tool va sync bir xil Action'ni chaqiradi.
- AI write tool'lari faqat `ai_pending_actions` yaratadi; tasdiqsiz bajarilmaydi.
- Matnlar: backend `lang/{uz,ru,en}`, Flutter ARB. Hardcode yo'q.
- Javob formati va xato kodlari: `docs/API.md` §1.
- Testlar haqiqiy PostgreSQL'da (`nova_test`): `make backend-test`. Bosqich testlari yashil bo'lmasa keyingisiga o'tilmaydi.
- Hujjatlar: `docs/` — schema/API o'zgarsa shu commit'da yangilanadi.
