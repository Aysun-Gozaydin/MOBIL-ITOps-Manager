# Prompt: Parola ve gizli bilgiler

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Parola kuralları, parola değiştirme, token'ın güvenli saklanması, parola değişince token iptali, sunucu sırları |
| Gereksinimler | FR-04, FR-05 · NFR-06 · R10, R12 |
| Dokümanlar | [`docs/06`](../../06-authentication-authorization.md) "Oturum yönetimi", "Güvenlik kuralları"; [`docs/modules/auth.md`](../../modules/auth.md) |
| Mobil dosyalar | `lib/services/token_storage.dart`, `core/validators.dart`, `providers/auth_provider.dart` |
| Backend dosyaları | `PasswordPolicy`, `JwtService`, `AppUserDetailsService`, `AuthService.changePassword` |
| Commit'ler | `726c837` (token deposu), `41b53e1` (parola ekranı), `ea1796f`, `8d13ce3` (token iptali) |
| Günlük | Kayıt 7, 18.5 |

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

Giriş ve oturum çalışıyor ([`authentication.md`](authentication.md)). Parola iptali bağımsız denetimin 5. bulgusuyla eklendi: parola değişse de önceki token'lar süresi dolana kadar geçerli kalıyordu.

### Akış

- **Önce:** giriş ve oturum (Adım 6); iptal için 8 saatlik JWT.
- **Üretir:** parola ekranının kuralları, güvenli token deposu, parola değişiminde token iptali.
- **Sonra:** Profil'den parola değiştirme (Adım 11). Yönetici hesap açarken geçici parola verir; kullanıcı ilk girişte değiştirir (Adım 13).

## 2. Amaç

