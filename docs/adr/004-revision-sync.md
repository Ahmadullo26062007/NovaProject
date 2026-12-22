# ADR-004: Global revision ketma-ketligi

- **Holat:** Qabul qilindi · 2026-12-21

## Qaror
Sinxronlanadigan jadvallarda `revision BIGINT NOT NULL`, qiymati global `nova_revision_seq` dan Postgres trigger (`BEFORE INSERT OR UPDATE`) orqali beriladi.

## Foydalanish
1. **Change feed:** `GET /sync/changes?since=N` → `WHERE user_id = ? AND revision > N ORDER BY revision` (indeks `(user_id, revision)`), soft-deleted yozuvlar tombstone sifatida.
2. **Optimistic concurrency:** klient `base_revision` yuboradi; server `revision != base_revision` bo'lsa konflikt qoidalarini qo'llaydi (DEVELOPMENT.md §8.3).

## Asoslash
- `updated_at` bo'yicha sync soat farqlari va bir xil timestamp muammosiga ega; ketma-ketlik qat'iy monoton.
- Bitta ustun ikkita vazifani bajaradi (alohida `version` kerak emas).
- Trigger — ilova kodi unutib qo'yishi mumkin emas (bulk update'lar ham qamrab olinadi).

## Ma'lum cheklov va yechim (bosqich 17)
Uzoq tranzaksiyalarda kichikroq revision kattaroqdan keyin commit bo'lishi mumkin. Shuning uchun trigger qatorga uni yozgan tranzaksiya ID'sini ham qo'yadi (`revision_xid = pg_current_xact_id()`). Feed qatorlarni `(revision_xid, revision)` tartibida beradi va faqat `revision_xid < pg_snapshot_xmin(pg_current_snapshot())` bo'lganlarini oladi, ya'ni faqat yakunlangan tranzaksiyalarnikini. O'sha paytda ochiq bo'lgan har qanday tranzaksiyaning xid'i kursordan katta bo'ladi va keyinroq albatta keladi.
- Kursor: `"{xid}.{revision}"` (klient uchun shaffof).
- Test: `tests/Feature/Sync/ChangeFeedConcurrencyTest` — ikkinchi ulanishda ochiq tranzaksiya. Shart olib tashlansa, test yiqiladi.
- Narxi: ochiq qolgan (idle in transaction) ulanish feed'ni o'sha tranzaksiya tugagunicha to'xtatib turadi. Ma'lumot yo'qolmaydi. Prod'da `idle_in_transaction_session_timeout` qo'yiladi.
