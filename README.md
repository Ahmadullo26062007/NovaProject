<p align="center">
  <img src="design/logo/nova-app-icon.svg" width="96" alt="Kunim">
</p>

<h1 align="center">Kunim</h1>

<p align="center"><b>kunim.uz</b> · ichki kod nomi: NOVA (klasslar, <code>NOVA_*</code> sozlamalari, <code>config/nova.php</code>)</p>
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
| 8. Flutter foundation | ✅ |
| 9. Flutter authentication | ✅ |
| 10. Dashboard | ✅ |
| 11. Flutter Money | ✅ |
| 12. Flutter Planner | ✅ |
| 13. Flutter Goals | ✅ |
| 14. AI backend | ✅ |
| 15. Flutter AI chat | ✅ |
| 16. Notifications | ✅ (FCM kaliti kutilmoqda) |
| 17. Offline sync | ✅ |
| 18. Habits | ✅ |
| 19. Memory | ✅ (semantik qidiruv: pgvector + provayder kaliti kutilmoqda) |
| 20. Test va xavfsizlik auditi | ✅ ([hisobot](docs/SECURITY_AUDIT.md)) |
| 21. Beta release | ✅ kod tayyor — tashqi hisoblar kutilmoqda ([RELEASE.md](docs/RELEASE.md)) |
| 22. Hisob, tarif, sessiyalar, takroriy to‘lovlar (Flutter) | ✅ (to‘lov provayderi kutilmoqda) |
| 23. Odatlarni oflayn belgilash | ✅ |
| 24. AI javoblari oqim bilan (SSE) | ✅ |
| 25. Ovozli va hujjatli qaydlar | ✅ |
| 26. AI yordamchiga ovoz bilan yozish | ✅ |
| 27. Javobni ovoz chiqarib o‘qish | ✅ |
| 28. Web ilovani joylash (nginx, CSP, CORS) | ✅ |

### Mobil ilovani ishga tushirish

```bash
make backend-serve            # yoki: cd backend && php artisan serve --port=8000
cd mobile && flutter run -d chrome          # Android emulyator: 10.0.2.2:8000 avtomatik
# boshqa API: flutter run --dart-define=NOVA_API_URL=https://api.example.uz/api/v1
```

Demo: `demo@nova.local` / `password` (faqat local seed). Komponentlar katalogi: Sozlamalar → Komponentlar (faqat debug).

To‘liq reja: [docs/DEVELOPMENT.md §6](docs/DEVELOPMENT.md#6-bosqichlar-rejasi).
