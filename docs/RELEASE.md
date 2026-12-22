# NOVA — Beta release (bosqich 21)

Kod tomoni tayyor. Quyidagi 🔑 belgili qadamlar **tashqi hisob yoki kalit** talab qiladi va ularni loyiha egasi bajaradi.
Kalitlar hech qachon repoga qo‘shilmaydi: server `.env.production` faylida yoki GitHub Secrets'da saqlanadi.

## 1. Kerakli tashqi resurslar

| # | Nima | Qayerda ishlatiladi | Holat |
|---|---|---|---|
| 🔑1 | Server (Docker bor VPS), domen, TLS sertifikat | `infra/deploy/` | kutilmoqda |
| 🔑2 | SMTP (OTP e-mail) | `MAIL_*` | kutilmoqda |
| 🔑3 | SMS provayder (masalan, Eskiz/PlayMobile) — drayver hali yozilmagan | telefon orqali ro‘yxatdan o‘tish | kutilmoqda; o‘sha paytgacha faqat e-mail |
| 🔑4 | Firebase loyiha: `google-services.json` / `GoogleService-Info.plist` + service-account JSON | push (FCM) | kutilmoqda |
| 🔑5 | Anthropic API kaliti | AI yordamchi | kutilmoqda |
| 🔑6 | Google Play Console ($25) + upload keystore + service account | Android internal testing | kutilmoqda |
| 🔑7 | Apple Developer ($99/yil) + macOS | TestFlight | kutilmoqda |
| 🔑8 | Sentry DSN (backend va mobil uchun alohida loyiha) | xatolarni kuzatish | ixtiyoriy |
| 🔑9 | Voyage API kaliti | Memory semantik qidiruv | ixtiyoriy (matn tashqi xizmatga yuboriladi — maxfiylik siyosatida aytiladi) |
| 🔑10 | To‘lov provayderi (Click/Payme) shartnomasi | obuna | keyingi reliz; `checkout` → 501 |

## 2. Staging/prod stek

`infra/deploy/docker-compose.prod.yml` quyidagi servislardan iborat:
- `app` (php-fpm), `worker` (queue), `scheduler` — hammasi bitta image'dan (`backend/Dockerfile`);
- `web` (nginx + TLS);
- `postgres` (`pgvector/pgvector:pg17`) va `redis`.

```bash
# Serverda, repo ildizida
cp infra/deploy/.env.production.example infra/deploy/.env.production   # to‘ldiring (🔑1–🔑9)
docker build -t nova-api:$(git rev-parse --short HEAD) backend
export NOVA_IMAGE=nova-api:$(git rev-parse --short HEAD)
C="docker compose -f infra/deploy/docker-compose.prod.yml --env-file infra/deploy/.env.production"
$C up -d postgres redis
$C run --rm app php artisan nova:security:check      # FAIL bo‘lsa — to‘xtang
$C run --rm app php artisan migrate --force             # tariflar ham shu yerda yaratiladi
$C up -d
curl -fsS https://<api-domain>/api/v1/health
```

## 3. Har bir deploy

1. CI yashil bo‘lishi shart: backend testlari pgvector bilan, Pint, PHPStan, `composer audit`, image build; mobil analyze va test.
2. `nova:security:check` — xatosiz o‘tishi kerak.
3. `migrate --force` faqat bir marta, `app` konteyneri orqali ishga tushiriladi (entrypoint migratsiya qilmaydi).
4. `up -d` — worker va scheduler yangi image bilan qayta ishga tushadi.
5. Tekshirish: `/api/v1/health` → `ok`, Sentry'da yangi xatolar yo‘q.
6. Yuklama: `k6 run -e BASE_URL=… -e TOKEN=… infra/k6/api_load.js` (staging, test foydalanuvchi, limit vaqtincha oshirilgan).

Zaxira nusxa: `pg_dump` har kuni serverdan tashqariga olinadi (masalan, S3 ga). Tiklashni oyiga bir marta sinab ko‘rish kerak.

