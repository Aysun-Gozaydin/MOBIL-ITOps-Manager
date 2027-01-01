# Prompt: Kimlik doğrulama ve oturum

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Giriş, kayıt başvurusu, açılışta oturum kontrolü, süre dolması, çıkış |
| Gereksinimler | FR-01 - FR-03, FR-06 - FR-08 · NFR-04, NFR-06 · AC-01 - AC-04 · R11, R12 |
| Modül dokümanı | [`docs/modules/auth.md`](../../modules/auth.md), [`docs/06`](../../06-authentication-authorization.md) |
| Mobil dosyalar | `lib/models/user.dart`, `repositories/auth_repository.dart`, `services/api_client.dart`, `providers/auth_provider.dart`, `register_provider.dart`, `startup_provider.dart`, `form_submit_provider.dart` |
| Backend dosyaları | `AuthController`, `AuthService`, `JwtService`, `JwtAuthenticationFilter` |
| Commit'ler | `d35466d`, `9fa0efa` (backend); `e7814a9`, `4658365`, `41b53e1` (mobil) |
| Günlük | Kayıt 7 |

Parola kuralları, güvenli saklama ve parola değişimi: [`credentials.md`](credentials.md). Rol ve rota yetkisi: [`authorization.md`](authorization.md). Ekranların görünümü: `screens/login-screen.md`, `register-screen.md`,
`startup-screen.md`.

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

<!-- ortak: security/module-context.md -->
### Kimlik uçları ve kim çağırabilir?

| Uç (`/api/v1`) | Token | Kim? | Başarılı cevap | Hatalar |
|---|---|---|---|---|
| `POST /auth/login` | Hayır | Herkes | 200 `LoginResponse` | 400, 401 |
| `POST /auth/register` | Hayır | Herkes | 202 `{"message": "…"}` | 400 |
| `GET /auth/me` | Evet | Üç rol, parola zorunluyken de | 200 `UserResponse` | 401 |
| `PUT /auth/me` | Evet | Üç rol, yalnızca kendi telefonu | 200 `UserResponse` | 400, 401 |
| `POST /auth/change-password` | Evet | Üç rol, parola zorunluyken de | 200 `LoginResponse`, yeni token | 400, 401 |
| `POST /auth/logout` | Evet | Üç rol, parola zorunluyken de | 204 | 401 |

Ayrıca `GET /api/health` ve `GET /api/health/live` tokensızdır; kullanıcı verisi döndürmez. Kimlik ekranlarında rol farkı yoktur. Hesabı yalnızca `ADMIN` onaylar, kapatır ve rolünü değiştirir.

### Kimliğin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `users` | `user_id`, `employee_id` (tekil: çalışan başına bir hesap), `password_hash`, `role` (`ADMIN`, `IT_STAFF`, `EMPLOYEE`), `account_status` (`PENDING`, `ACTIVE`, `DISABLED`), `must_change_password`, `failed_login_attempts`, `locked_until`, `last_login_at`, `approved_by_id`, `approved_at` |
| `employees` | Giriş adı olan `email` (tekil, küçük harf), `first_name`, `last_name`, `phone`, `job_title`, `department_id`, `is_active` |
| `audit_logs` | Başarılı ve başarısız girişler (`LOGIN_SUCCESS`, `LOGIN_FAILED`) |

- `ck_users_password_bcrypt`: BCrypt biçiminde olmayan değer yazılamaz. `trg_users_no_delete`: hesap silinemez.
- `fn_users_guard`: onay için başka bir aktif `ADMIN` gerekir; pasif çalışanın hesabı açılamaz. `fn_employees_deactivate`: çalışan pasife alınınca hesabı kapanır.

### Kimliğin API örnekleri

`POST /auth/login` ve `/auth/register` gövdesi `{"email": "ad.soyad@itops.local", "password": "…"}`; `POST /auth/change-password` gövdesi `{"currentPassword": "…", "newPassword": "…"}`. `LoginResponse`:

```json
{"accessToken": "…", "tokenType": "Bearer", "expiresInSeconds": 28800, "role": "EMPLOYEE", "mustChangePassword": false}
```

`GET /auth/me`:

```json
{"userId": 12, "employeeId": 34, "email": "ad.soyad@itops.local", "firstName": "Ad", "lastName": "Soyad", "phone": null, "jobTitle": "Uzman", "role": "EMPLOYEE",
 "accountStatus": "ACTIVE", "mustChangePassword": false, "lastLoginAt": "2026-12-25T06:30:00Z", "approvedById": 1, "approvedAt": "2026-12-01T09:00:00Z", "createdAt": "2026-12-01T08:00:00Z"}
```

| Durum | Mesaj |
|---|---|
| 401, girişte; yanlış parola, bilinmeyen e-posta, kilitli, onaysız veya kapalı hesap | "E-posta veya parola hatalı ya da hesap kullanıma açık değil" |
| 202, kayıtta; e-posta kurumda olsa da olmasa da | "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz." |
| 400, parola değişiminde | "Mevcut parola hatalı" |
| 403, parola değişimi zorunluyken başka uç | "Devam etmeden önce parolanızı değiştirmelisiniz" |

### Kimlik dosyaları

| Katman | Dosyalar |
|---|---|
| Mobil | `models/user.dart`, `services/token_storage.dart`, `services/api_client.dart`, `repositories/auth_repository.dart`, `providers/auth_provider.dart`, `startup_provider.dart`, `register_provider.dart`, `form_submit_provider.dart`, `core/validators.dart`, `core/permissions.dart`, `core/app_router.dart` |
| Ekran | `screens/auth/login_screen.dart`, `register_screen.dart`, `change_password_screen.dart` |
| Backend | `AuthController`, `AuthService`, `PasswordPolicy`, `JwtService`, `JwtAuthenticationFilter`, `AppUserDetailsService`, `SecurityConfig` |
<!-- /ortak -->

## 1. Rol ve bağlam

Flutter geliştiricisi olarak çalışıyorsun. Adım 5 bitti: tema, `ApiClient`, `TokenStorage`, `AppException`, `StartupProvider` hazır, 85 test geçiyor. Giriş ve korumalı ekran yok. Backend canlı ve auth uçları testli.

### Akış

- **Önce:** backend'in auth uçları ve 8 saatlik oturum (Adım 4a), bulut (Adım 4b), Flutter temeli (Adım 5).
- **Üretir:** giriş, kayıt, parola ekranları, `AuthProvider` ve korumalı rotalar.
- **Sonra:** role göre menü ve ana sayfa (Adım 7, `authorization.md`). Bütün modüller kullanıcıyı ve rolü `AuthProvider.user`'dan okur.

## 2. Amaç

