# ADR-005: AI faqat tool'lar orqali, yozish amallari tasdiq bilan

- **Holat:** Qabul qilindi · 2026-12-21

## Qaror
1. LLM'ga faqat backend'da ro'yxatdan o'tgan tool'lar beriladi (JSON schema). SQL yoki ixtiyoriy kod bajarish yo'q.
2. Tool'lar ikki toifa: **read** (darhol bajariladi, faqat joriy foydalanuvchi doirasida) va **write** (`ai_pending_actions` yozuvi yaratiladi, bajarilmaydi).
3. Foydalanuvchi `confirm` qilganda payload qayta validatsiya qilinadi va REST bilan **bir xil Action** chaqiriladi; audit `actor=ai`.
4. `user_id` hech qachon tool argumenti emas — server autentifikatsiyadan oladi.
5. Provider `LlmProvider` interfeysi ortida (`anthropic` default, `fake`; `openai` — kalit paydo bo‘lganda qo‘shiladi); almashtirish — `.env` dagi `NOVA_AI_PROVIDER`.

## Oqibatlar
+ AI xato yoki prompt injection bo'lsa ham foydalanuvchi ruxsatisiz ma'lumot o'zgarmaydi.
+ Biznes qoidalari bitta joyda.
− Har bir yozish amali uchun qo'shimcha bosish (UX: tasdiqlash kartasi 1 bosishda).
