# Prompt: Profil ve ayarlar · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/auth/me`, çalışan ucu ve telefondaki tercihler |
| Gereksinimler | FR-08, FR-53, FR-54, FR-68 |
| Dokümanlar | [`docs/modules/profile-settings.md`](../../../modules/profile-settings.md) |
| Dosyalar | `lib/repositories/auth_repository.dart`, `lib/repositories/employee_repository.dart`, `lib/services/settings_storage.dart` |
| Commit'ler | `e7814a9`, `fac64f3`, `50ddb37`, `e1d68ac`, `2d7dc26`, `6b25196`, `8d13ce3` |
| Günlük | Kayıt 15; tercih deposu Kayıt 12 |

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

## Ortak modül bağlamı

<!-- ortak: modules/profile-settings/module-context.md -->
### Profilin verisi

- Kişi bilgisi `users` ve `employees` tablolarındadır: `first_name`, `last_name`, `email`, `phone`? (30), `job_title`?, `role`, `last_login_at`?, `created_at`. Kullanıcı yalnızca `employees.phone` alanını değiştirir.
- Birim adı `departments.name` alanındadır ve ayrı istekle gelir.
- Tema ve tanıtımın görüldüğü bilgisi veritabanında değil telefondadır (`shared_preferences`: `theme_mode`, `intro_seen`).

### Profilin API örnekleri

`GET /auth/me` ve `PUT /auth/me` cevabı:

```json
{"userId": 5, "employeeId": 34, "firstName": "Ad", "lastName": "Soyad", "email": "ad.soyad@itops.local", "phone": "0532 000 00 00", "jobTitle": "Uzman",
 "role": "EMPLOYEE", "accountStatus": "ACTIVE", "mustChangePassword": false, "lastLoginAt": "2026-12-28T08:00:00Z", "createdAt": "2026-12-01T08:00:00Z"}
```

`PUT /auth/me` gövdesi tek alandır ve **her zaman** gönderilir; `null` telefonu siler:

```json
{"phone": "0532 000 00 00"}
```

Birim için `GET /employees/{employeeId}` cevabından yalnızca `departmentName` okunur. Hata örneği: 400 ve `fieldErrors` içinde "Telefon en fazla 30 karakter".

### Profil ve ayarlar modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/user.dart`, `lib/models/employee.dart` |
| Repository ve servis | `lib/repositories/auth_repository.dart`, `lib/repositories/employee_repository.dart`, `lib/services/settings_storage.dart` |
| Provider | `lib/providers/profile_provider.dart`, `lib/providers/settings_provider.dart`, `lib/providers/auth_provider.dart` |
| Ekran | `lib/screens/profile/profile_screen.dart`, `lib/screens/profile/widgets/phone_sheet.dart`, `lib/screens/settings/settings_screen.dart` |
| Backend | `AuthController`, `AuthService`, `EmployeeController` |
<!-- /ortak -->

