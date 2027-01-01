# Prompt: Proje kurulumu

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Paketler, klasörler, tema, roller, yetki dosyası, ortak widget'lar, `main.dart`, Android ayarı |
| Gereksinimler | R01, R07, R08, R17 · NFR-01, NFR-04, NFR-05 |
| Dokümanlar | [`docs/03`](../../03-technical-architecture.md), [`docs/05`](../../05-ui-ux-guidelines.md), [`docs/06`](../../06-authentication-authorization.md) |
| Dosyalar | `lib/core/app_theme.dart`, `lib/core/view_status.dart`, `lib/core/permissions.dart`, `lib/models/enums.dart`, `lib/widgets/async_view.dart`, `lib/widgets/centered_content.dart`, `lib/main.dart`, `android/app/src/debug/AndroidManifest.xml` |
| Commit'ler | Adım 5: `df9162b` (prompt), `57c04a9`, `3b14d09`, `2fdfe74`, `b4cd77d`, `29d3135` |
| Günlük | [Kayıt 6](../PROMPT_JOURNAL.md) |

## Ortak sistem bağlamı

<!-- ortak: base/system-context.md -->
Bu bölüm sistemin 1.0.0 sürümündeki halini anlatır. İlgili özelliğe özgü rol, güvenlik ve veri kuralları aşağıdaki numaralı bölümlerdedir.

### Sistem özeti

ITOps Mobile, bir kurumun BT cihazlarını, zimmetlerini, destek taleplerini ve bakımlarını yöneten Android uygulamasıdır. Çalışan kendi cihazını görür ve sorun bildirir; BT personeli işi yürütür; yönetici hesapları,
maliyeti ve denetim kaydını da yönetir. Bütün veri gerçek bir sunucudan gelir; uygulamada örnek (mock) veri yoktur.

| Katman | Teknoloji |
|---|---|
| Mobil | Flutter 3.47.5, Dart 3.13.4, Material 3; yalnızca Android |
| Mobil paketler | `provider` 6.1.6, `go_router` 18.2.1, `dio` 5.11.1, `flutter_secure_storage` 11.2.0, `shared_preferences` 2.5.6, `intl` 0.20.3, `mobile_scanner` 7.5.1, `fl_chart` 1.3.2 |
| Backend | Java 25, Spring Boot 3.5.6 (Web, Security, Data JPA, Validation), `jjwt` 0.12.6 |
| Veritabanı | PostgreSQL 18, 22 tablo; şema `database/01` - `05` SQL dosyalarındadır, Hibernate yalnızca doğrular (`ddl-auto=validate`) |
| Canlı ortam | Backend Render'da (Docker, ücretsiz plan), veritabanı Neon'da. Adres: `https://mobil-itops-manager.onrender.com`, bütün uçların öneki `/api/v1` |

**Mimari.** Her katman yalnızca bir alttakini çağırır; ekran doğrudan HTTP isteği atmaz:

`screens/` ve `widgets/` → `providers/` (`ChangeNotifier`) → `repositories/` (uçlar, JSON → model) → `services/api_client.dart` (Dio, token, hata çevirme) → Spring Boot (`controller` → `service` → `repository`) → PostgreSQL

`models/` ve `core/` (tema, router, yetki, hata sınıfı, biçimlendirme) her katmandan kullanılır. `main.dart` yalnızca servisleri ve genel provider'ları kurar.

### Roller ve yetki sistemi

Her kullanıcının tek rolü vardır (`users.role`). C: ekleme, R: okuma, U: güncelleme, D: silme.

| Alan | `ADMIN` (yönetici) | `IT_STAFF` (BT personeli) | `EMPLOYEE` (çalışan) |
|---|---|---|---|
| Cihaz | C R U, konum değiştirme | C R U, konum hariç | R: yalnızca kendine zimmetli, fiyatsız |
| Zimmet | C R U (zimmetle, iade, devir) | C R U | R: kendi; U: kendi teslimini onaylama |
| Destek talebi | C R U, atama, her yorumu silme | C R U, atama, kendi yorumunu silme | C R: kendi; yorum; kendi yorumunu silme |
| Bakım | C R U | C R U | Yok |
| Bildirim | R U D: kendi | R U D: kendi | R U D: kendi |
| Rapor | Hepsi, maliyet dahil | Maliyet hariç | Yalnızca kendi özeti |
| Kullanıcı ve rol | C R U | R | Yok |
| Kategori | C R U | C R U | Yalnızca seçim listesi |
| Departman | C R U | Yalnızca seçim listesi | Yalnızca seçim listesi |
| Denetim kaydı | R | Yok | Yok |
| Kendi profili | R U (telefon, parola) | R U | R U |

- **Mobilde:** yetki yalnızca `lib/core/permissions.dart` içindedir (`AppAction`, `can(role, action)`). Ekranda `role == ...` yazılmaz. Menü, rota koruması (`app_router.dart`, `redirectFor`) ve düğmeler aynı dosyayı
  kullanır. Yetkisiz adres `/home`'a, oturumsuz kullanıcı `/login`'e yönlenir.
