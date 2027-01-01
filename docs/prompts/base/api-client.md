# Prompt: API istemcisi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Adres ayarı, hata sınıfı, token deposu, Dio istemcisi, sağlık kontrolü, açılış ekranı |
| Gereksinimler | FR-07 · NFR-01, NFR-04, NFR-06 · AC-04, AC-14 · R07, R09, R10, R12 |
| Dokümanlar | [`docs/03`](../../03-technical-architecture.md), [`docs/06`](../../06-authentication-authorization.md) |
| Dosyalar | `lib/core/app_config.dart`, `lib/core/app_exception.dart`, `lib/services/token_storage.dart`, `lib/services/api_client.dart`, `lib/models/health_info.dart`, `lib/repositories/health_repository.dart`, `lib/repositories/response_parser.dart`, `lib/providers/startup_provider.dart`, `lib/screens/startup/startup_screen.dart`, `config/cloud.json`, `config/local.json` |
| Commit'ler | Adım 5: `df9162b` (prompt), `1b69edd`, `726c837`, `29d3135` |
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

Flutter geliştiricisi olarak çalışıyorsun. Tema, `AsyncView` ve `main.dart` hazır (`project-setup.md`); henüz hiçbir istek atılmıyor. Backend Render'da canlı ve ücretsiz planda uykuya geçiyor.

### Akış

- **Önce hazır olmalı:** `project-setup.md`; canlı backend.
- **Bu prompt üretir:** bütün repository'lerin kullandığı tek istemci ve tek hata sınıfı.
- **Sonraki adım:** giriş ve oturum (Adım 6), `onSessionExpired`'ı `AuthProvider`'a bağlar.

## 2. Amaç

Her modül aynı yoldan istek atsın; token, zaman aşımı ve hata çevirme tek yerde olsun ve uyuyan sunucu hata gibi görünmesin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/03-technical-architecture.md` | "API istemcisi" (adres, zaman aşımları, token, sayfalama), "Backend'in hata biçimi", "Sunucunun uyanması" (5 sn / 120 sn), "İki sağlık ucu", "Hataların ele alınması" (tür tablosu, 401 ve 403 ayrımı), "Oturum ve token saklama" |
| `docs/06-authentication-authorization.md` | Tokensız uçlar (`/auth/login`, `/auth/register`, `/api/health`) |
| `docs/02-functional-requirements.md` | FR-07, NFR-01, NFR-04, NFR-06, AC-04, AC-14 |
| `base/project-setup.md` | Tema, `AsyncView`, `main.dart` bu prompt'tan önce hazır |
| Backend kaynak kodu | `ErrorResponse` alanları, `HealthResponse` alanları, `SecurityConfig` 401/403 mesajları |

### Veri

- `HealthInfo`: durum, veritabanı adı, sürümü ve üç sayı (departman, çalışan, kategori).
- Token tek kayıttır: anahtar `access_token`, Android Keystore ile şifreli.

### API

- `GET /api/health` (veritabanına gider, tokensız). Örnek adres: `https://mobil-itops-manager.onrender.com/api/health`.
- `get`, `post`, `put`, `patch`, `delete` çözülmüş JSON döner; çağıran `DioException` görmez.
- Tokensız uçlar: `/v1/auth/login`, `/v1/auth/register`, `/health`.

## 4. Kısıtlar

- Kodda sabit API adresi yazılmaz; `--dart-define-from-file=config/cloud.json` ile verilir.
- Log interceptor'ı ve bağlantı denetleme paketi eklenmez.
- Gerçek sunucuya istek atan otomatik test yazılmaz.

### Roller ve yetkiler

- İstemci rol bilmez. 401 oturumu kapatır, 403 kapatmaz; fark kullanıcıya ayrı mesajla anlatılır.

### Güvenlik

