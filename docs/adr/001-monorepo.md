# ADR-001: Monorepo

- **Holat:** Qabul qilindi · 2026-12-21

## Kontekst
NOVA'da Laravel API, Flutter ilova va (keyinroq) Web klient bor. API kontrakti va klient tez-tez birga o'zgaradi.

## Qaror
Bitta git repository: `backend/`, `mobile/`, `docs/`, `design/`, `infra/`. CI har bir papka uchun path-filter bilan alohida job ishlatadi.

## Oqibatlar
+ API o'zgarishi va klient o'zgarishi bitta PR/commit'da; hujjatlar kod yonida.
+ Yagona versiyalash va tag'lar (`stage-NN`, `v1.0.0`).
− Repo hajmi o'sadi; kerak bo'lsa keyin `git subtree split` bilan ajratish mumkin.
