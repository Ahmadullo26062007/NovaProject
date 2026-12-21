<p align="center">
  <img src="design/logo/nova-app-icon.svg" width="96" alt="NOVA">
</p>

<h1 align="center">NOVA</h1>
<p align="center"><b>Your Life. One Place.</b><br>Personal Life Operating System — pul, vazifalar, maqsadlar va AI yordamchi bitta ilovada.</p>

---

## Tuzilma

| Papka | Tarkib |
|---|---|
| `backend/` | Laravel 13 API (PHP 8.4, PostgreSQL 17, Redis, Sanctum) — modular monolith |
| `mobile/` | Flutter ilova (Android, iOS; keyin Web) — feature-first |
| `docs/` | [PRD](docs/PRD.md) · [Database](docs/DATABASE.md) · [API](docs/API.md) · [Development](docs/DEVELOPMENT.md) · [Design System](docs/DESIGN_SYSTEM.md) · [ADR](docs/adr) |
| `design/` | Logo, app icon (SVG manba) |
| `infra/` | Lokal Docker konfiguratsiyasi |

## Tez boshlash

Talablar: PHP 8.4 (`pdo_pgsql` bilan), Composer, Docker, Flutter 3.47+.

```bash
make up              # PostgreSQL :5433 + Redis :6380
make backend-setup   # composer install, .env, migrate
make backend-serve   # http://localhost:8000
make test            # backend + mobile testlari
make help            # barcha buyruqlar
```

## Holat

| Bosqich | Holat |
|---|---|
| 1. Project setup va arxitektura | ✅ |
| 2. Laravel backend foundation | ✅ |
| 3. Authentication | ✅ |
| 4. Database va user settings | ✅ |
| 5. Money backend | ✅ |
| 6. Planner backend | ✅ |
| 7. Goals backend | ✅ |
| 8. Flutter foundation | ⏳ keyingi |

To‘liq reja: [docs/DEVELOPMENT.md §6](docs/DEVELOPMENT.md#6-bosqichlar-rejasi).
