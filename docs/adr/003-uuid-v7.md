# ADR-003: UUID v7 primary key

- **Holat:** Qabul qilindi · 2026-12-21

## Qaror
Barcha asosiy jadvallarda `uuid` PK, qiymat **UUID v7** (vaqt bo'yicha tartiblangan). ID'ni offline klient ham yaratishi mumkin; server klient ID'sini qabul qiladi, agar u yaroqli UUID bo'lsa va boshqa foydalanuvchida band bo'lmasa.

## Asoslash
- Offline yaratilgan yozuvlar uchun server bilan muvofiqlashtirish kerak emas → tabiiy idempotency.
- v7 vaqt bo'yicha monoton → B-tree indeks fragmentatsiyasi v4 ga nisbatan ancha kam.
- Ketma-ket int ID'lar (enumeration) oshkor bo'lmaydi.

## Oqibatlar
- Indeks hajmi int'dan katta (16 bayt) — qabul qilinadi.
- Sanctum `personal_access_tokens.id` standart bigint bo'lib qoladi (ichki jadval), `tokenable` — uuidMorphs.
