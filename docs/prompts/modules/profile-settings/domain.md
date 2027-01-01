# Prompt: Profil ve ayarlar · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Oturumdaki kullanıcı ve çalışan modeli, telefon kuralı |
| Gereksinimler | FR-53, FR-54 |
| Dokümanlar | [`docs/modules/profile-settings.md`](../../../modules/profile-settings.md) |
| Dosyalar | `lib/models/user.dart`, `lib/models/employee.dart`, `lib/core/validators.dart` |
| Commit'ler | `e7814a9`, `41b53e1`, `fd22aed`, `50ddb37`, `2d7dc26`, `dd2b5b8` |
| Günlük | Kayıt 7, 15 |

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

<!-- ortak: docs/modules/profile-settings.md#Veri modelleri -->
### Veri modelleri

**`User`** (hazır, backend `UserResponse`). Bugün okunmayan `createdAt` (hesabın açıldığı zaman) eklenir.

| Alan | Ekranda | Değişir mi? |
|---|---|---|
| `firstName`, `lastName`, `email`, `jobTitle`?, `role` | Evet | Hayır |
| `phone`? | Evet | **Evet, tek alan** |
| `lastLoginAt`?, `createdAt` | Evet | Hayır |
| `userId`, `employeeId`, `accountStatus`, `mustChangePassword` | Hayır | Hayır |

**Birim** `UserResponse`'ta yoktur. `GET /employees/{employeeId}` cevabındaki `departmentName` okunur (`EmployeeOption`, hazır model).

