# ADR-006: Lokal infratuzilma va test bazasi

- **Holat:** Qabul qilindi · 2026-12-21

## Kontekst
Dasturchi kompyuterida 5432 (Postgres) va 6379 (Redis) portlari boshqa loyihalar bilan band; PostgreSQL/Redis tizimga o'rnatilmagan.

## Qaror
- `docker-compose.yml`: `nova-postgres` (17-alpine, `127.0.0.1:5433`), `nova-redis` (7.4-alpine, `127.0.0.1:6380`, parol bilan). Portlar faqat localhost'ga ochiq.
- `nova` (dev) va `nova_test` (avtomatik testlar) alohida bazalar.
- Testlar SQLite'da emas, **PostgreSQL**'da ishlaydi (CHECK, partial unique index, `FOR UPDATE`, `NULLS NOT DISTINCT`).
- Redis klienti `predis` (PHP extension talab qilmaydi); prod'da `phpredis` ga o'tish mumkin (`REDIS_CLIENT`).