- Token, parola ve `Authorization` başlığı günlüğe yazılmaz.
- Girişteki 401 token silmez; diğer 401 siler ve `onSessionExpired` çağırır. İnternet yokken token silinmez.
- Yayın sürümünde `https://` olmayan adres `isConfigured = false` yapar (NFR-06).

## 5. Adımlar ve onay noktaları

1. **Ayar (`core/app_config.dart`):** API adresi `String.fromEnvironment('API_BASE_URL')` ile okunur, kodda sabit adres
   yazılmaz. Adresler repodaki `config/cloud.json` (`https://mobil-itops-manager.onrender.com`) ve `config/local.json`
   (`http://10.0.2.2:8080`) dosyalarında durur; çalıştırma `flutter run --dart-define-from-file=config/cloud.json`. Adres
   boşsa veya release sürümünde `https://` değilse `isConfigured = false` (NFR-06). Bu dosyalarda gizli bilgi olmaz.
2. **Hata sınıfı (`core/app_exception.dart`):** `enum AppErrorType { network, validation, unauthorized, sessionExpired,
   mustChangePassword, forbidden, notFound, conflict, server }`; `AppException(type, message, {fieldErrors, statusCode})`.
   Bütün Türkçe hata metinleri bu dosyada, tek yerde. Çeviri kuralı docs/03'teki tabloyla birebir:
   - bağlantı hatası ve zaman aşımı → `network`, sabit mesaj
   - 400 → `validation`, backend `message` ve `fieldErrors`
   - 401 ve istek `/auth/login` → `unauthorized`, backend `message`; diğer 401 → `sessionExpired`, sabit mesaj
   - 403 ve mesaj "Devam etmeden önce parolanızı değiştirmelisiniz" → `mustChangePassword`; diğer 403 → `forbidden`,
     sabit mesaj
   - 404 → `notFound`, sabit mesaj; 409 → `conflict`, backend `message`
   - 5xx, gövdesi okunamayan cevap ve diğer her şey → `server`, sabit mesaj (teknik ayrıntı yok, NFR-04)
3. **Token deposu (`services/token_storage.dart`):** soyut `TokenStorage` (`read`, `write`, `delete`) ve
   `flutter_secure_storage` kullanan `SecureTokenStorage` (anahtar `access_token`). Testte kullanılacak bellek içi sürüm
   `test/` altında. Parola hiçbir yerde saklanmaz.