Kullanıcının kim olduğu doğrulansın, oturum uygulama kapanınca da sürsün ve oturumu bitmiş kullanıcı nedenini görerek girişe dönsün.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/modules/auth.md` | Modeller, 12 iş kuralı, uçlar, mesajlar, T01 - T14 |
| `docs/03` | "Hataların ele alınması", "Oturum ve token saklama", 120 sn istisnası |
| `docs/06` | Giriş, kayıt ve çıkış akışı |
| `backend/.../controller/AuthController.java`, `service/AuthService.java`, `exception/GlobalExceptionHandler.java` | Alan adları ve mesajlar |

### Veri

- Giriş `users` ve `employees` tablolarını okur; `failed_login_attempts`, `locked_until` ve `last_login_at` alanlarını günceller, sonucu `audit_logs`'a yazar.
- Kayıt yalnızca `users`'a satır ekler: `role = EMPLOYEE`, `account_status = PENDING`. Çalışan kaydı önceden olmalıdır.

### API

Kullanılan uçlar: `/auth/login`, `/auth/register`, `/auth/me`, `/auth/logout`, `/health`. Örnek JSON ve mesajlar Ortak modül bağlamındadır. `LoginResponse`'tan yalnızca `accessToken` kullanılır.

## 4. Kısıtlar

- Yenileme anahtarı (refresh token) ve "Parolamı unuttum" yok.
- Uygulamada sahte veri yok; sahte sınıflar yalnızca `test/` altında.
- Ekranlar girişten ve çıkıştan sonra elle yönlendirme yapmaz; durum değişince router yönlendirir.
- Token, parola ve `Authorization` başlığı log'a, hata metnine ve ekrana yazılmaz.

### Roller ve yetkiler

- Kimlik ekranları üç rolde aynıdır; rol giriş cevabından değil `/auth/me`'den alınır.
- Kayıtla yalnızca `EMPLOYEE` hesabı açılır; rolü sonradan yalnızca `ADMIN` değiştirir (`PATCH /users/{x}/role` Y N N).
- Onay bekleyen ve kapalı hesap hiçbir rolde giriş yapamaz.

### Güvenlik

- Hatalı giriş ve kayıt cevabı, e-postanın kurumda kayıtlı olduğunu belli etmez; backend bilinmeyen e-postada da BCrypt karşılaştırması yaparak süreyi eşitler.
- Token üç yerde bulunmaz: log, hata metni, adres satırı. Çıkışta token'la birlikte çevrimdışı listeler de silinir.

## 5. Adımlar ve onay noktaları

Her parça kendi testiyle biter; `flutter analyze` ve `flutter test` temizse commit'lenir.

**Parça 1: model, repository, API istemcisi**

| Uç | `AuthRepository` | Cevap |
|---|---|---|
| `POST /v1/auth/login` | `login({email, password})` | 200; `accessToken` döner |
| `POST /v1/auth/register` | `register({email, password})` | 202; ekranda gösterilecek cümle döner |
| `GET /v1/auth/me` | `fetchMe()` | 200; `User` |
| `POST /v1/auth/logout` | `logout()` | 204 |

- `User`: `id` (JSON `userId`), `employeeId`, `email`, `firstName`, `lastName`, `phone?`, `jobTitle?`, `role`, `accountStatus`, `mustChangePassword`, `lastLoginAt?`; `fullName`. Rol ve parola zorunluluğu yalnızca `/auth/me`'den okunur.
- `AccountStatus`: `PENDING`, `ACTIVE`, `DISABLED`.
- E-posta kırpılır, parolaya dokunulmaz. Giriş ve kayıtta bekleme 120 sn (`wakeTimeout`), diğerlerinde 20 sn.
- `ApiClient`: `get`, `post`, `put`, `patch`, `delete`; `connectTimeout` 10 sn, `receiveTimeout` 20 sn. 401'de token yalnızca isteği gönderen token'la aynıysa silinir ve `onSessionExpired` çağrılır. Giriş ve çıkış isteğinin 401'i oturum sonu sayılmaz.

**Parça 2: oturum durumu** (`AuthProvider`)

| Öğe | Davranış |
|---|---|
| `AuthStatus` | `unknown` (açılış bitmedi), `signedOut`, `signedIn` |
| `restoreSession()` | Token yok veya okunamıyor → `signedOut` · `/auth/me` 200 → `signedIn` · 401 → token silinir, süre mesajı · ağ hatası → fırlatılır, **token silinmez** |
| `login()` | Token saklanır, `/auth/me` alınır. İkinci adım başarısızsa token silinir, yarım oturum kalmaz |
| `logout()` | Token hemen silinir; `/auth/logout` cevabı beklenmez, hatası yutulur. İnternetsiz de çalışır |
| `sessionMessage` | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." |
| `attachTo(ApiClient)` | İstemcinin iki geri çağrısına bağlanır |

- `StartupProvider.check()` (`StartupStatus`: `notConfigured`, `checking`, `waking`, `ready`, `error`; `elapsedSeconds`): `GET /health`; 5 sn'de cevap yoksa `waking`, en fazla 120 sn; sonra `restoreSession()`.
- `FormSubmitProvider`: `isSubmitting`, `isWaking` (5 sn sonra), `error`, `fieldError(alan)`, `submit`, `clearError`. Sürerken ikinci gönderimi yok sayar.

**Parça 3:** `go_router`, doğrulama kuralları, üç ekran.

**Backend kuralları (hazır, yalnızca doğrulanır)**

| Kural | Değer |
|---|---|
| Oturum süresi | 8 saat (`JWT_EXPIRATION`) |
| Kilit | 5 hatalı denemede 15 dakika |
| Hatalı giriş mesajı | Her nedende aynı: "E-posta veya parola hatalı ya da hesap kullanıma açık değil" |
| Kayıt | Yalnızca hesabı olmayan aktif çalışana `EMPLOYEE` ve `PENDING` hesap. Cevap her durumda 202 ve "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz." |

Doküman ile kod çelişirse **DUR** ve sor. Emülatörde her girişte **DUR**; parolayı kullanıcı yazar.

### Ekran ve davranış

| Ekran | Alanlar ve düğme | Davranış |
|---|---|---|
| Açılış `/` | Logo, durum metni | Sunucu 5 sn'de cevap vermezse uyanma mesajı; hata olursa "Tekrar dene" |
| Giriş `/login` | E-posta, parola, "Giriş yap" | Boş alan: "E-posta zorunludur", "Parola zorunludur". Hatalı girişte mesaj formun içinde, girilenler kalır |
| Kayıt `/register` | E-posta, parola, parola tekrarı | "Geçerli bir e-posta girin", "Parolalar eşleşmiyor". Başarıda backend'in cümlesi ve girişe dönüş |

Gönderirken düğme kilitlenir; 5 sn'yi geçerse "Sunucu uyanıyor, bu bir dakika kadar sürebilir" yazar. Formlar tablette en fazla 560 dp genişliktedir. Parola göster / gizle düğmesinin ekran okuyucu ipucu vardır.

## 6. Beklenen çıktı biçimi

Özet kutusundaki mobil dosyalar, üç ekran ve `test/` altındaki karşılıkları (`auth_repository_test`, `auth_provider_test`, `startup_provider_test`, `form_submit_provider_test`, `api_client_test`).

### Kod

Sınıflar: `User`, `AuthRepository`, `AuthProvider`, `AuthStatus`, `StartupProvider`, `StartupStatus`, `RegisterProvider`, `FormSubmitProvider`, `TokenStorage`. Ekranlar: `LoginScreen`, `RegisterScreen`, `ChangePasswordScreen`, `StartupScreen`.
Rotalar `AppRoutes` sabitleridir.

## 7. Kabul kriterleri ve test planı

| Gereksinim | Kriter | Test |
|---|---|---|
| FR-01 | AC-01 | T02 - T05, T11; backend `loginFailuresReturnSameGenericMessageForEveryReason`, `fifthWrongPasswordLocksFor15Minutes` |
| FR-02, FR-03 | AC-02 | T02, T12; backend `registerAnswerIsTheFr03SentenceInEveryCase` |
| FR-06 | AC-03 | T01, T06 |
| FR-07 | AC-04 | T06, T07, T08; backend `eightHourTokenExpiresAfterEightHours` |
| FR-08 | | T09 |

Emülatör: E1 - E5 (`docs/modules/auth.md`), üç rolle ve bulutla.

## 8. Öz denetim listesi

- [ ] Ağ hatasında token siliniyor mu? (Beklenen: hayır)
- [ ] Hatalı girişte "süre doldu" mesajı çıkıyor mu? (Beklenen: hayır)
- [ ] Geç gelen eski 401 yeni oturumu kapatıyor mu? (Beklenen: hayır; T08)
- [ ] Mesajlar backend ile birebir mi?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Kullanıcı giriş ekranında beklerken sunucu uyur | Giriş ve kayıtta 120 sn sınır ve uyanma mesajı |
| Güvenli depo bozulabilir | Okunamayan token silinir, giriş ekranı açılır |
| Gereksiz durum bildirimi router yığınını yeniden kurar | Oturumda bir şey değişmediyse bildirim gönderilmez |
| 5 hatalı deneme hesabı kilitler | Emülatörde hesap başına en fazla 1 - 2 hatalı deneme |

## 10. Sonuç ve sapmalar

- 146 test geçti (önce 85). E1 - E5 bulutta üç rolle denendi (2026-12-25).
- **Testin bulduğu hata:** parola değişince ekran kapanmıyordu; gereksiz bildirim kapanan ekranı geri getiriyordu.
- **Sapma:** `register_provider.dart` ve `form_widgets.dart` planda yoktu.
- Sonradan: `refreshUser`, `updatePhone`, `applyUser` Profil için (`2d7dc26`); `ApiClient.isConnected` çevrimdışı liste için (`28d0430`).
- Kayıt, yönetici onayı ve ilk giriş 2026-12-31'de bulutta baştan sona denendi (`docs/screenshots/final-kayit-*.png`).
- **Denenmeyen:** 8 saatin gerçekten dolması; yalnızca testlidir.
