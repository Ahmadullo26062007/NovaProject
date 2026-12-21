# NOVA Design System — "Nova Light"

> Versiya 0.1 · Sana: 2026-12-21 · Manba fayllar: `design/`

NOVA — "yangi yulduz". Brend g‘oyasi: **tartibsiz hayot ichida yorug‘ markaz**. Interfeys sokin
(chuqur neytral fon), muhim narsa esa "yorug‘lik" bilan ajratiladi (Aurora gradient, yorqin raqamlar).

---

## 1. Logotip va app icon

| Element | Fayl | Tavsif |
|---|---|---|
| Belgi (mark) | `design/logo/nova-mark.svg` | To‘rt nurli "nova" yulduzi; nurlar teng emas — vertikal uzunroq (o‘sish, yo‘nalish) |
| App icon | `design/logo/nova-app-icon.svg` | 1024×1024, Aurora gradient fonida oq yulduz, superellipse radius 22% |
| Wordmark | `design/logo/nova-wordmark.svg` | "NOVA", Manrope ExtraBold, harflar oralig‘i +8% |
| Monoxrom | `design/logo/nova-mark-mono.svg` | Bildirishnoma ikonkasi (Android small icon) va bitta rangli kontekstlar |

Qoidalar: belgi atrofida kamida belgi kengligining 25% bo‘sh joy; gradientni boshqa ranglarga almashtirmaslik;
qorong‘i fonda oq yulduz + gradient chegara, yorug‘ fonda gradient yulduz.

## 2. Ranglar

### 2.1. Brend
| Token | Hex | Qo‘llanilishi |
|---|---|---|
| `nova.indigo` | `#5B5BF7` | Primary — asosiy tugmalar, faol tab, fokus |
| `nova.cyan` | `#22D3C5` | Secondary — AI, progress yakuni |
| `nova.solar` | `#FFB547` | Accent — streak, yutuq, muhim belgi (kam ishlatiladi) |
| `nova.aurora` | `linear(135°, #5B5BF7 → #8B5CF6 → #22D3C5)` | Logo, AI elementlari, premium kartalar |

### 2.2. Neytrallar
| Token | Light | Dark |
|---|---|---|
| `bg.canvas` | `#F6F7FB` | `#0B0D17` |
| `bg.surface` | `#FFFFFF` | `#141726` |
| `bg.elevated` | `#FFFFFF` | `#1C2033` |
| `border.subtle` | `#E6E8F0` | `#262B40` |
| `text.primary` | `#0E1120` | `#F2F4FF` |
| `text.secondary` | `#5A6078` | `#A3A9C2` |
| `text.tertiary` | `#8A90A8` | `#6E7491` |

### 2.3. Semantik
| Token | Light | Dark | Ma'no |
|---|---|---|---|
| `money.income` | `#12A866` | `#2BD98A` | Daromad, ijobiy o‘zgarish |
| `money.expense` | `#E5484D` | `#FF6B70` | Xarajat |
| `state.warning` | `#E59A1A` | `#FFB547` | Byudjet 80%+ |
| `state.info` | `#3B82F6` | `#60A5FA` | Ma'lumot |
| `state.success` | `#12A866` | `#2BD98A` | |
| `state.error` | `#E5484D` | `#FF6B70` | |

Barcha matn/fon juftliklari **WCAG AA** (≥ 4.5:1) talabiga mos tanlangan; rang hech qachon ma'noning yagona
tashuvchisi emas (daromad `+`, xarajat `−` belgisi bilan ham ko‘rsatiladi).

### 2.4. Kategoriya palitrasi (12 rang)
`#5B5BF7 #8B5CF6 #EC4899 #F43F5E #F97316 #F59E0B #84CC16 #10B981 #14B8A6 #06B6D4 #3B82F6 #64748B`

## 3. Tipografiya

| Rol | Shrift | O‘lcham / qator / og‘irlik |
|---|---|---|
| Display (balans) | Manrope | 40 / 44 / 800, tabular |
| Headline L | Manrope | 28 / 34 / 700 |
| Headline M | Manrope | 22 / 28 / 700 |
| Title | Inter | 17 / 22 / 600 |
| Body | Inter | 15 / 22 / 400 |
| Body S | Inter | 13 / 18 / 400 |
| Label | Inter | 12 / 16 / 600, +2% tracking |
| Amount | Inter | `fontFeatures: tnum` — raqamlar ustunlarda tekislanadi |