4. **API istemcisi (`services/api_client.dart`):** tek `Dio`; `baseUrl` = adres + `/api`; bağlanma 10 sn, cevap 20 sn.
   - Interceptor her isteğe `Authorization: Bearer <token>` ekler; `/v1/auth/login`, `/v1/auth/register` ve `/health`
     isteklerine eklemez.
   - Login dışındaki bir istekte 401 gelirse token silinir ve kurucuya verilen `onSessionExpired` çağrılır
     (`AuthProvider` Adım 6'da bağlanacak).
   - `get`, `post`, `put`, `patch`, `delete` metotları çözülmüş JSON döner, her hatayı `AppException`'a çevirip fırlatır;
     çağıran hiçbir zaman `DioException` görmez. İstek başına cevap süresi verilebilir (`receiveTimeout`).
   - Token, parola ve `Authorization` başlığı log'a yazılmaz; log interceptor'ı ekleme.
5. **Sağlık kontrolü:** `models/health_info.dart` (`fromJson`, backend `HealthResponse` alanları);
   `repositories/health_repository.dart`: `GET /health`, cevap süresi **120 sn**.
6. **Geçici açılış ekranı:** `providers/startup_provider.dart` + `screens/startup/startup_screen.dart`.
   - Durumlar: `notConfigured`, `checking`, `waking`, `ready`, `error`.
   - Açılışta sağlık kontrolü başlar. **5 sn** içinde cevap gelmezse `waking`: "Sunucu uyanıyor, bu bir dakika kadar
     sürebilir" + ilerleme göstergesi + geçen saniye. 120 sn'de cevap yoksa `network` hatası ve "Tekrar dene".
   - `ready`: "Sunucu hazır", veritabanı adı, sürümü ve üç sayı; "Giriş ekranı Adım 6'da eklenecek" notu.
   - `notConfigured`: adresin nasıl verileceğini anlatan kısa Türkçe mesaj.
   - 5 sn ve 120 sn kurucudan değiştirilebilir (test için); varsayılanlar docs/03'teki değerler.
   - Ekran `AsyncView` ile aynı görünümü kullanır, 360 ve 800 dp'de taşmaz.
7. **Testler:** Dio'ya sahte `HttpClientAdapter` verilerek (ek paket yok):
   - `app_exception_test.dart`: tablodaki her durum için doğru tür ve mesaj
   - `api_client_test.dart`: token ekleniyor; login/register/health'e eklenmiyor; login dışı 401'de token siliniyor ve
     `onSessionExpired` çağrılıyor; login 401'inde ikisi de olmuyor
   - `health_info_test.dart`: gerçek backend cevabı örneğiyle `fromJson`
   - `startup_provider_test.dart`: kısa sürelerle `checking → waking → ready`, zaman aşımında `error`, adres yoksa
     `notConfigured`
   - `startup_screen_test.dart`: `waking` durumunda uyanma mesajı görünüyor
8. Kurallar `base/project-setup.md` ile aynı. Küçük commit'ler: hata sınıfı + ayar, token deposu + API istemcisi, sağlık kontrolü
   + açılış ekranı ayrı ayrı. Gerçek sunucuya istek atan otomatik test yazma.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Açılış: önce "Sunucuya bağlanılıyor...", 5 sn sonra "Sunucu uyanıyor, bu bir dakika kadar sürebilir" ve geçen saniye, 120 sn sonra hata ve "Tekrar dene".
- Bu adımda açılış geçiciydi ve "Sunucu hazır" ekranında bitiyordu; Adım 6'da oturuma, Adım 8.5'te yeni görünüme bağlandı. Bugünkü hali: `screens/startup-screen.md`.
- 360 ve 800 dp'de taşma olmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Girilen bilgileri kontrol edin." · "E-posta veya parola hatalı." · "İşlem mevcut kayıtla çakışıyor. Sayfayı yenileyip tekrar deneyin." · "Sunucu adresi ayarlanmamış" · "Uygulamayı şu komutla çalıştırın:\nflutter run --dart-define-from-file=config/cloud.json"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar, beş test dosyası ve bellek içi token deposu. Aşağıdaki tablo 1.0.0 sürümüdür; form süresi, sayfa okuma ve çevrimdışı kopya sonraki adımlarda eklendi.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AppConfig` | Uygulama ayarları (docs/03 "API istemcisi").  API adresi kodda yazmaz; çalıştırırken verilir: flutter run --dart-define-from-file=config/cloud.json   (Render) flutter run --dart-define-from-file=config/local.json   (emülatörden … Üyeler: `AppConfig({apiBaseUrl, isRelease})`. <br>`AppConfig.fromEnvironment()`: `--dart-define` ile verilen değerleri okur. <br>`apiBaseUrl`: Sunucunun kök adresi, örnek `https://mobil-itops-manager.onrender.com`. <br>`isRelease`: Yayın (release) sürümü mü? Yayında yalnızca HTTPS kabul edilir (NFR-06). <br>`isConfigured`: Adres kullanılabilir mi? Boşsa, geçersizse veya yayında `https://` değilse hayır. <br>`normalizedBaseUrl`: Sondaki `/` atılmış adres. |
| `AppErrorType` (enum) | Hata türleri. Her birinin ekrandaki davranışı docs/03'teki tabloda yazar. Üyeler: `network`, `validation`, `unauthorized`, `sessionExpired`, `mustChangePassword`, `forbidden`, `notFound`, `conflict`, `server`. |
| `AppErrorMessages` | Kullanıcıya gösterilen sabit metinler. Üyeler: `network`, `validation`, `unauthorized`, `sessionExpired`, `mustChangePassword`, `forbidden`, `notFound`, `conflict`, `server`. |
| `AppException` | Üyeler: `AppException(type, message, {fieldErrors, statusCode})`, `type`, `statusCode`. <br>`AppException.network()`: İnternet yok, sunucu kapalı veya zaman aşımı. Token silinmez. <br>`AppException.server({statusCode})`: 5xx, okunamayan cevap veya beklenmeyen her durum. Teknik ayrıntı gösterilmez. <br>`AppException.fromResponse({statusCode, data, path})`: Backend'in hata cevabını (ErrorResponse: status, message, fieldErrors...) çevirir. `path` isteğin yoludur; 401'in giriş isteğinden mi geldiğini ayırmak için gerekir. <br>`message`: Ekranda gösterilebilir Türkçe mesaj. <br>`fieldErrors`: Yalnızca 400'de: alan adı → hata mesajı (form alanının altında gösterilir, NFR-03). |
| `SecureTokenStorage` | Android Keystore ile şifrelenen güvenli depo (`flutter_secure_storage`). Üyeler: `read()`, `write(token)`, `delete()`. |
| `ApiClient` | Backend ile konuşan tek HTTP istemcisi (docs/03 "API istemcisi").  - Her isteğe `Authorization: Bearer <token>` ekler (giriş, kayıt ve sağlık kontrolü hariç). Üyeler: `ApiClient({config, tokenStorage, onSessionExpired, onPasswordChangeRequired, httpClientAdapter})`, `connectTimeout`, `receiveTimeout`, `get(path, {query, receiveTimeout})`, `post(path, {data, receiveTimeout})`, `put(path, {data})`, `patch(path, {data})`, `delete(path)`. <br>`isConnected`: Son istekte sunucudan cevap geldi mi? Hata cevabı da cevaptır. Çevrimdışı liste şeridi bunu dinler (FR-63); internetin kendisi ayrıca yoklanmaz. <br>`onSessionExpired`: Oturum düştüğünde çağrılır (AuthProvider bağlanır). <br>`onPasswordChangeRequired`: Parola değişimi zorunluyken başka bir uç çağrılırsa çalışır (AuthProvider bağlanır). |
| `HealthInfo` | `GET /api/health` cevabı (backend `HealthResponse`). Üyeler: `HealthInfo({status, database, serverVersion, departmentCount, employeeCount, assetCategoryCount})`, `status`, `database`, `serverVersion`, `departmentCount`, `employeeCount`, `assetCategoryCount`, `isUp`. |
| `HealthRepository` | Sunucunun ve veritabanının cevap verip vermediğini sorar (docs/03 "Sunucunun uyanması"). Üyeler: `HealthRepository(_api)`. <br>`wakeTimeout`: Render ücretsiz planda uykudan uyanma 75,7 sn ölçüldü (2026-12-22); sınır 120 sn. <br>`fetchHealth({receiveTimeout})`: `GET /api/health` (veritabanına gider). Tokensız çağrılır. |
| `StartupStatus` (enum) | — |
| `StartupProvider` | Açılış kontrolü (docs/03 "Sunucunun uyanması" ve "Oturum ve token saklama"): 1. `GET /api/health` çağrılır. 2. `wakeNoticeAfter` (5 sn) içinde cevap yoksa durum `StartupStatus.waking` olur. 3. Üyeler: `StartupProvider({repository, isConfigured, restoreSession, wakeNoticeAfter, timeout})`, `wakeNoticeAfter`, `timeout`, `status`, `error`. <br>`restoreSession`: Saklı oturumu sınar; ağ veya sunucu hatasında AppException fırlatır. <br>`elapsedSeconds`: Kontrol başlayalı geçen saniye (uyanma ekranında gösterilir). <br>`check()`: Kontrolü başlatır; "Tekrar dene" de bunu çağırır. |
| `StartupScreen` | Açılış kontrolü (`/`): sunucu beklenir, saklı oturum sınanır (FR-06). Kontrol bitince router giriş ekranını veya ana sayfayı açar. |
| `StartupView` | Açılış ekranının görünümü (FR-67); durumu `StartupProvider`'dan okur. Kontrol bitince router hemen geçer, ekran güzel görünsün diye bekletilmez. |

## 7. Kabul kriterleri ve test planı

- **AC-04:** süresi dolmuş token ile işlem giriş ekranına döner. **AC-14:** internetsiz hata ve "Tekrar dene" görünür.

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/core/app_config_test.dart` | 4 | HTTPS adres her sürümde geçerli · HTTP yalnızca geliştirme sürümünde kabul edilir (NFR-06) · boş veya geçersiz adres ayarsız sayılır · sondaki / atılır |
| `test/core/app_exception_test.dart` | 10 | 400: validation, backend mesajı ve alan hataları · 401 giriş isteğinde: unauthorized, backend mesajı (oturum sonu değil) · 401 diğer isteklerde: sessionExpired, sabit mesaj · 403 parola değişimi zorunlu: mustChangePassword · 403 diğer: forbidden, sabit mesaj · 404: notFound, sabit mesaj · 409: conflict, backend mesajı · 5xx ve bilinmeyen kodlar: server, teknik ayrıntı yok · gövde okunamazsa yedek Türkçe mesaj kullanılır · network hatası sabit mesaj taşır |
| `test/services/api_client_test.dart` | 15 | adres /api ile birleşir, JSON cevap çözülmüş döner · isConnected: cevap gelmezse false, hata cevabı dahil cevap gelince true (FR-63) · korumalı isteğe Bearer token eklenir · giriş, kayıt ve sağlık isteklerine token eklenmez · token yoksa Authorization başlığı hiç eklenmez · giriş dışı 401: token silinir, onSessionExpired çağrılır (FR-07) · giriş isteğinde 401: token silinmez, oturum kapatılmaz · 403 token'ı silmez, forbidden döner · bağlantı hatası ve zaman aşımı network olur, token silinmez · 5xx server olur · varsayılan süreler 10/20 sn; istek başına cevap süresi verilebilir · çıkış isteğinde 401 oturum sonu sayılmaz (FR-08) · T08 eski token ile geç gelen 401 yeni oturumu kapatmaz (FR-07) · aynı anda gelen iki 401 oturumu bir kez kapatır (FR-07) · parola değişimi zorunlu 403: bildirilir, token silinmez (FR-04) |
| `test/models/health_info_test.dart` | 1 | canlı backend cevabı (2026-12-18) modele çevrilir |
| `test/repositories/health_repository_test.dart` | 2 | GET /api/health, tokensız ve 120 sn cevap süresiyle · beklenmeyen gövde server hatası olur |
| `test/providers/startup_provider_test.dart` | 7 | adres ayarlı değilse istek atılmaz: notConfigured (FR-67) · checking → waking → ready (FR-67) · hızlı cevapta beklemeden geçer, uyanma mesajı çıkmaz (FR-67) · süre dolunca network hatası (FR-67) · sunucu hatası error durumuna geçer; Tekrar dene yeni istek atar (FR-67) · sunucu hazır olmadan oturum sınanmaz (FR-06) · oturum sınanırken ağ hatası: error, Tekrar dene mümkün (FR-06) |
| `test/screens/startup/startup_screen_test.dart` | 4 | ilk 5 sn "bağlanılıyor", sonra "Sunucu uyanıyor" ve geçen saniye (FR-67) · 120 sn'de cevap yoksa hata ve "Tekrar dene" (FR-67) · T16 … dp, %130 yazı: dört durumda taşma yok (FR-67, NFR-05) · adres yoksa nasıl çalıştırılacağı anlatılır (FR-67) |

## 8. Öz denetim listesi

- [ ] Hata tablosundaki her satırın testi var mı?
- [ ] Giriş isteğine eski token ekleniyor mu? (Beklenen: hayır)
- [ ] 403 token siliyor mu? (Beklenen: hayır)
- [ ] Günlüğe token yazan satır var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Uyuyan sunucu hata sanılır | 5 sn sonra açıklama, 120 sn sınır; ölçülen uyanma 75,7 sn |
| `transformTimeout` gibi yeni Dio hata türü atlanır | `switch` bütün türleri kapsar; eksikse analiz uyarır |
| `Stopwatch` testin sahte saatini izlemez | Saniye zamanlayıcıyla sayılır |

## 10. Sonuç ve sapmalar

**Tarih:** 2026-12-22 · **Commit'ler:** `1b69edd`, `726c837`, `29d3135`

- Beklenen dosyaların hepsi yazıldı. `flutter analyze`: 0 sorun. `flutter test`: tüm proje 85 test, hepsi geçti.
- Testlerde gerçek sunucuya istek atılmadı; `test/fakes/` altındaki sahte bağlantı katmanı kullanıldı.
- Testlerle denenenler:
  - Token ekleme ve tokensız uçlar.
  - Girişte gelen 401 (token silinmez) ile diğer 401'ler (token silinir, `onSessionExpired` çağrılır) ayrımı.
  - 403'ün token'ı silmemesi.
  - Bağlantı hatası ve zaman aşımının `network` hatasına çevrilmesi.
  - 10/20 sn varsayılan süreler ve sağlık isteği için 120 sn.
  - 5 sn / 120 sn açılış kuralı (provider ve ekran testleri).
- Ek test dosyası: `health_repository_test.dart`.
- Yazarken düzeltilenler:
  - `flutter analyze` Dio'nun `transformTimeout` hata türünün atlandığını yakaladı. Artık o da `network` sayılıyor.
  - Ekran testinde geçen saniye `Stopwatch` ile ölçülüyordu. `Stopwatch` gerçek saati okuduğu için testin sahte saatinde
    "6 sn" görünmedi ve test kaldı. Sayaç, saniyede bir artan zamanlayıcıyla değiştirildi.
- **Emülatörde, bulut backend'iyle (2026-12-22 15:46):**
  - APK `flutter build apk --debug --dart-define-from-file=config/cloud.json` ile derlendi, `adb install` ile kuruldu.
  - Render uyuyordu.
  - Ekranda önce "Sunucuya bağlanılıyor..." çıktı, sonra "Sunucu uyanıyor, bu bir dakika kadar sürebilir" ile ilerleyen
    saniye (görüntüde 16 sn).
  - **76. saniyede** "Sunucu hazır" geldi: `neondb`, PostgreSQL `18.7 (70668ff2)`, 10 departman, 60 çalışan,
    7 cihaz kategorisi. Bu süre, `docs/03`'teki 75,7 sn ölçümüyle uyumlu.
  - Ekran görüntüleri: `docs/screenshots/adim5-sunucu-uyaniyor.png`, `adim5-sunucu-hazir.png`.
  - "Yeniden kontrol et"e basılınca uyanık sunucu 1 sn'den kısa sürede cevap verdi (ekranda "0 sn").
- Not: sürümün parantez içindeki kodu 2026-12-18'de `fc890652` idi, bugün `70668ff2`. Neon kendi tarafında güncellemiş;
  sürüm hâlâ 18.7.
- Henüz denenmeyenler:
  - Yerel backend (`config/local.json`, HTTP).
  - Release sürümünde HTTP'nin reddedilmesi. Yalnızca birim testi var.
  - Emülatörde 120 sn'lik hata ekranı.
  - Token'lı istekler. Bunlar Adım 6'da giriş ekranıyla denenecek.
