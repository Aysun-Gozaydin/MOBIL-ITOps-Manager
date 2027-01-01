# Prompt: Rol bazlı yetkilendirme

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Merkezi yetki dosyası, role göre menü, rota koruması, backend yetkisinin testi |
| Gereksinimler | FR-09 · AC-05 · R13 - R17 |
| Dokümanlar | [`docs/06`](../../06-authentication-authorization.md) yetki tablosu, [`docs/modules/dashboard.md`](../../modules/dashboard.md) |
| Mobil dosyalar | `lib/core/permissions.dart`, `app_menu.dart`, `app_router.dart`, `widgets/app_scaffold.dart` |
| Backend dosyaları | `SecurityConfig.java`, `PermissionMatrixIntegrationTest.java` |
| Commit'ler | `78890d9` (yetki testi), `2fdfe74` (yetki dosyası), `958b747` (menü ve rota), `7deee7b` (alt rotalar), `3baca88` (testin tamamlanması) |
| Günlük | Kayıt 4, 9, 17 |

Rollerin tek tek listesi: `roles/admin.md`, `roles/it-staff.md`, `roles/employee.md`.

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

Backend yetkisi `SecurityConfig`'te hazır. Mobilde `UserRole` (`ADMIN`, `IT_STAFF`, `EMPLOYEE`) var. Yetki üç aşamada kuruldu: tablonun backend'de denenmesi (Adım 4a), mobil yetki dosyası (Adım 5), menü ve rota koruması (Adım 7).

### Akış

- **Önce:** kullanıcı ve rol (`authentication.md`).
- **Üretir:** `permissions.dart`, role göre menü, rota koruması ve 59 satırlık backend yetki testi.
- **Sonra:** her modül (Adım 8 - 13) kendi `AppAction` değerini, alt rotasını ve düğme koşulunu buraya ekler.

## 2. Amaç