- **Backend'de asıl karar:** (1) `JwtAuthenticationFilter` token'ı ve hesabı denetler, (2) `SecurityConfig` rolün ucu çağırıp çağıramayacağına bakar, (3) Service kaydın sahibini denetler, (4) veritabanı iş kuralını korur. İstek
  elle gönderilse de bu dört kontrol çalışır.
- **Kanıt:** `PermissionMatrixIntegrationTest` 59 satırlık yetki tablosunu üç rolün token'ıyla dener.

### Güvenlik mekanizması

| Konu | Kural |
|---|---|
| Parola | Veritabanında yalnızca BCrypt özeti (`users.password_hash`); `ck_users_password_bcrypt` düz metni reddeder. En az 8 karakter, en fazla 72 bayt |
| Oturum | JWT (HMAC imzalı), süresi 8 saat. İçinde kullanıcı numarası ve parola özetinin parmak izi (`pwf`) vardır; rol ve parola özeti yoktur. Yenileme anahtarı yoktur |
| Her istekte | Kullanıcı veritabanından okunur: hesap kapatılırsa veya rolü değişirse hemen uygulanır |
| Parola değişince | Önceki bütün token'lar 401 alır; değiştiren telefon cevaptaki yeni token'la sürer |
| Kilit | 5 hatalı denemeden sonra 15 dakika. Hatalı giriş mesajı her nedende aynıdır |
| Telefonda token | `flutter_secure_storage` (Android Keystore), anahtar `access_token`. Parola, rol ve kullanıcı bilgisi diske yazılmaz |
| HTTPS | Yayın sürümü yalnızca `https://` adresini kabul eder (`AppConfig.isConfigured`) |
| Çevrimdışı kopya | Beş listenin ilk 20 satırı, kullanıcı ve role bağlı (`ListCache`). Fiyat, maliyet, seri numarası, konum ve notlar saklanmaz; kullanıcılar, denetim kaydı ve raporlar hiç saklanmaz. Çıkışta silinir; Android yedeği kapalıdır |
| Sırlar | `JWT_SECRET` ve veritabanı parolası yalnızca ortam değişkenindedir; koda, log'a, repoya ve ekran görüntüsüne yazılmaz |

Token iptali `ea1796f` ve `8d13ce3`, çevrimdışı kopya `28d0430` ile eklendi; önceki adımlarda yoktular.

### Veri ve silme politikası

- Kayıt silinmez: cihaz emekliye ayrılır, hesap kapatılır, departman pasife alınır. Silmeyi veritabanı da engeller (`fn_block_delete`). Yalnızca yorum ve bildirim silinir.
- Durum geçmişleri ve denetim kaydı değiştirilemez (`fn_block_modification`).
- Zamanlar UTC saklanır (`TIMESTAMPTZ`), mobilde yerel saate çevrilir.

### API kuralları

İstek ve cevap JSON'dur; giriş ve kayıt dışında her istek `Authorization: Bearer <token>` taşır. Sayfalı cevap: `{"content": [], "page": 0, "size": 20, "totalElements": 0, "totalPages": 0}`. Hata biçimi her uçta aynıdır:

```json
{"timestamp": "2026-12-16T10:00:00Z", "status": 409, "error": "Conflict", "message": "Bu seri numarası başka bir cihaza kayıtlı", "path": "/api/v1/assets"}
```

`ApiClient` her hatayı `AppException`'a (`type`, `message`, `fieldErrors`) çevirir; ekran HTTP kodunu bilmez:

| Durum | `type` | Kullanıcının gördüğü |
|---|---|---|
| İnternet yok, zaman aşımı | `network` | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." ve "Tekrar dene"; token silinmez |
| 400 | `validation` | `fieldErrors` ilgili alanın altında, yoksa `message` |
| 401, girişte | `unauthorized` | Backend'in mesajı |
| 401, diğer | `sessionExpired` | Giriş ekranı: "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." |
| 403 | `forbidden` | "Bu işlem için yetkiniz yok." |
| 403, parola zorunlu | `mustChangePassword` | Parola değiştirme ekranı |
| 404 | `notFound` | "Kayıt bulunamadı veya kaldırılmış." |
| 409 | `conflict` | Backend'in Türkçe mesajı; formda girilenler kalır |
| 5xx, okunamayan cevap | `server` | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." |

### Ekran kuralları

- Veri çeken ekran dört durumu gösterir (`AsyncView`, `ViewStatus`): yükleniyor (iskelet), hata ("Tekrar dene"), boş (açıklama), veri. Yenileme hatasında eski veri kalır.
- 600 dp altında tek sütun ve alt menü; 600 dp ve üstünde yan ray, liste en fazla 720 dp, form en fazla 560 dp. 360 dp, 800 dp ve %130 yazıda taşma olmaz.
- Erişilebilirlik: dokunma alanı en az 48 dp, ikon düğmesinin ipucu vardır, anlam yalnızca renkle verilmez, kontrast WCAG AA.
- Renk, boşluk ve yazı boyutu `app_theme.dart` ve `app_colors.dart`'tan gelir; ekranda sabit değer yazılmaz. Metinler Türkçedir, ham değer (`IN_PROGRESS`) gösterilmez.

