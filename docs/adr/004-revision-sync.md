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

## Ma'lum cheklov
Uzoq tranzaksiyalarda kichikroq revision kattaroqdan keyin commit bo'lishi mumkin. Yechim: change feed `next_since` ni `pg_snapshot_xmin` dan oldingi revision bilan cheklaydi (bosqich 17 da amalga oshiriladi va test qilinadi).