Parola hiçbir yerde açık durmasın; token telefonda şifreli saklansın; parola değişince eski oturumların hepsi kapansın, değişikliği yapan telefon açık kalsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/modules/auth.md` | İş kuralları 5, 6, 7, 11, 12; parola mesajları |
| `docs/06` | "Parola değişimi eski token'ı nasıl geçersiz kılar?" |
| `docs/reviews/2026-12-30-bagimsiz-denetim.md` | Bulgu 5 |
| `backend/.../service/PasswordPolicy.java`, `security/JwtService.java` | Sınırlar, token içeriği |

### Veri

- `users.password_hash` 60 karakterlik BCrypt özetidir (`$2a$10$…`); parola değişince `must_change_password` kapanır. Token iptali için kolon veya tablo yoktur.
- Telefonda tek gizli kayıt `access_token`'dır.

### API

`POST /auth/change-password` 200 ve `LoginResponse` döner; `accessToken` yeni token'dır. Yanlış mevcut parola 400 "Mevcut parola hatalı". Token'ın içeriği: `sub` (kullanıcı numarası), `iat`, `exp`, `pwf`.

## 4. Kısıtlar

- Parola saklanmaz, log'a yazılmaz; form kapanınca alanlar bellekten atılır.
- Veritabanına yeni kolon ve tablo eklenmez.
- Sırlar yalnızca ortam değişkenindedir: `JWT_SECRET`, `DB_PASSWORD`. Repoya, dokümana ve ekran görüntüsüne girmez.
- Backend değişikliğinde önce test yazılır ve kırmızı olduğu görülür.

### Roller ve yetkiler

- Üç rol de yalnızca **kendi** parolasını değiştirir; kimin parolası olduğu istekten değil token'dan anlaşılır.
- `ADMIN` başkasının parolasını göremez ve değiştiremez; yalnızca yeni hesapta geçici parola belirler (`POST /users` Y N N).

### Güvenlik

Parolanın yolu: telefonda form alanı → HTTPS → `PasswordPolicy` → BCrypt → `users.password_hash`. Hiçbir adımda log'a yazılmaz. Parolanın çalındığından şüphelenen kullanıcı parolasını değiştirerek bütün oturumlarını kapatır.

## 5. Adımlar ve onay noktaları

1. **Güvenli saklama:** `TokenStorage` arayüzü (`read`, `write`, `delete`) ve `SecureTokenStorage` (`flutter_secure_storage`, anahtar `access_token`, Android Keystore). Rol ve kullanıcı bilgisi token'la birlikte saklanmaz.
2. **Parola kuralları** (`Validators`, backend ile aynı)

   | Kural | Mesaj |
   |---|---|
   | En az 8 karakter | "Parola en az 8 karakter olmalıdır" |
   | En fazla 72 **bayt** (Türkçe harf 2 bayt) | "Parola çok uzun" |
   | Yalnızca boşluk olamaz | "Parola yalnızca boşluktan oluşamaz" |
   | Eskisinden farklı | "Yeni parola mevcut parolayla aynı olamaz" |
   | Tekrarı aynı | "Parolalar eşleşmiyor" |
   | Mevcut parola yanlış (backend, 400) | "Mevcut parola hatalı" |

3. **Zorunlu değişim (FR-04):** geçici parolayla açılan hesapta backend yalnızca `/auth/me`, `/auth/change-password` ve `/auth/logout`'a izin verir; diğerleri 403 "Devam etmeden önce parolanızı değiştirmelisiniz". `ApiClient`
   `onPasswordChangeRequired` çağırır, token silinmez.
4. **Token iptali, backend:** `JwtService.generateToken(userId, passwordHash)` token'a `pwf` alanını yazar: BCrypt özetinin JWT anahtarıyla alınmış HMAC-SHA256 değeri. Her istekte `matchesPassword` güncel özetle karşılaştırır; tutmazsa 401.
   `pwf`'si olmayan token da reddedilir. `POST /auth/change-password` 200 ve yeni token döner.
5. **Token iptali, mobil:** `AuthProvider.changePassword` gelen token'ı saklar, oturum sürer. Bu sırada çıkış yapıldıysa token saklanmaz; saklanamazsa giriş ekranına dönülür.

Davranış `docs/06` ile çelişirse **DUR** ve sor.

### Ekran ve davranış

`/change-password` iki kipte açılır: zorunlu (geri yok, yalnızca çıkış) ve isteğe bağlı (Profil'den, geri var). Alanlar: mevcut parola, yeni parola, tekrar. Hata alanın altında, "Mevcut parola hatalı" kısa mesajda görünür. Başarıda zorunlu kipte
ana sayfa açılır; isteğe bağlı kipte önceki ekrana dönülür ve "Parolanız değiştirildi" yazar. Form tablette en fazla 560 dp'dir.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar; testler `JwtServiceTest`, `AuthServiceTest`, `AuthIntegrationTest`, `auth_provider_test.dart`, `auth_repository_test.dart`, `validators_test.dart`.

### Kod

Mobil: `TokenStorage`, `SecureTokenStorage`, `Validators`, `AuthProvider.changePassword`, `ChangePasswordScreen`. Backend: `PasswordPolicy`, `JwtService.generateToken`, `matchesPassword`, `AppUserDetailsService.loadUserByToken`.

## 7. Kabul kriterleri ve test planı

| Kriter | Test |
|---|---|
| Kurallar backend ile aynı | T11; `registerRejectsTooShortOrTooLongPassword` |
| Zorunlu değişim | T10, T13; `mustChangePasswordTokenOnlyWorksForMeChangePasswordAndLogout` |
| Eski token'ların hepsi 401 alır | `changingPasswordRejectsEveryTokenIssuedBefore` |
| Başarısız değişimde token geçerli kalır | `failedPasswordChangeKeepsTokenValid` |
| Parola SQL ile değişse de iptal çalışır | `passwordChangedDirectlyInDatabaseRejectsOldTokens` |
| Özet token'da okunmaz | `passwordHashIsNotWrittenIntoToken` |
| Telefon oturumu sürdürür | "parola değişince yeni token saklanır", "parola değişirken çıkış yapıldıysa gelen token saklanmaz" |
| Veritabanı düz parolayı reddeder | `databaseRejectsPlainTextPassword` |

## 8. Öz denetim listesi

- [ ] Parola veya token log'a, dosyaya ya da görüntüye girdi mi? (Beklenen: hayır)
- [ ] Parolayı değiştiren telefon yeniden giriş istiyor mu? (Beklenen: hayır)
- [ ] Başka telefondaki oturum kapanıyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Kural canlıya alınınca açık oturumlar kapanır | Bir kez olur; kullanıcı yeniden girer |
| Cevap yolda kaybolur | Sonraki istek 401 alır, yeni parolayla girilir |
| Çıkışta sunucu token'ı iptal etmez | Bilinen sınır (`docs/06`); parola değişimi bütün oturumları kapatır |

## 10. Sonuç ve sapmalar

- Adım 6'da parola ekranı iki kipiyle yazıldı; başarılı değişim o gün bulutta denenmedi.
- Token iptali 2026-12-31'de eklendi. Canlıda eski token 401, yeni token 200 aldı; 252 backend testi geçti.
- Örnek hesapların teslim öncesi toplu parola değişimi bu dosyanın kapsamında değildir; `release/final-release.md` Parça 10'dadır.