### Kod kuralları

- Dosya `snake_case.dart`, sınıf `PascalCase`, üye `camelCase`; ekran `XxxScreen`, durum `XxxProvider`, API `XxxRepository`. Kod İngilizce, yorum ve ekran metni Türkçe.
- JSON elle okunur; eksik zorunlu alan ve bilinmeyen enum hatadır. Tarih ve para `core/formatters.dart` ile yazılır.
- 300 satırı geçen ekran `screens/<modül>/widgets/` altında bölünür. Yeni paket ancak modülün dokümanında yazıyorsa eklenir.
- Her parçada `dart format .`, `flutter analyze` (0 sorun) ve `flutter test` geçer; commit mesajı ve test adı gereksinim numarası taşır.
- Testler `test/` altında `lib/` ile aynı klasör yapısındadır ve gerçek sunucuya gitmez; sahte sınıflar yalnızca `test/fakes/` içindedir.
<!-- /ortak -->

## 1. Rol ve bağlam

Flutter geliştiricisi olarak çalışıyorsun. Repoda yalnızca boş Flutter iskeleti ve onaylı dokümanlar var; backend bulutta çalışıyor. Adım 5'in kurulum kısmını yap; giriş, menü ve modül ekranlarına geçme (Adım 6 - 13).

### Akış

- **Önce hazır olmalı:** `docs/01` - `docs/06` onaylı, backend canlı (Adım 4b).
- **Bu prompt üretir:** bütün modüllerin kullandığı tema, yetki dosyası ve ortak bileşenler.
- **Birlikte uygulanır:** `api-client.md`. **Sonraki adım:** giriş ve oturum (Adım 6).

## 2. Amaç

Her modülün aynı klasöre, aynı temaya ve aynı yetki dosyasına yaslanabileceği temiz bir başlangıç kurulsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/03-technical-architecture.md` | Katmanlar ve `lib/` klasörleri, bağımlılık kuralı, durum yönetimi (`ViewStatus`), tek merkezi yetki dosyası, isimlendirme, paket listesi, test kuralı |
| `docs/05-ui-ux-guidelines.md` | Renkler (indigo `#283593`, `fromSeed`), yazı, bileşen ölçüleri (boşluk 4'ün katları, köşe 12, 48 dp), Loading/Error/Empty, 600 dp eşiği |
| `docs/06-authentication-authorization.md` | Yetki tablosu (CRUD, üç rol); `permissions.dart` bununla birebir aynı olmalı |
| `docs/02-functional-requirements.md` | NFR-01, NFR-04, NFR-05, FR-09 |
| `base/api-client.md` | API istemcisi ve açılış ekranı bu prompt'la birlikte uygulanır |

### Veri

- Bu adımda veri modeli yalnızca `UserRole`'dür (`ADMIN`, `IT_STAFF`, `EMPLOYEE`; kaynak `users.role`). Bilinmeyen değerde hata verir.

### API

- Kurulumda istek yazılmaz; istemci ve sağlık isteği `api-client.md`'dedir.

## 4. Kısıtlar

- `go_router`, `shared_preferences`, `intl`, `fl_chart` bu adımda eklenmez; kullanılacakları adımda gelir.
- Kod üreten paket eklenmez. Sabit `fontSize` yazılmaz.
- Denenmeyen şey "çalışıyor" diye yazılmaz.

### Roller ve yetkiler

- `permissions.dart`, `docs/06` tablosunun her satırı için bir `AppAction` taşır; `can(role, action)` üç rol için tabloyla birebir aynıdır.
- "Kendi" hücrelerinde `can()` rolün işlemi yapabileceğini söyler; kaydın sahibini soran yardımcılar ilgili modülde eklenir.
- Bu adımda 40 işlem vardı; kategori, departman ve denetim kaydı Adım 13'te eklendi.

### Güvenlik

- HTTP yalnızca debug'da açıktır (`usesCleartextTraffic`, yerel backend için); release yalnızca HTTPS kullanır.
- Dosyanın başında "son karar backend'indir" yazar.

## 5. Adımlar ve onay noktaları

1. **Paketler:** `flutter pub add` ile bugünkü kararlı sürümleri ekle: `provider`, `dio`, `flutter_secure_storage`.
   `go_router`, `shared_preferences`, `intl`, `fl_chart` kullanılacakları adımda eklenecek; şimdi ekleme. Kod üreten paket
   (`json_serializable`, `freezed`) ekleme.
2. **Klasörler:** `lib/` altında `core/`, `models/`, `services/`, `repositories/`, `providers/`, `screens/`, `widgets/`
   (docs/03). Boşalan `.gitkeep` dosyalarını kaldır.