### Web ilova

```bash
make web-build                     # yoki: OUT=/srv/nova-web NOVA_ENV=production SENTRY_DSN=… scripts/build-web.sh
$C up -d web                       # nginx infra/deploy/web papkasini (NOVA_WEB_DIR) o‘qiydi
curl -fsSI https://<domain>/ | grep -i content-security-policy
```

Web ilova API bilan bitta domenda ishlaydi, CORS kerak emas. Har deployda web ham qayta build qilinadi (API bilan bir xil commit).

## 4. Android — Google Play internal testing

1. 🔑6 Upload keystore yaratish (bir marta, xavfsiz joyda saqlanadi):
   `keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. GitHub Secrets: `ANDROID_KEYSTORE_BASE64` (`base64 -w0 upload.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `NOVA_API_URL`, ixtiyoriy `SENTRY_DSN`, `PLAY_SERVICE_ACCOUNT_JSON`.
3. Play Console'da `uz.nova.nova` ilovasi yaratiladi. **Birinchi AAB qo‘lda yuklanadi** (Play API birinchi yuklashni qabul qilmaydi). Keyin "Internal testing" uchun testerlar ro‘yxati to‘ldiriladi.
4. Reliz: `git tag v1.0.0-beta.1 && git push --tags` → `.github/workflows/release.yml` imzolangan AAB yasaydi va (service account bo‘lsa) internal track'ga draft qilib yuklaydi.
5. Lokal yig‘ish: `android/key.properties` (git-ignored) + `flutter build appbundle --dart-define=NOVA_API_URL=https://<api>/api/v1`.
6. Firebase (🔑4): `android/app/google-services.json` qo‘shiladi.
7. Play talablari: maxfiylik siyosati URL'i, Data safety formasi (moliyaviy ma'lumot, qaydlar — shifrlangan, sotilmaydi), kontent reytingi.

## 5. iOS — TestFlight

🔑7 macOS + Xcode talab qilinadi. Shu sababli bu jarayon CI'ga hali kiritilmagan.
1. Xcode'da `ios/Runner.xcworkspace` → Signing & Capabilities: Team, Bundle ID `uz.nova.nova`, Push Notifications, Background Modes (remote notifications).
2. `GoogleService-Info.plist` (🔑4) va APNs kaliti Firebase'ga yuklanadi.
3. `flutter build ipa --dart-define=NOVA_API_URL=… --dart-define=SENTRY_DSN=…` → Transporter yoki `xcrun altool` orqali App Store Connect'ga yuklanadi → TestFlight'da ichki testerlar.

## 6. Kuzatuv (Sentry)

- Backend: `SENTRY_LARAVEL_DSN`. `App\Support\Observability\SentryScrubber` so‘rov tanasi, cookie, auth header, query string va foydalanuvchi ma'lumotlarini olib tashlaydi. `send_default_pii` majburan `false`.
- Mobil: `--dart-define=SENTRY_DSN=…`. `ErrorReporting` foydalanuvchi va so‘rov ma'lumotini, HTTP hamda console breadcrumb'larni olib tashlaydi; screenshot olinmaydi. Obfuskatsiya simvollari (`build/symbols`) release artefaktida saqlanadi.

## 7. Beta chiqishdan oldingi checklist

- [ ] 🔑1–🔑5 sozlandi, `nova:security:check` → OK
- [ ] Staging'da k6: p95 dashboard < 500 ms, xato < 1 %
- [ ] Haqiqiy qurilmada: ro‘yxatdan o‘tish (e-mail OTP), tranzaksiya, vazifa, odat, qayd, AI tasdiqlash oqimi, push eslatma, offline → online sinxron
- [ ] Maxfiylik siyosati va foydalanish shartlari (uz/ru/en) e'lon qilindi
- [ ] Zaxira nusxa olish va tiklash sinab ko‘rildi
- [ ] Play internal / TestFlight testerlar ro‘yxati