Her rol yalnızca kendi menüsünü ve işlemlerini görsün; adres elle yazılsa da yetkisiz sayfa açılmasın; istek elle gönderilse de backend reddetsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/06` | "Ekran ve işlem bazında yetki tablosu" |
| `docs/modules/dashboard.md` | Bölümlerin yetkisi, menü sırası |
| `docs/modules/auth.md` | `redirect` tablosu |
| `backend/.../config/SecurityConfig.java` | Uçların rol kuralları |

### Veri

Rol `users.role` alanındadır ve her istekte veritabanından okunur; token'da taşınmaz. "Kendi" kuralı şu alanlara bakar: cihazda açık `assignments.employee_id`, zimmette `employee_id`, talepte `support_tickets.requester_id`, yorumda yazan çalışan,
bildirimde `notifications.recipient_id`.

### API

Yetkisiz cevap: 403 ve `{"status": 403, "error": "Forbidden", "message": "Bu işlem için yetkiniz yok"}`. Sahiplik reddinde mesajı Service yazar. Uçların rol kuralları:

| Uçlar (`/api/v1`) | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| `GET /assets`, `POST`, `PUT /assets/{id}`, `PATCH …/status`, `GET …/timeline`, `GET …/assignments` | ✔ | ✔ | ✖ |
| `GET /assets/my`, `GET /assets/{id}` | ✔ | ✔ | Kendi |
| `POST /assets/{id}/locations` | ✔ | ✖ | ✖ |
| `GET`, `POST /assignments`, `POST …/return`, `POST …/transfer` | ✔ | ✔ | ✖ |
| `GET /assignments/my`, `GET /assignments/{id}` | ✔ | ✔ | Kendi |
| `POST /assignments/{id}/acknowledge` | Kendi | Kendi | Kendi |
| `GET /tickets`, `GET /tickets/{id}`, `POST …/comments` | ✔ | ✔ | Kendi |
| `POST /tickets` | ✔ | ✔ | ✔ (öncelik seçemez) |
| `DELETE /tickets/{id}/comments/{id}` | ✔ | Kendi yorumu | Kendi yorumu |
| `PATCH /tickets/{id}`, `…/assign`, `…/status` | ✔ | ✔ | ✖ |
| `/maintenance` (bütün istekler) | ✔ | ✔ | ✖ |
| `/notifications`, `…/unread-count`, `…/read`, `…/read-all`, `DELETE` | Kendi | Kendi | Kendi |
| `GET /reports/me` | ✔ | ✔ | ✔ |
| `GET /reports/overview`, `/inventory`, `/tickets`, `/maintenance` | ✔ | ✔ | ✖ |
| `GET /reports/costs` | ✔ | ✖ | ✖ |
| `GET /users`, `GET /users/{id}`, `GET /employees` | ✔ | ✔ | ✖ |
| `GET /employees/{id}` | ✔ | ✔ | Kendi |
| `POST /users`, `PATCH /users/{id}/status`, `…/role` | ✔ | ✖ | ✖ |
| `GET /asset-categories`, `GET /departments` | ✔ | ✔ | ✔ |
| `POST /asset-categories`, `PUT /asset-categories/{id}` | ✔ | ✔ | ✖ |
| `POST /departments`, `PUT /departments/{id}`, `PATCH /departments/{id}/status` | ✔ | ✖ | ✖ |
| `GET /audit-logs`, `/audit-logs/entity-types` | ✔ | ✖ | ✖ |

## 4. Kısıtlar

- Ekranda `role == ...` yazılmaz; `can()` kullanılır.
- `permissions.dart` Flutter'a bağımlı olmaz.
- Rol için ayrı menü listesi yazılmaz; tek liste yetkiye göre süzülür.
- Mobildeki kontrol güvenlik sayılmaz; son karar backend'indir.

### Roller ve yetkiler

| Bölüm | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Alt menü | Ana sayfa, Cihazlar, Talepler, Bildirimler, Diğer | Aynı | Ana sayfa, Cihazlarım, Taleplerim, Bildirimler, Diğer |
| "Diğer" | Zimmetler, Bakımlar, Raporlar, Kullanıcılar, Kategoriler, Departmanlar, Denetim kaydı, Profil, Ayarlar, Yardım, Hakkında | Departmanlar ve Denetim kaydı hariç aynı | Zimmetlerim, Profil, Ayarlar, Yardım, Hakkında |

### Güvenlik

- Yetkisiz bölüm menüde görünmez, adresi açılmaz ve isteği 403 alır: üç ayrı engel.
- Rol değişince backend yeni rolü hemen uygular; mobil menü uygulama yeniden açılınca değişir. Arada veri sızmaz, istek 403 alır.
- Son aktif `ADMIN` kapatılamaz ve rolü düşürülemez.

## 5. Adımlar ve onay noktaları

1. **Backend testi** (`PermissionMatrixIntegrationTest`): tablodaki her satır üç rolün token'ıyla çağrılır.

   | İşaret | Beklenen |
   |---|---|
   | Y (✔) | 401, 403 ve 405 değil; olmayan kayıtta 404 veya 400 normaldir |
   | N (✖) | 403 ve "Bu işlem için yetkiniz yok" |
   | K (Kendi) | Rol katmanından geçer; sahiplik modül testlerinde denenir |

   Her satırın gerçek bir Controller ucu olduğu da kontrol edilir.
2. **Yetki dosyası** (`permissions.dart`)
   - `AppAction`: `docs/06` tablosunun her satırı bir değerdir.
   - `allowedRoles(action)`: `switch` bütün değerleri kapsar; yeni işlem unutulursa kod derlenmez. Kümeler: `_everyone`, `_staff` (`ADMIN`, `IT_STAFF`), `_adminOnly`.
   - `can(role, action)`.
3. **Menü**
   - `AppSection` ve `requiredAction(section)`; `canOpen(role, section)`.
   - `bottomMenuFor(role)`: Ana sayfa, Cihazlar, Talepler, Bildirimler, Diğer. `moreMenuFor(role)`: kalan bölümler.
   - `app_menu.dart`: rota, ikon ve role göre ad ("Cihazlar" / "Cihazlarım", "Talepler" / "Taleplerim", "Zimmetler" / "Zimmetlerim").
4. **Rota koruması** (`redirectFor`, saf fonksiyon); satırlar sırayla denenir:

   | Oturum | İstenen adres | Sonuç |
   |---|---|---|
   | `unknown` | `/` dışında | `/` |
   | `signedOut` | `/login`, `/register` dışında | `/login` |
   | `signedIn`, parola zorunlu | `/change-password` dışında | `/change-password` |
   | `signedIn` | `/`, `/login`, `/register` | `/home` |
   | `signedIn` | `canOpen` veya `actionForPath` izin vermiyor | `/home` |
   | Tanımsız adres | | `/` üzerinden `/home` veya `/login` |

   Alt adres (`/maintenance/5`) bölümünün yetkisini alır; `/assetsx` o bölüm sayılmaz (`sectionOf`).
5. **Alt rotalar** (`actionForPath`): `/assets/new` → `assetCreate`, `/assets/{id}/edit` → `assetUpdate`, `/assets/{id}` → `assetView`. Her modül kendi alt rotasını ekler.

Tablo ile `SecurityConfig` farklıysa **DUR** ve sor; test beklentisi değiştirilerek geçirilmez.

### Ekran ve davranış

- 600 dp altında `NavigationBar`, üstünde `NavigationRail`; öğeler ve sıra aynıdır. Her sekme durumunu korur.
- Yetkisiz adreste hata sayfası değil ana sayfa açılır.
- Yetkisi olmayan düğme gizlenir; yetkisi olup kaydın durumu uygun olmayan işlemde nedeni yazılır ("Zimmetli cihazın durumu, iade alınınca değişir").

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar; testler `test/core/permissions_test.dart`, `app_menu_test.dart`, `app_router_test.dart`, `asset_routes_test.dart`, `test/screens/navigation_test.dart`.

### Kod

`AppAction`, `allowedRoles`, `can`, `actionForPath`, `AppSection`, `requiredAction`, `canOpen`, `tabSections`, `moreSections`, `bottomMenuFor`, `moreMenuFor` (`permissions.dart`); `AppSectionMenu.route`, `label`, `icon`, `sectionOf` (`app_menu.dart`); `redirectFor`, `createRouter`, `AppRoutes` (`app_router.dart`).

## 7. Kabul kriterleri ve test planı

| İster | Kanıt |
|---|---|
| R13 Yetkisiz erişim engellenir | `app_router_test`, `asset_routes_test` |
| R14, R16 Role göre menü ve işlem | `app_menu_test`; beklenen listeler testte elle yazılır, koddan üretilmez |
| R15 Yetki backend'de de var | `PermissionMatrixIntegrationTest`, `SecurityWebMvcTest` |
| R17 Tek yetki dosyası | `permissions_test`: her `AppAction` tabloda bir kez geçer |
| AC-05 | Emülatörde üç rolün menüsü |

## 8. Öz denetim listesi

- [ ] `docs/06` tablosu, `permissions.dart` ve backend testi aynı mı?
- [ ] `EMPLOYEE` adresi elle yazınca sayfa açılıyor mu? (Beklenen: hayır)
- [ ] Ekranlarda dağınık rol kontrolü var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| "Kendi" satırı rol testinde geçer, sahiplik denenmemiş kalır | `TicketIntegrationTest`, `AssignmentIntegrationTest`, `AssetIntegrationTest` dener |
| Yanlış yazılmış yol "izinli" görünür | `assertEndpointExists` |
| Seçim listesi uçları herkese açıktır | Yönetim ekranı yazma yetkisi ister (`categoryManage`, `departmentManage`) |

## 10. Sonuç ve sapmalar

- Adım 4a'da tablonun tamamı üç rolle geçti (2026-12-18). Adım 7'de 202 mobil test geçti ve üç rolün menüsü emülatörde görüldü.
- Adım 13'te `/asset-categories`, `/departments`, `/audit-logs`, `/employees` ve cihazın zimmet geçmişi satırları eklendi; test 59 satır oldu (`3baca88`).
- Giriş yapmamış kullanıcı için tanıtım yönlendirmesi Adım 8.5'te eklendi (`fac64f3`).
- Adım 7'de yetkisiz adrese emülatörde elle gidilemedi, çünkü menü bu bölümleri göstermez; otomatik testlidir.