3. **Tema (`core/app_theme.dart`):** Material 3, `ColorScheme.fromSeed(seedColor: Color(0xFF283593))` ile açık ve koyu
   tema. Ölçüler tek yerde sabit olarak: boşluk 4/8/12/16/24, ekran kenarı 16, köşe 12, en küçük dokunma 48, tablet eşiği
   600 dp, liste en fazla 720 dp, form en fazla 560 dp. Kart ve giriş alanlarının köşesi 12. Sabit `fontSize` yazma.
4. **Ortak durum (`core/view_status.dart`):** `enum ViewStatus { loading, error, empty, data }`.
5. **Roller (`models/enums.dart`):** `enum UserRole { admin, itStaff, employee }`; backend değeri (`ADMIN`, `IT_STAFF`,
   `EMPLOYEE`) ile çeviri ve Türkçe `label`. Bilinmeyen değerde hata fırlat.
6. **Yetki (`core/permissions.dart`):** `enum AppAction` docs/06'daki tablonun her satırı için bir değer
   (cihaz, zimmet, talep, bakım, bildirim, rapor, kullanıcı/profil). `bool can(UserRole role, AppAction action)` tabloyla
   birebir aynı. "Kendi" yazan hücreler için `can()` rolün işlemi yapabileceğini söyler; kaydın sahibi olup olmadığını
   kontrol eden yardımcılar ilgili modül adımında eklenecek, şimdi yazma. Dosyanın başına "kaynak: docs/06, son karar
   backend'indir" yorumu.
7. **Ortak widget'lar (`widgets/`):**
   - `AsyncView`: `status`, `error` (`AppException?`), `onRetry`, `emptyIcon`, `emptyMessage`, isteğe bağlı
     `emptyAction`, `builder`. Loading: ortada `CircularProgressIndicator`. Error: ikon + `AppException.message` +
     "Tekrar dene" (`FilledButton.tonal`). Empty: ikon + mesaj + varsa düğme. İçerik `SafeArea` ve kaydırılabilir; yazı
     büyütmede taşmaz.
   - `CenteredContent`: geniş ekranda içeriği verilen en fazla genişlikte ortalar (720/560).
8. **`main.dart`:** yalnızca servisleri oluşturur (`AppConfig`, `TokenStorage`, `ApiClient`), provider'ları ağaca ekler ve
   `MaterialApp`'i açar. Başlık "ITOps Mobile", `themeMode: ThemeMode.system`, Türkçe metinler. Şimdilik `home`
   geçici açılış ekranıdır (api-client.md); `go_router` Adım 7'de gelir.
9. **Android:** `minSdk` `flutter_secure_storage`'ın istediğinden düşükse yükselt ve nedenini yorumla. HTTP yalnızca
   debug'da açık: `android/app/src/debug/AndroidManifest.xml`'e `android:usesCleartextTraffic="true"` (yerel backend
   `http://10.0.2.2:8080` için); release'de HTTP kapalı kalır.
