# Saha Mobile App (Flutter)

Softteknik saha operasyon uygulamasının Flutter istemcisi. Odoo 19 tarafındaki
`field_operation_mobile` modülünün `/api/mobile/v1` uçlarıyla konuşur: giriş,
iş listesi/detayı, durum geçişleri, şema güdümlü form doldurma, imza ve
çevrimdışı kuyruk.

> Bu repo **iskelet değil**: işlevsel bir istemcidir. Foto/konum (media/GPS)
> uçları henüz istemcide yok; o kısım backend tarafında da "sıradaki adım".

## Durum

- Flutter 3.50.1 / Dart 3.14 (stable), `flutter analyze` ve `flutter test` temiz
- Platformlar: Android + iOS · Paket adı: `com.softteknik.saha`
- 24 birim/widget testi · CI: `analyze` + `test` + APK artifact
- Kimlik doğrulama: Odoo kullanıcısı + Bearer token. Access token 12 saat,
  refresh token 30 gün; sunucu yalnızca SHA-256 özetini saklar, istemci
  token'ları `flutter_secure_storage` (Keychain / EncryptedSharedPreferences)
  içinde tutar.

## Neler var

| Özellik | Uç |
|---|---|
| Giriş (sunucu + e-posta + şifre), oturum geri yükleme | `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout` |
| İşlerim listesi, yenile, durum geçişi | `GET /jobs`, `POST /jobs/{id}/status` |
| İş detayı: müşteri, adres, telefon, yol tarifi, ekip, işe bağlı formlar | `GET /jobs/{id}`, `GET /jobs/{id}/forms` |
| Şemadan üretilen form: metin/sayı/seçim/boolean, satırlar, lookup | `GET /forms/{id}`, `POST /forms/{id}`, `GET /meta/lookup` |
| İmza (eklentisiz `CustomPaint` pad → PNG base64) | `POST /forms/{id}/signature` |
| Form tamamlama | `POST /forms/{id}/complete` |
| Çevrimdışı kuyruk (outbox) | cihazda `shared_preferences` |
| Açık/koyu/sistem teması, kalıcı seçim | `shared_preferences` |

### Çevrimdışı davranış

Şebeke yokken "Başladım/Bitirdim", form kaydı, imza ve tamamlama cihazda
kuyruğa alınır; kart/ekran hemen güncellenir ve "Gönderim bekliyor" gösterilir.
Kuyruk en eski önce; uygulama açılışında, iş listesine dönüşte, yenilemede ve
uygulama öne geldiğinde gönderilir. Sunucunun kalıcı reddi (400/403/404/409/422)
kuyruktan düşer; 401/408/429, 5xx ve ağ hatasında kayıt korunur. Kuyruk
kullanıcıya bağlıdır: çıkış yapıp başka bir kullanıcı giren cihazda önceki
kullanıcının yazmaları gönderilmez.

> Bilinen sınır: kuyrukta `client_uuid` / `write_date` çakışma kontrolü yok.
> Yanıt kaybolursa tekrar gönderim ve ofis değişikliğinin ezilmesi riski vardır;
> backend tarafında idempotency anahtarı planlanıyor.

## Mimari

```
lib/
  main.dart                 # SahaApp, tema + oturum, lifecycle
  core/
    api/
      mobile_api.dart       # /api/mobile/v1 istemcisi, hata eşleme, timeout
      models.dart           # Session, Job, JobPage
      form_models.dart      # form şeması / değerleri
    offline/outbox.dart     # kuyruk, yeniden gönderim, kalıcı/red ayrımı
  features/
    auth/                   # AuthController, LoginScreen, SecureSessionStore
    jobs/                   # JobsScreen, JobDetailScreen
    forms/                  # FormScreen, SignaturePad
  theme/                    # AppColors, AppTheme, ThemeController, ThemeButton
test/                       # 24 test (API, akış, ekran, tema, outbox)
```

`MobileApiBase` arayüzü sayesinde ağ katmanı testlerde `MockClient` / `FakeApi`
ile takas edilir. Ekranlar `AuthController`'ı (ChangeNotifier) dinler; ayrı bir
state yönetim paketi yok.

## Backend

- Repo: `tate1192/saha` · Modül: `field_operation_mobile`
- **Modül `19.0` dalında; `main` dalında yok.** Dağıtımda doğru dala bakın.
- Uçlar, `{"ok": true, "data": ...}` zarfı ve
  `{"ok": false, "error": {"code", "message"}}` hata gövdesi istemciyle ortaktır.
- `/home/tate/dev/saha/docs/api.md` bir **taslaktır** ve uygulanan modülden
  farklı uçlar (`/bootstrap`, `PUT /forms/{id}`, `/forms/{id}/sign`, `/sync`)
  içerir; sözleşme olarak kullanılmamalıdır.

## Çalıştırma

```bash
flutter pub get
flutter analyze
flutter test
flutter run                       # bağlı cihaz/emülatör
flutter build apk --release        # INTERNET izni ana manifestte
flutter build apk --debug
```

CI (`.github/workflows/flutter.yml`): `flutter analyze`, `flutter test`, ardından
commit sayısından üretilen `versionCode` ile APK derleyip 14 gün artifact olarak
yükler. Sabit imza anahtarı `SAHA_KEYSTORE_B64`, `SAHA_KEYSTORE_PASSWORD`,
`SAHA_KEY_ALIAS`, `SAHA_KEY_PASSWORD` secret'larından gelir; tanımlı değilse
debug anahtarıyla imzalanır (üzerine kurulum bu yüzden bozulabilir).
Şu an CI yalnızca Android derler; iOS derlemesi/CI kontrolü yok.

## İlgili repolar

- `tate1192/saha` — Odoo 19 modülleri; tek gerçek bağımlılık.
- `tate1192/saha-mobile-pwa` — eski Expo/React Native istemci, hâlâ
  mobil.truncservis.com'da PWA olarak canlı. Bu repoyla kod/API bağımlılığı yok;
  yalnızca davranış referansı. Flutter istemci oturunca emekliye ayrılacak.

## Eksikler / yol haritası

- Foto/ek yükleme (`/media`) ve konum (`/gps/ping`): istemcide paket/uç yok
- Kuyruk için `client_uuid` + `write_date` çakışma kontrolü (backend ile birlikte)
- Release AAB / iOS derlemesi ve `dart format` kontrolünün CI'a eklenmesi
