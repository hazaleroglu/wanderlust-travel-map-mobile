# Wanderlust Mobile

## Backend bağlantısı

Önce `wanderlust_backend` klasöründe servisleri başlatın:

```sh
docker compose up -d
```

iOS Simulator varsayılan olarak `http://127.0.0.1:3000/api/v1`, Android Emulator
ise `http://10.0.2.2:3000/api/v1` adresini kullanır. Normal Run yeterlidir. Adresi
elle değiştirmek gerekirse:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

Fiziksel cihazda `127.0.0.1` bilgisayarı göstermez. Bilgisayarın yerel ağ IP adresini
`API_BASE_URL` olarak verin; yayın ortamında mutlaka HTTPS kullanın.

Flutter tabanlı, offline-first Wanderlust mobil uygulaması. Bu proje web
uygulamasından tamamen ayrıdır; web dizinini yalnızca veri ve davranış referansı
olarak kullanır.

## Başlangıç

Flutter SDK kurulduktan sonra:

```sh
flutter create --platforms=android,ios --org com.wanderlust .
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run
```

`flutter create` mevcut `lib/`, `assets/` ve `pubspec.yaml` içeriğini koruyarak
eksik Android/iOS runner dosyalarını üretmek için proje kökünde çalıştırılmalıdır.

## İlk dikey dilim

- Sürümlü yer verisi
- Drift'e ilk import
- Türkçe karakter duyarsız arama
- Kategori filtreleme
- Android'de Google Maps, iOS'ta Apple Maps ve isimli pinler
- Yer detay bottom sheet
- Yerel favoriler ve ziyaret durumu

Harita Android'de Google Maps, iOS'ta Apple Maps ile çizilir. Google Maps
anahtarını Git'e eklenmeyen `android/local.properties` dosyasına ekleyin:

```properties
MAPS_API_KEY=yeni_kisitlanmis_google_maps_anahtariniz
```

Anahtarı yalnızca `Maps SDK for Android`, uygulama kimliği
`com.wanderlust.wanderlust_mobile` ve imzalama SHA-1 değeriyle kısıtlayın. Apple
Maps ayrıca API anahtarı istemez.