10. **Testler (`test/`, `lib/` ile aynı klasör yapısı):** `permissions_test.dart` docs/06 tablosunun her satırını üç rolle
    dener (backend'deki `PermissionMatrixIntegrationTest` ile aynı satırlar); `enums_test.dart`; `async_view_test.dart`
    dört durumu ve "Tekrar dene"nin `onRetry`'ı çağırdığını dener. Varsayılan `widget_test.dart` silinir.
11. Kurallar: kod İngilizce, yorum ve ekran metni Türkçe; `dart format .` ve `flutter analyze` hatasız; `flutter test`
    geçmeli. Küçük commit'ler: paketler/klasörler, tema, yetki, ortak widget'lar ayrı ayrı. Denenmeyen şeyi "çalışıyor"
    diye yazma; emülatörde çalıştırma bu adımda yapılmaz.

İlk Gradle derlemesi 3 GB'tan az boş yer bırakırsa **DUR** ve sor. Doküman ile backend kaynağı çelişirse **DUR** ve sor.

### Ekran ve davranış

- Tema telefonun açık veya koyu ayarını izler (seçim Adım 11'de geldi).
- `AsyncView` dört durumu, `CenteredContent` geniş ekranda 720 / 560 dp sınırını sağlar.
- 360 dp genişlikte ve %130 yazıda taşma olmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Zimmetli cihazın durumu, iade alınınca değişir" · "Durum, bakım kaydı kapatılınca değişir" · "Emekli cihazın durumu değiştirilemez" · "Bakımdaki cihaz devredilemez" · "Arızalı cihaz devredilemez" · "Bu cihaz şu anda devredilemez" · "\n— Kapanış notu: " · "Yönetici" · "BT Personeli" · "Bilinmeyen rol: {…}" · "Onay bekliyor" · "Kapalı" · "Bilinmeyen hesap durumu: {…}" · "Müsait" · "Arızalı" · "Hasarlı" · "Garantisi bitiyor" · "Garantisi bitti" · "Garanti bilgisi yok" · "Yazıcı" · "Ağ cihazı" · "Monitör" · "Yüksek" · "İnceleniyor" · "Çözüldü" · "Çözülemedi" · "Önleyici bakım" · "Düzeltici bakım" · "Planlandı" · "Devam ediyor" · "Tamamlandı" · "İptal edildi" · "Gönderildi" · "İşlemde" · "Donanım" · "Yazılım" · "Arıza / sorun" · "Henüz kayıt yok"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar, `pubspec.yaml` (`provider`, `dio`, `flutter_secure_storage`) ve `test/` karşılıkları. Aşağıdaki tablo dosyaların 1.0.0 sürümündeki halidir; tema, enum ve yetki dosyaları sonraki adımlarda büyüdü.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AppSizes` | Ölçü sabitleri (docs/05 "Bileşenler" ve "Responsive kurallar"). Ekranlarda rastgele sayı yazılmaz; boşluk, köşe ve genişlik buradan alınır. Üyeler: `xs`, `sm`, `lg`, `xl`, `xxl`, `xxxl`, `chartColumn`, `chartHeight`, `stroke`. <br>`screenPadding`: Ekran kenar boşluğu. <br>`radius`: Kart, giriş alanı, düğme, panel ve diyaloğun köşe yarıçapı. <br>`iconSmall`: Etiket içindeki küçük ikon. <br>`sparkline`: Mini grafiğin yüksekliği. <br>`chartBar`: Rapor grafiklerinde yatay çubuğun kalınlığı, aylık sütunun eni ve sütun grafiğin yüksekliği. <br>`pressedScale`: Basılan öğenin ölçeği. <br>`disabledOpacity`: Material 3'te pasif yazının opaklığı. <br>`largeTextScale`: Yazı bundan fazla büyütülünce satırdaki etiket alta geçer. <br>`badge`: Modül rozeti ve avatarın kenarı. <br>`illustration`: Boş ve hata durumlarındaki çizimin kenarı. <br>`searchBar`: Ana sayfadaki arama çubuğunun yüksekliği. <br>`searchOverlap`: Arama çubuğunun başlık kartına binen yarısı. <br>`quickAction`: Hızlı işlem düğmesinin çapı. <br>`statCard`: İstatistik kartının iskeletteki yüksekliği. <br>`illustrationLarge`: Tanıtım sayfasındaki çizim. <br>`maxBrandHeight`: Giriş ekranındaki marka alanının en fazla yüksekliği. <br>`compactHeight`: Bundan alçak ekranda (klavye açık, yatay) marka alanı tek satıra iner. <br>`mark`: Açılış ve Hakkında'daki uygulama işareti. <br>`hairline`: İnce çizgi ve küçük göstergenin kalınlığı. <br>`minTouchTarget`: En küçük dokunma alanı (48 × 48 dp). <br>`fabClearance`: Listenin altında, yüzen düğme için bırakılan boşluk: düğme (56), altındaki pay ve satırla arası. <br>`tabletBreakpoint`: Bu genişlik ve üstü tablet sayılır (alt menü yerine yan ray). <br>`wideBreakpoint`: Bu genişlik ve üstünde ana sayfa kartları 4 sütundur. <br>`cardColumns(screenWidth)`: Ana sayfa kartlarının sütun sayısı: telefonda 2, tablette 3, geniş ekranda 4. <br>`maxListWidth`: Geniş ekranda liste içeriğinin en fazla genişliği. <br>`maxFormWidth`: Geniş ekranda formun en fazla genişliği. <br>`maxDialogWidth`: Geniş ekranda diyaloğun en fazla genişliği. |
| `AppShadows` | Gölgeler (docs/05). Koyu temada görünmezler; orada yüzey tonu ayırır. <br>`card`: Kart: yakın ve keskin + uzak ve yumuşak iki katman. <br>`low`: Başlık kartı. <br>`bottomBar`: Detaydaki sabit işlem çubuğu; gölge yukarı düşer. <br>`search`: Ana sayfadaki arama çubuğu. <br>`high`: Yüzen düğme. |
| `AppSurfaces` | Kartın yüzey tonu: açıkta beyaz, koyuda zeminden bir ton açık. Üyeler: `card(colors)`. |
| `AppTheme` | Açık ve koyu tema (docs/05 "Görsel tasarım dili"). Üyeler: `fontFamily`, `light`, `dark`. <br>`seedColor`: Ana renk: indigo #283593. Zemin ve yazı renkleri bundan üretilir. |
| `ViewStatus` (enum) | Veri çeken her ekranın ortak durumu (docs/03 "Durum yönetimi", NFR-01). |
| `AppAction` (enum) | Uygulamadaki bütün işlemler. Her değer docs/06 tablosunda bir satıra karşılık gelir. Üyeler: `assetListAll`, `assetListOwn`, `assetView`, `fiyatsız`, `assetCreate`, `assetUpdate`, `assetChangeStatus`, `assetChangeLocation`, `assetTimeline`, `assignmentListAll`, `assignmentListOwn`, `assignmentView`, `assignmentCreate`, `assignmentAcknowledge`, `assignmentReturn`, `assignmentTransfer`, `ticketList`, `ticketView`, `ticketCreate`, `ticketChoosePriority`, `commentCreate`, `commentDelete`, `diğerleri`, `ticketUpdate`, `ticketAssign`, `ticketChangeStatus`, `maintenanceView`, `maintenanceCreate`, `maintenanceChangeStatus`, `maintenanceUpdate`, `notificationList`, `notificationMarkRead`, `notificationDelete`, `reportOwn`, `reportOverview`, `reportCosts`, `userView`, `userCreate`, `userChangeStatus`, `userChangeRole`, `profileView`, `profileUpdate`, `categoryManage`, `departmentManage`, `auditView`. |
| `allowedRoles(action)` | Bu işlemi hangi roller yapabilir? `switch` bütün değerleri kapsamak zorunda olduğu için yeni bir AppAction eklenip burası unutulursa kod derlenmez. |
| `can(role, action)` | Rol bu işlemi yapabilir mi? Ekranlarda `role == ...` yazılmaz, bu fonksiyon kullanılır. |
| `actionForPath(location)` | Bölümün alt adresinin gerektirdiği işlem (docs/03 "Tek merkezi yetki dosyası"). Genel arama gibi menüde bölümü olmayan adres de buradadır. Null: ayrı bir yetki gerekmez, bölümün kendi yetkisi yeterlidir. |
| `canSeeAssetCosts(role)` | Cihazın fiyat, fatura ve maliyet bilgisini görebilir mi? Backend bu alanları EMPLOYEE'ye boş gönderir; bütün cihazları görebilen roller bunları da görür (FR-16). |
| `selectableStatuses(role, current)` | Elle seçilebilen yeni durumlar (FR-19). "Zimmetli" ve "Bakımda"yı yalnızca sistem atar. |
| `statusLockReason(current)` | Durum elle değiştirilemiyorsa nedeni; değiştirilebiliyorsa null. |
| `canAcknowledge(user, assignment)` | Teslimi yalnızca cihazı alan kişi onaylar; ADMIN başkasının yerine onaylayamaz (FR-25). |
| `canReturn(role, assignment)` | Aktif zimmet her durumda iade alınabilir; cihaz bakımda olsa bile (FR-26). |
| `canTransfer(role, assignment)` | Devir yalnızca cihaz "Zimmetli" iken olur. Bakımdaki cihazın da sahibi olabilir ama backend devrini reddeder (FR-27, iş kuralı 5). |
| `transferLockReason(assignment)` | Aktif zimmetteki cihaz devredilemiyorsa nedeni; devredilebiliyorsa null (iş kuralı 5). |
| `canAssignAsset(role, status, departmentId)` | Yalnızca müsait ve ortak kullanımda olmayan cihaz kişiye zimmetlenir (FR-24, iş kuralı 2). `departmentId` doluysa cihaz departmanın ortak cihazıdır. |
| `nextTicketStatuses(role, current)` | Talebin geçebileceği durumlar (FR-36). Kuralı veritabanı uygular (`fn_tickets_guard`); çözülen talep yeniden işleme alınmaz, kapanan talep hiç değişmez. |
| `canBeAssignedTickets(role)` | Talep yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 4 ve 6). |
| `canDeleteComment(user, comment, status)` | Yorumu yazan veya ADMIN siler; kapalı talepte kimse silemez (FR-33). |
| `maxTicketNote` | Çözüm ve kapanış notunun en fazla uzunluğu (backend `TicketStatusRequest`). |
| `closingNoteLimit(resolutionNote)` | Backend kapanış notunu çözüm notunun sonuna ekler ve birleşimi 1000 karakterde sessizce keser. Sınır kalan yere göre konur ki yazılan kaybolmasın (iş kuralı 3). |
| `AppSection` (enum) | Menüdeki bölümler (docs/modules/dashboard.md "Yetkilendirme"). Adı, ikonu ve rotası `app_menu.dart` içindedir; burada yalnızca yetkisi durur. Üyeler: `home`, `assets`, `tickets`, `notifications`, `more`, `assignments`, `maintenance`, `reports`, `users`, `categories`, `departments`, `audit`, `profile`, `settings`, `help`, `about`. |
| `requiredAction(section)` | Bölümü açmak için gereken işlem. Null: oturum açık olması yeterli. |
| `canOpen(role, section)` | Rol bu bölümü açabilir mi? Menü ve rota koruması aynı fonksiyonu kullanır (FR-09, R13). |
| `tabSections` | Alt menüdeki sekmeler, sırasıyla. |
| `moreSections` | "Diğer" sayfasındaki satırlar, sırasıyla. |
| `bottomMenuFor(role)` | Yardımcı fonksiyon |
| `moreMenuFor(role)` | Yardımcı fonksiyon |
| `UserRole` (enum) | Kullanıcı rolleri (docs/06 "Roller"). Backend değerleri: ADMIN, IT_STAFF, EMPLOYEE. Üyeler: `admin`, `itStaff`, `employee`, `UserRole(apiValue, label)`, `apiValue`, `label`. <br>`fromApi(value)`: Backend değerini enum'a çevirir. Bilinmeyen değer bir hatadır: sessizce yanlış rol verilmez. |
| `AccountStatus` (enum) | Hesap durumu (docs/06 "Hesap durumları"). Üyeler: `pending`, `active`, `disabled`, `AccountStatus(apiValue, label)`, `fromApi(value)`. <br>`apiValue`: Backend'in JSON'da kullandığı değer. <br>`label`: Ekranda gösterilen Türkçe ad. |
| `AssetStatus` (enum) | Cihaz durumu. "Zimmetli" ve "Bakımda" elle seçilmez, backend atar (FR-19). Üyeler: `available`, `assigned`, `inMaintenance`, `faulty`, `retired`, `AssetStatus(apiValue, label)`, `apiValue`, `label`. |
| `ReturnType` (enum) | Kapanan zimmet nasıl kapandı? Ekrandaki adı `AssignmentState`'ten gelir. Üyeler: `returned`, `transferred`, `ReturnType(apiValue)`, `apiValue`. |
| `PhysicalCondition` (enum) | Cihazın fiziksel durumu. Üyeler: `isNew`, `good`, `fair`, `poor`, `damaged`, `PhysicalCondition(apiValue, label)`, `apiValue`, `label`. |
| `WarrantyState` (enum) | Garanti durumu; backend bitiş tarihinden hesaplar. Üyeler: `active`, `expiringSoon`, `expired`, `noWarranty`, `WarrantyState(apiValue, label)`, `apiValue`, `label`. |
| `SpecType` (enum) | Kategorinin teknik özellik türü: formda ve detayda hangi alanların çıkacağını belirler. Ekranda gösterilmez, bu yüzden Türkçe adı yoktur. Üyeler: `computer`, `printer`, `network`, `monitor`, `none`, `SpecType(apiValue, label)`, `apiValue`, `label`. |
| `Severity` (enum) | Arıza önemi ve talep önceliği; ikisinin değerleri aynıdır. Üyeler: `low`, `medium`, `high`, `critical`, `Severity(apiValue, label)`, `apiValue`, `label`. |
| `FaultStatus` (enum) | Arıza kaydının durumu. Üyeler: `open`, `investigating`, `resolved`, `unresolved`, `FaultStatus(apiValue, label)`, `apiValue`, `label`. |
| `MaintenanceType` (enum) | Bakım türü. Üyeler: `preventive`, `corrective`, `MaintenanceType(apiValue, label)`, `apiValue`, `label`. |
| `MaintenanceStatus` (enum) | Bakım kaydının durumu. Üyeler: `planned`, `inProgress`, `waiting`, `completed`, `cancelled`, `MaintenanceStatus(apiValue, label)`, `apiValue`, `label`. |
| `WarrantyServiceStatus` (enum) | Garanti servisinin sonucu. Üyeler: `sent`, `completed`, `rejected`, `WarrantyServiceStatus(apiValue, label)`, `apiValue`, `label`. |
| `TicketStatus` (enum) | Destek talebinin durumu. Üyeler: `open`, `inProgress`, `waiting`, `resolved`, `closed`, `TicketStatus(apiValue, label)`, `apiValue`, `label`. |
| `TicketPriority` (enum) | Destek talebinin önceliği. Çalışan seçemez, BT belirler (FR-30, FR-34). Üyeler: `low`, `medium`, `high`, `critical`, `TicketPriority(apiValue, label)`, `apiValue`, `label`. <br>`isUrgent`: Ana sayfadaki "Acil talep" sayısının kapsadığı öncelikler. |
| `TicketCategory` (enum) | Destek talebinin kategorisi. Üyeler: `hardware`, `software`, `network`, `other`, `TicketCategory(apiValue, label)`, `apiValue`, `label`. |
| `TicketType` (enum) | Destek talebinin türü. Üyeler: `incident`, `request`, `TicketType(apiValue, label)`, `apiValue`, `label`. |
| `NotificationType` (enum) | Bildirimin türü (docs/modules/notifications.md "Türler"). Üyeler: `ticketAssigned`, `ticketStatusChanged`, `assetAssigned`, `maintenanceUpcoming`, `maintenanceOverdue`, `warrantyExpiring`, `general`, `NotificationType(apiValue)`, `apiValue`. <br>`fromApi(value)`: Diğer enum'lardan farklı olarak bilinmeyen değer hata değildir: bildirim yardımcı bilgidir, yeni bir tür bütün listeyi açılmaz hale getirmesin. <br>`isReminder`: Günlük hatırlatma mı? İş sürüyorsa silinince yeniden oluşabilir. |
| `NotificationSeverity` (enum) | Bildirimin önemi. Bilinmeyen değer sıradan sayılır. Üyeler: `info`, `warning`, `critical`, `NotificationSeverity(apiValue)`, `apiValue`, `fromApi(value)`. |
| `AsyncView` | Veri çeken her ekranın ortak Loading / Error / Empty / Data görünümü (docs/05, NFR-01). Ekran yalnızca durumu ve veriyi verir; dört durumun görünümü her ekranda aynıdır. Üyeler: `AsyncView({status, builder, error, onRetry, emptyIcon, emptyMessage, emptyHint, emptyIllustration, emptyAction, loading})`, `status`, `emptyIcon`, `emptyMessage`, `emptyIllustration`. <br>`builder`: Veri varken gösterilecek içerik. <br>`error`: Hata durumunda mesajı gösterilir (teknik ayrıntı yok, NFR-04). <br>`onRetry`: "Tekrar dene" düğmesi; verilmezse düğme gösterilmez. <br>`emptyHint`: Boş durumda ne yapılacağını söyleyen açıklama. <br>`loading`: Gelecek içeriğin biçiminde iskelet; verilmezse liste iskeleti. <br>`emptyAction`: Boş durumda isteğe bağlı işlem düğmesi (örnek: "Yeni talep"). |
| `StatusMessage` | Ortada çizim + mesaj + isteğe bağlı düğme. Boş ve hata durumları ile açılış ekranı bunu kullanır. Kaydırılabilir olduğu için yazı büyütüldüğünde veya ekran yatayken taşmaz. Üyeler: `StatusMessage({icon, message, hint, illustration, detail, action, isError})`, `message`, `detail`, `action`, `isError`. <br>`icon`: Çizimin ortasındaki ikon; `illustration` verilirse kullanılmaz. <br>`hint`: Mesajın altındaki açıklama: ne yapılabilir? <br>`illustration`: Verilmezse hata veya boş durum çizimi kullanılır. |
| `CenteredContent` | Geniş ekranda içeriği en fazla `maxWidth` genişlikte ortalar (docs/05 "Responsive kurallar"). Telefonda (dar ekranda) içerik tam genişlik kalır. Üyeler: `CenteredContent({child, maxWidth, heightFactor})`, `maxWidth`. <br>`heightFactor`: 1 ise içeriğin boyu kadar yer kaplar; alt çubuklarda gerekir. |
| `main()` | Yalnızca servisleri oluşturur, genel provider'ları ağaca ekler ve uygulamayı başlatır (docs/03). |
| `ItOpsApp` | Üyeler: `ItOpsApp({config, apiClient, authRepository, authProvider, settings, listStorage, codeReader, clock})`, `config`, `apiClient`, `authRepository`, `authProvider`, `settings`. <br>`listStorage`: Son görülen listelerin saklandığı yer (FR-63). <br>`codeReader`: QR / barkod okuyucu; testte kamera olmadığı için yerine sahtesi verilir. <br>`clock`: Selamlamanın ve saklanan listelerin saati; testte sabitlenir. |

## 7. Kabul kriterleri ve test planı

- `flutter analyze` 0 sorun, `flutter test` tamamı geçer. Yetki testi `docs/06` tablosunun elle yazılmış kopyasıyla karşılaştırır.

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/core/permissions_test.dart` | 2 | tablo bütün AppAction değerlerini bir kez kapsar · …: ADMIN=…, IT_STAFF=…, EMPLOYEE=… |
| `test/models/enums_test.dart` | 4 | backend rol değerleri enum'a çevrilir · her rolün Türkçe adı ve backend değeri var · bilinmeyen rol sessizce kabul edilmez · hesap durumları çevrilir, bilinmeyen değer hata verir |
| `test/widgets/async_view_test.dart` | 6 | loading: yalnızca iskelet · data: içerik gösterilir · empty: açıklama mesajı gösterilir · error: Türkçe mesaj ve "Tekrar dene" onRetry'ı çağırır · error: onRetry yoksa düğme gösterilmez · 360 dp ve %130 yazı büyütmede taşma olmaz (NFR-05) |

## 8. Öz denetim listesi

- [ ] Yetki dosyası `docs/06` ile satır satır aynı mı?
- [ ] Listede yazmayan paket eklendi mi? (Beklenen: hayır)
- [ ] Release derlemesinde HTTP açık mı? (Beklenen: hayır)
- [ ] Dört durumun da testi var mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| İlk derleme NDK ve SDK indirir, disk dolar | Derlemeden önce ve sonra boş alan söylenir; sınır 3 GB |
| Mobil yetki tablosu backend'den ayrışır | İki tarafın da tablo testi vardır |
| `minSdk` güvenli depo için düşük kalır | Paketin istediği değerle karşılaştırılır |

## 10. Sonuç ve sapmalar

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
