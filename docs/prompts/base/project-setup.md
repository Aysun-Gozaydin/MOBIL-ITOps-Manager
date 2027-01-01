# Prompt: Proje Kurulumu

> Yapay zekâya verilecek prompt. Dayandığı dokümanlar başta belirtilir.

**Durum:** Onaylandı · **Tarih:** 2026-12-22 · **Adım:** 5 (Flutter temeli) · **İlgili isterler:** R01, R07, R08, R17

## Dayandığı dokümanlar

| Doküman | Bu prompt için kullanılan kısım |
|---|---|
| `03-technical-architecture.md` | Katmanlar ve `lib/` klasörleri, bağımlılık kuralı, durum yönetimi (`ViewStatus`), tek merkezi yetki dosyası, isimlendirme, paket listesi, test kuralı |
| `05-ui-ux-guidelines.md` | Renkler (indigo `#283593`, `fromSeed`), yazı, bileşen ölçüleri (boşluk 4'ün katları, köşe 12, 48 dp), Loading/Error/Empty, 600 dp eşiği |
| `06-authentication-authorization.md` | Yetki tablosu (CRUD, üç rol); `permissions.dart` bununla birebir aynı olmalı |
| `02-functional-requirements.md` | NFR-01, NFR-04, NFR-05, FR-09 |
| `api-client.md` | API istemcisi ve açılış ekranı bu prompt'la birlikte uygulanır |

## Prompt metni

> CLAUDE.md, docs/03, docs/05, docs/06 ve bu dosyayı oku. Adım 5'in kurulum kısmını yap; giriş, menü ve modül ekranlarına
> geçme (Adım 6-13).
>
> 1. **Paketler:** `flutter pub add` ile bugünkü kararlı sürümleri ekle: `provider`, `dio`, `flutter_secure_storage`.
>    `go_router`, `shared_preferences`, `intl`, `fl_chart` kullanılacakları adımda eklenecek; şimdi ekleme. Kod üreten paket
>    (`json_serializable`, `freezed`) ekleme.
> 2. **Klasörler:** `lib/` altında `core/`, `models/`, `services/`, `repositories/`, `providers/`, `screens/`, `widgets/`
>    (docs/03). Boşalan `.gitkeep` dosyalarını kaldır.
> 3. **Tema (`core/app_theme.dart`):** Material 3, `ColorScheme.fromSeed(seedColor: Color(0xFF283593))` ile açık ve koyu
>    tema. Ölçüler tek yerde sabit olarak: boşluk 4/8/12/16/24, ekran kenarı 16, köşe 12, en küçük dokunma 48, tablet eşiği
>    600 dp, liste en fazla 720 dp, form en fazla 560 dp. Kart ve giriş alanlarının köşesi 12. Sabit `fontSize` yazma.
> 4. **Ortak durum (`core/view_status.dart`):** `enum ViewStatus { loading, error, empty, data }`.
> 5. **Roller (`models/enums.dart`):** `enum UserRole { admin, itStaff, employee }`; backend değeri (`ADMIN`, `IT_STAFF`,
>    `EMPLOYEE`) ile çeviri ve Türkçe `label`. Bilinmeyen değerde hata fırlat.
> 6. **Yetki (`core/permissions.dart`):** `enum AppAction` docs/06'daki tablonun her satırı için bir değer
>    (cihaz, zimmet, talep, bakım, bildirim, rapor, kullanıcı/profil). `bool can(UserRole role, AppAction action)` tabloyla
>    birebir aynı. "Kendi" yazan hücreler için `can()` rolün işlemi yapabileceğini söyler; kaydın sahibi olup olmadığını
>    kontrol eden yardımcılar ilgili modül adımında eklenecek, şimdi yazma. Dosyanın başına "kaynak: docs/06, son karar
>    backend'indir" yorumu.
> 7. **Ortak widget'lar (`widgets/`):**
>    - `AsyncView`: `status`, `error` (`AppException?`), `onRetry`, `emptyIcon`, `emptyMessage`, isteğe bağlı
>      `emptyAction`, `builder`. Loading: ortada `CircularProgressIndicator`. Error: ikon + `AppException.message` +
>      "Tekrar dene" (`FilledButton.tonal`). Empty: ikon + mesaj + varsa düğme. İçerik `SafeArea` ve kaydırılabilir; yazı
>      büyütmede taşmaz.
>    - `CenteredContent`: geniş ekranda içeriği verilen en fazla genişlikte ortalar (720/560).
> 8. **`main.dart`:** yalnızca servisleri oluşturur (`AppConfig`, `TokenStorage`, `ApiClient`), provider'ları ağaca ekler ve
>    `MaterialApp`'i açar. Başlık "ITOps Mobile", `themeMode: ThemeMode.system`, Türkçe metinler. Şimdilik `home`
>    geçici açılış ekranıdır (api-client.md); `go_router` Adım 7'de gelir.
> 9. **Android:** `minSdk` `flutter_secure_storage`'ın istediğinden düşükse yükselt ve nedenini yorumla. HTTP yalnızca
>    debug'da açık: `android/app/src/debug/AndroidManifest.xml`'e `android:usesCleartextTraffic="true"` (yerel backend
>    `http://10.0.2.2:8080` için); release'de HTTP kapalı kalır.
> 10. **Testler (`test/`, `lib/` ile aynı klasör yapısı):** `permissions_test.dart` docs/06 tablosunun her satırını üç rolle
>     dener (backend'deki `PermissionMatrixIntegrationTest` ile aynı satırlar); `enums_test.dart`; `async_view_test.dart`
>     dört durumu ve "Tekrar dene"nin `onRetry`'ı çağırdığını dener. Varsayılan `widget_test.dart` silinir.
> 11. Kurallar: kod İngilizce, yorum ve ekran metni Türkçe; `dart format .` ve `flutter analyze` hatasız; `flutter test`
>     geçmeli. Küçük commit'ler: paketler/klasörler, tema, yetki, ortak widget'lar ayrı ayrı. Denenmeyen şeyi "çalışıyor"
>     diye yazma; emülatörde çalıştırma bu adımda yapılmaz.

## Beklenen çıktı

| Dosya | İçerik |
|---|---|
| `pubspec.yaml` | `provider`, `dio`, `flutter_secure_storage` |
| `lib/core/app_theme.dart` | Açık/koyu tema, ölçü sabitleri |
| `lib/core/view_status.dart` | `ViewStatus` |
| `lib/core/permissions.dart` | `AppAction`, `can()` |
| `lib/models/enums.dart` | `UserRole` |
| `lib/widgets/async_view.dart`, `lib/widgets/centered_content.dart` | Ortak durum ve genişlik bileşenleri |
| `lib/main.dart` | Servisler, provider'lar, `MaterialApp` |
| `android/app/src/debug/AndroidManifest.xml` | Debug'da HTTP izni |
| `test/core/permissions_test.dart`, `test/models/enums_test.dart`, `test/widgets/async_view_test.dart` | Birim ve widget testleri |

Başarı ölçütü: `flutter analyze` 0 sorun, `flutter test` tamamı geçer. Emülatörde çalıştırma sonraki iş.

## Sonuç ve notlar

**Tarih:** 2026-12-22 · **Commit'ler:** `57c04a9`, `3b14d09`, `2fdfe74`, `b4cd77d`, `29d3135` (`main.dart`)

- Beklenen dosyaların hepsi yazıldı. `flutter analyze`: 0 sorun. `flutter test`: tüm proje 85 test, hepsi geçti.
- Plandan farklar:
  - `async_view.dart`'a `StatusMessage` eklendi (ikon + mesaj + düğme). Boş/hata durumları ve açılış ekranı ortak kullanıyor.
  - `permissions.dart`'ta `docs/06`'daki "öncelik seçemez" notu için ayrı bir işlem var: `ticketChoosePriority` (yalnızca personel).
    Toplam 40 işlem; test, `docs/06` tablosunun bağımsız bir kopyasıyla karşılaştırıyor.
  - Varsayılan `test/widget_test.dart` silindi, boş klasörlerdeki `.gitkeep` dosyaları kaldırıldı.
- `async_view_test`: 360 dp genişlik ve %130 yazı büyütmede taşma olmadığı denendi (NFR-05).
- **Emülatörde (2026-12-22, Pixel 8, Android 16 / API 36):**
  - Uygulama açıldı; Material 3 indigo açık tema göründü.
  - Koyu tema, tablet görünümü ve gerçek telefon denenmedi.
- **İlk Gradle derlemesi 340 sn sürdü ve çok disk kullandı.**
  - Gradle, Android NDK 28.2'yi (2,8 GB), SDK Platform 35/36'yı ve CMake'i kendisi indirdi.
  - Boş alan 9,1 GB'tan 2,5 GB'a kadar düştü. Kullanıcının koyduğu 3 GB sınırı aşıldığı için durup soruldu.
  - Kullanıcı yer açtı (76 GB), ondan sonra devam edildi.

