# ADR-002: Pul ma'lumotlarini ifodalash

- **Holat:** Qabul qilindi · 2026-12-21

## Kontekst
Talab: float ishlatilmasin, decimal aniqlik bo'lsin, balans har doim to'g'ri; asosiy valyuta UZS, keyin USD/EUR.

## Variantlar
1. `NUMERIC(20,2)` + PHP string/BigDecimal.
2. `BIGINT` minor units (Stripe, Adyen yondashuvi) + valyuta kodi.

## Qaror
**2-variant.** DB'da `amount_minor BIGINT` + `currency CHAR(3)`. PHP'da `brick/money` (`Money::ofMinor`), Dart'da `Decimal`.
API'da summa **decimal string** (`"150000.00"`) — JSON number emas. Minor unit eksponenti valyutaga bog'liq (UZS=2, USD=2, JPY=0, KWD=3) va `config/nova/currencies.php` da saqlanadi.

## Asoslash
- Butun sonli arifmetika — yaxlitlash xatosi mumkin emas; `SUM()` tez va aniq.
- BIGINT chegarasi 9.2e18 minor = 9.2e16 so'm — yetarli.
- Dart Web'da int 2^53 bilan cheklangan — shuning uchun API string qaytaradi va klient `Decimal` ishlatadi.

## Oqibatlar
- Har bir ko'rsatish/kiritish nuqtasida konvertatsiya kerak (VO orqali markazlashgan).
- Turli valyutali transfer uchun `transfer_amount_minor` alohida saqlanadi (kurs aniq qayd etiladi).