<!-- ortak: docs/modules/profile-settings.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/auth/me` | yok | 200, kullanıcı | 401 |
| `PUT /api/v1/auth/me` | `phone` | 200, güncel kullanıcı | 400, 401 |
| `GET /api/v1/employees/{id}` | yok | 200, çalışan | 401, 403 (`EMPLOYEE`, başkası), 404 |
| `POST /api/v1/auth/change-password`, `POST /api/v1/auth/logout` | `auth.md` | 200 (yeni token), 204 | `auth.md` |

Tema, Yardım, Tanıtım ve Hakkında istek göndermez.
<!-- /ortak -->

<!-- ortak: docs/modules/profile-settings.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Telefon `phone` | | En fazla 30 karakter | "Telefon en fazla 30 karakter" (backend ile aynı) |
| | | Rakam, boşluk, `+`, `-`, `(`, `)`; en az 7 rakam | "Geçerli bir telefon numarası girin" |

| Kod | Kullanıcının gördüğü | Gösterim |
|---|---|---|
| 400, `fieldErrors` dolu | Backend'in alan mesajı | Alanın altında |
| 400, parola | "Mevcut parola hatalı" | SnackBar (hazır) |
| 401 | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| Ağ hatası, 5xx | Ortak mesajlar | Panel açık, yazılan korunur; mesaj panelin içinde görünür |
<!-- /ortak -->

## 1. Rol ve bağlam

Sunucudaki bilgi repository'den, telefondaki tercih `SettingsStorage`'dan gelir; ikisi karışmaz.

### Akış

- **Önce:** `AuthRepository` (Adım 6), `SettingsStorage` (Adım 8.5).
- **Üretir:** `updatePhone`, `fetchById` ve tema kaydı.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Telefon güvenle güncellensin; tema internetsiz okunabilsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/profile-settings.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- Sunucuda yalnızca `employees.phone`; telefonda `theme_mode` ve `intro_seen`.

### API

- `PUT /auth/me` gövdesinde `phone` her zaman bulunur.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.

### Roller ve yetkiler

- Uçlar üç role açıktır ve yalnızca kendi kaydı içindir.

### Güvenlik

- Token bu depoya yazılmaz; yeri `flutter_secure_storage`'dır.

## 5. Adımlar ve onay noktaları

1. `updatePhone`.
2. `fetchById` ve 403.
3. Tema anahtarının yazılması ve okunması.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AuthRepository` | Kimlik doğrulama uçları (`/api/v1/auth`, docs/modules/auth.md). Yalnızca isteği atar ve cevabı çevirir; token'ı saklamak AuthProvider'ın işidir. Üyeler: `AuthRepository(_api)`. <br>`wakeTimeout`: Giriş ekranında beklerken sunucu uyumuş olabilir (docs/03 "Sunucunun uyanması", istisna). <br>`login({email, password})`: Giriş yapar, token'ı döner (FR-01). <br>`register({email, password})`: Kayıt başvurusu yapar, ekranda gösterilecek backend cümlesini döner (FR-02, FR-03). <br>`fetchMe()`: Token'ın sahibini döner (FR-06). <br>`updatePhone(phone)`: Kendi telefonunu değiştirir, güncel kullanıcıyı döner (FR-53). Boş metin telefonu siler. Alan her zaman gönderilir: hiç yazılmazsa backend yine siler. <br>`changePassword({currentPassword, newPassword})`: Parolayı değiştirir (FR-04, FR-05). Sunucu önceki token'ları artık reddeder; oturumun süreceği yeni token'ı döner (docs/06 "Oturum yönetimi"). <br>`logout()`: Sunucuya çıkışı bildirir. Sunucu token'ı iptal etmez (docs/06 "Bilinen sınır"). |
| `EmployeeRepository` | Çalışan uçları (`/api/v1/employees`). EMPLOYEE yalnızca kendi kaydını okuyabilir. Üyeler: `EmployeeRepository(_api)`. <br>`fetchActive()`: Zimmet formundaki seçim listesi: yalnızca aktif çalışanlar, soyadı sırasıyla (FR-24, FR-27). <br>`countActiveByDepartment()`: Departman numarası → aktif çalışan sayısı. Departman cevabında sayı yoktur (FR-57, FR-59). <br>`fetchById(id)`: Tek çalışan; Profil'de birim adı için (FR-53). |
| `PrefsSettingsStorage` | Üyeler: `readIntroSeen()`, `writeIntroSeen()`, `readThemeMode()`, `writeThemeMode(name)`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/auth_repository_test.dart` | 7 | T02 giriş: e-posta kırpılır, parolaya dokunulmaz, 120 sn (FR-01) · T02 kayıt: backend cümlesi döner, 120 sn (FR-02, FR-03) · T02 me: kullanıcı modele çevrilir, 20 sn (FR-06) · T14 telefon: alan her istekte vardır, boşluk atılır, güncel kullanıcı döner (FR-53) · T02 parola değiştirme, yeni token döner (FR-05) · T02 çıkış (FR-08) · beklenmeyen cevap biçimi server hatası olur (NFR-04) |
| `test/repositories/employee_repository_test.dart` | 1 | T14 tek çalışan: birim adı okunur (FR-53) |

## 8. Öz denetim listesi

- [ ] `phone` `null` iken anahtar gövdede kalıyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Alan gönderilmezse backend telefonu siler | Gövde testte birebir karşılaştırılır |

## 10. Sonuç ve sapmalar

- Adım 11'de yazıldı; telefon bulutta değiştirilip eski haline döndürüldü (E6).