Ikkala shrift ham OFL litsenziyali, lotin (oʻ, gʻ — U+02BB), kirill qo‘llab-quvvatlaydi. Shriftlar ilovaga
bundle qilinadi (offline ishlashi uchun `google_fonts` runtime yuklash ishlatilmaydi).

## 4. O‘lchamlar

- **Spacing (4pt grid):** `4, 8, 12, 16, 20, 24, 32, 40, 56`
- **Radius:** `sm 8` · `md 12` · `lg 16` (kartalar) · `xl 24` (bottom sheet) · `full` (chip, avatar)
- **Elevation:** light — yumshoq soyalar (`0 1 2 /4%`, `0 8 24 /6%`); dark — soya o‘rniga `bg.elevated` + 1px `border.subtle`
- **Touch target:** min 44×44
- **Ekran chekkasi:** 20 (telefon), 32 (planshet); max kontent kengligi 720 (web/planshet)

## 5. Harakat (motion)

| Token | Davomiylik | Egri chiziq | Qo‘llanilishi |
|---|---|---|---|
| `motion.fast` | 150ms | `easeOut` | press, toggle |
| `motion.base` | 250ms | `easeOutCubic` | kartalar, sahifa elementlari |
| `motion.slow` | 400ms | `easeInOutCubicEmphasized` | ekranlar o‘tishi, bottom sheet |
| `motion.number` | 600ms | `easeOutExpo` | balans raqami "sanab" o‘zgarishi |

"Reduce motion" tizim sozlamasi yoqilgan bo‘lsa — barcha animatsiyalar fade'ga almashadi.

## 6. Komponentlar

| Komponent | Variantlar | Holatlar |
|---|---|---|
| **NovaButton** | `primary` (indigo), `secondary` (tonal), `ghost`, `destructive`, `aurora` (AI/premium) · `sm/md/lg` · ikonkali | default, pressed (scale 0.97), disabled, loading (spinner, kenglik saqlanadi) |
| **NovaCard** | `plain`, `outlined`, `aurora` (gradient chegara), `stat` (sarlavha + katta raqam + trend) | tappable (ripple + scale) |
| **NovaInput** | text, password (ko‘rsatish), **amount** (katta, UZS formatlash "150 000"), phone (+998 mask), search, textarea | focus (indigo ring), error (matn + ikonka), disabled |
| **NovaAmountText** | `income/expense/neutral` | belgisi, valyutasi, `tnum` |
| **Navigation** | Bottom bar: Home · Money · **(+)** · Planner · Goals; AI — markaziy "spark" tugmasi orqali har ekrandan | Faol: indigo ikonka + label, nofaol: `text.tertiary` |
| **NovaSheet** | Quick add, filtrlar, AI tasdiqlash kartasi | drag handle, radius 24 |
| **Loading** | Skeleton (shimmer, 1.2s), inline spinner, pull-to-refresh | Skeleton haqiqiy layout shaklida |
| **Empty state** | Illyustratsiya (yulduz motivli chiziqli ikonka) + sarlavha + 1 jumla + asosiy amal tugmasi | |
| **Error state** | Ikonka + tushunarli xabar + "Qayta urinish"; offline — alohida banner "Offline · o‘zgarishlar saqlanmoqda" | |
| **AI Action Card** | Tool ikonkasi, summary, tahrirlanadigan maydonlar, "Tasdiqlash" (aurora) / "Bekor qilish" (ghost) | pending, confirming, done ✓, expired |

## 7. Ovoz ohangi (copy)

- "Siz" bilan, iliq va qisqa: *"Ajoyib! Bugungi 3 ta vazifadan 2 tasi bajarildi."*
- Ayblovsiz: "Byudjetdan oshdingiz" emas → *"Bu oy «Kafe» byudjetining 112% ishlatildi."*
- Raqamlar formati: `150 000 so‘m` (uz), `150 000 сум` (ru), `UZS 150,000` (en).