**`ThemeMode`** (Flutter'ın kendi türü): `light`, `dark`, `system`. Telefonda `theme_mode` anahtarıyla aynı adlarla saklanır (`shared_preferences`).
Kişiye değil telefona aittir: çıkışta silinmez, telefondaki bütün hesaplarda geçerlidir.
<!-- /ortak -->

<!-- ortak: docs/modules/profile-settings.md#İş kuralları -->
### İş kuralları

1. `PUT /auth/me` yalnızca `phone` okur. **Alan gönderilmezse backend telefonu siler**; mobil alanı her istekte açıkça gönderir.
2. Boş veya yalnızca boşluk olan değer telefonu siler. Baştaki ve sondaki boşluğu mobil atar.
3. Backend telefonun **biçimini** kontrol etmez, yalnızca uzunluğunu. Biçim kuralı mobildedir; kayıtlı eski değer kurala uymasa da gösterilir.
4. Cevaptaki kullanıcı oturumdaki kullanıcının yerine geçer; başlık, "Diğer" ve ana sayfa aynı nesneyi okur.
5. Oturum değişince yönlendirici sayfaları yeniden değerlendirir (`auth.md`'deki parola ekranı sorunu). Bu yüzden **önce panel kapanır, sonra**
   oturumdaki kullanıcı güncellenir; yoksa kapanan panel geri gelebilir.
6. Tema değişince açık ekran, kaydırma konumu ve formda yazılanlar kaybolmaz; yönlendirici tema seçimini dinlemez.
7. Hatalı mevcut parola hesabı kilitlemez: kilit yalnızca girişteki denemeleri sayar.

**Bilinen kısıtlar**

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Profil cevabında birim yok | İkinci uçtan alınır, kendi hata durumu vardır |
| 2 | Telefon alanı gönderilmezse silinir | Her istekte gönderilir (iş kuralı 1) |
| 3 | Telefon biçimi denetlenmez | Mobil kuralı |
| 4 | Telefon ve parola değişikliği denetim kaydına yazılmaz | Yok; `06` "Bilinen eksik"e telefon eklenir |
<!-- /ortak -->

## 1. Rol ve bağlam

Modül yeni tablo veya büyük model getirmez; oturumun `User` nesnesini ve `Employee` içindeki birim adını kullanır.

### Akış

- **Önce:** `UserRole`, `AccountStatus` (Adım 5, 6).
- **Üretir:** telefon doğrulaması ve profil için okunan alanlar.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Profilde görünen her bilgi oturumdaki kayıtla aynı olsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/profile-settings.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `User` = `users` ve `employees`; `Employee.departmentName` = `departments.name`.
- Tema `ThemeMode` değeridir, modeli yoktur.

### API

- `GET /auth/me`, `PUT /auth/me` → `User`; `GET /employees/{id}` → `Employee`.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.

### Roller ve yetkiler

- Alanlar üç rolde aynıdır; kişi yalnızca kendisini okur.

### Güvenlik

- Modelde parola veya özeti yoktur.

## 5. Adımlar ve onay noktaları

1. `User` alanlarının profil için gözden geçirilmesi.
2. `Validators.phone`: en fazla 30 karakter, izinli karakterler, en az 7 rakam.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Geçerli bir sayı girin" · "Geçersiz IP adresi" · "Geçersiz MAC adresi" · "Garanti başlangıç ve bitiş tarihi birlikte girilmeli veya ikisi de boş bırakılmalı" · "Garanti bitiş tarihi başlangıç tarihinden önce olamaz" · "E-posta zorunludur" · "Geçerli bir e-posta girin" · "Geçerli bir telefon numarası girin" · "Parola en az {…} karakter olmalıdır" · "Parola çok uzun" · "Parola yalnızca boşluktan oluşamaz" · "Parolalar eşleşmiyor"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `User` | Kullanıcı hesabı (backend `UserResponse`): oturumdaki kişi (`GET /auth/me`) ve yönetim ekranları (`GET /users`). Üyeler: `User({id, employeeId, email, firstName, lastName, role, accountStatus, mustChangePassword, createdAt, phone, jobTitle, lastLoginAt, approvedAt, approvedById})`, `id`, `employeeId`, `email`, `firstName`, `lastName`, `phone`, `jobTitle`, `role`, `accountStatus`, `lastLoginAt`, `approvedById`, `fullName`. <br>`mustChangePassword`: Doğruysa kullanıcı parolasını değiştirmeden başka ekrana geçemez (FR-04). <br>`createdAt`: Hesabın açıldığı zaman. <br>`approvedAt`: Hiç onaylanmadıysa null; kapalı hesapta "reddedildi" anlamına gelir (FR-49). <br>`withMustChangePassword(value)`: Yalnızca parola zorunluluğu değişmiş kopya. |
| `EmployeeOption` | Çalışan kaydı: `GET /employees` (FR-24, FR-27, FR-48, FR-52, FR-53). E-posta ve telefon kullanıcı cevabında da vardır, burada okunmaz. Üyeler: `EmployeeOption({id, firstName, lastName, departmentName, departmentId, isActive, jobTitle})`, `id`, `firstName`, `lastName`, `departmentName`, `departmentId`, `jobTitle`, `fullName`. <br>`isActive`: Pasif çalışanın hesabı açılamaz (FR-51). |
| `Validators` | Form kuralları (docs/modules/ altındaki "Hata yönetimi ve validasyon" bölümleri). Kural sağlanıyorsa null, sağlanmıyorsa alanın altında gösterilecek mesaj döner (NFR-03). Üyeler: `passwordMinLength`, `required(value, message)`, `maxLength(value, max, message)`, `invalidNumber`, `positiveInteger(value, message)`, `macAddress(value)`, `email(value)`, `repeatedPassword(value, password)`. <br>`passwordMaxBytes`: BCrypt'in üst sınırı; backend de karakter değil bayt sayar (`PasswordPolicy`). <br>`parseNumber(value)`: Ondalık ayırıcı virgül veya nokta olabilir. Sayı değilse null. <br>`decimal(value, {min, minMessage, integerDigits, fractionDigits, digitsMessage})`: Yazılan basamaklar sayılır: binlik ayırıcı sanılan "12.500" 12,5 olarak kaydedilmez, reddedilir. <br>`ipAddress(value)`: Backend'in deseni "abc" gibi değerleri de geçirir, veritabanı sonra reddeder; burada gerçek bir IPv4 veya IPv6 adresi istenir. <br>`warranty(start, end)`: Garanti tarihleri birlikte girilir; bitiş başlangıçtan önce olamaz. <br>`phone(value)`: Boş bırakılabilir. Backend yalnızca uzunluğa bakar; biçim kuralı mobildedir (FR-53). <br>`newPassword(value)`: Yeni belirlenen parola (kayıt ve parola değiştirme). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/user_test.dart` | 5 | T01 tam cevap modele çevrilir (FR-06) · T01 boş olabilen alanlar null gelebilir (FR-06) · T01 onay alanları dolu veya boş gelebilir (FR-48, FR-49) · T01 bilinmeyen rol hata verir · withMustChangePassword yalnızca o alanı değiştirir (FR-04) |
| `test/core/validators_test.dart` | 4 | T11 e-posta kuralları (FR-02) · T11 yeni parola kuralları backend ile aynı (FR-02, FR-05) · T11 parola tekrarı (FR-02, FR-05) · T15 telefon kuralı (FR-53, NFR-03) |

## 8. Öz denetim listesi

- [ ] Boş telefon geçerli mi? (Beklenen: evet, telefonu siler)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Telefon kuralı backend'den sıkıdır | Backend yalnızca uzunluğa bakar; fark dokümanda yazılıdır |

## 10. Sonuç ve sapmalar

- `User` Adım 6'da yazıldı, Adım 11 ve 13'te alan eklendi (`approvedAt`, `approvedById`).
