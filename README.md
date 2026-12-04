# Saha Mobile App (Flutter)

Softteknik saha operasyon mobil uygulamasının Flutter istemcisi. Odoo 19 tarafındaki
`field_operation` modülleriyle konuşur; iş listesi, iş detayı, form doldurma, foto/konum
ve çevrimdışı kuyruk bu uygulamanın kapsamı.

Bu repo iskelet halinde: giriş ekranı ve Odoo bağlantısı sıradaki adım.

## Durum

- Flutter 3.50.1 / Dart 3.14 (stable)
- Platformlar: Android + iOS
- Paket adı: `com.softteknik.saha`
- `flutter analyze` temiz, temel widget testi var
- Backend çağrısı yok, veri yok

## Çalıştırma

```bash
flutter pub get
flutter test
flutter analyze
flutter run          # bağlı cihaz/emülatör
flutter build apk --debug
```

## Planlanan mimari

```
lib/
  app/            # yönlendirme, tema
  core/network/   # Odoo JSON-RPC / REST istemcisi, hata eşleme
  features/
    auth/         # sunucu + veritabanı + kullanıcı girişi
    jobs/         # iş listesi, iş detayı, durum geçişleri
    forms/        # şema güdümlü form doldurma
    media/        # foto/ek yükleme
  offline/        # yerel kuyruk, tekrar gönderim (idempotency)
```

Backend tarafı: Odoo modülü `field_operation_mobile` (ayrı repo: `saha`).
Kimlik doğrulama Odoo oturumu üzerinden; token'lar sunucuda hash'lenerek saklanır.

## İlgili repolar

- `tate1192/saha` — Odoo 19 modülleri
- `tate1192/saha-mobile-pwa` — mevcut Expo/React Native istemci + PWA (mobil.truncservis.com)
