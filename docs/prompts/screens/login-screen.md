# Prompt: Ekran 1 · Giriş

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/login`, `LoginScreen` |
| Roller | Girişsiz; üç rol de buradan girer |
| Gereksinimler | FR-01, FR-03, FR-06, FR-07 · AC-01, AC-03 · NFR-03, NFR-04 · R12, R23 |
| Dokümanlar | [`docs/modules/auth.md`](../../modules/auth.md) |
| Dosyalar | `lib/screens/auth/login_screen.dart`, `lib/screens/auth/widgets/auth_layout.dart`, `lib/screens/auth/widgets/email_field.dart`, `lib/widgets/form_widgets.dart`, `lib/widgets/password_field.dart` |
| Commit'ler | `41b53e1`, `9c3bd35`, `f4b3e83`, `dd2b5b8`, `852d694` |
| Günlük | Kayıt 7; yeni görünüm Kayıt 12 |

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

<!-- ortak: docs/modules/auth.md#1. Giriş -->
### 1. Giriş (`/login`)

- Alanlar: e-posta, parola (göster/gizle). Düğme: "Giriş yap". Bağlantı: "Hesabım yok, kayıt ol".
- Oturum süresi dolduğu için gelindiyse üstte bilgi kutusu: "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın."
- Hatalı girişte backend'in mesajı formun içinde görünür: "E-posta veya parola hatalı ya da hesap kullanıma açık değil".
  E-posta alanı korunur, parola alanı temizlenir.
<!-- /ortak -->

<!-- ortak: docs/modules/auth.md#Ekran durumları -->
### Ekran durumları

| Durum | Bu modüldeki karşılığı |
|---|---|
| Loading | Açılışta gösterge; formda düğme kilitli ve içinde küçük gösterge |
| Error | Açılışta hata ekranı ve "Tekrar dene"; formda alan altı veya form mesajı |
| Empty | **Bu modülde yok:** liste ekranı bulunmuyor. İlk kez Adım 8'deki cihaz listesinde görülecek |

Bütün ekranlar 360 ve 800 dp'de taşmadan çalışır, form genişliği en fazla 560 dp'dir (NFR-05).
<!-- /ortak -->

<!-- ortak: docs/modules/auth.md#Yetkilendirme -->
### Yetkilendirme

Giriş ve kayıt herkese açıktır, diğerleri oturum ister. Bu modülde rol farkı yoktur; üç rol de aynı ekranları kullanır.
Parola değişimi zorunluyken backend yalnızca `/me`, `/change-password` ve `/logout` uçlarına izin verir, diğerleri 403 döner.

`go_router` bu adımda eklenir. Tek `redirect` fonksiyonu sırayla bakar (R13):

| Oturum | İstenen adres | Sonuç |
|---|---|---|
| `unknown` | `/` dışındaki her yer | `/` |
| `signedOut` | `/login` ve `/register` dışında | `/login` |
| `signedIn`, parola zorunlu | `/change-password` dışında | `/change-password` |
| `signedIn` | `/`, `/login`, `/register` | `/home` |

`can()` ile rol kontrolü bu fonksiyona Adım 7'de eklenir.
<!-- /ortak -->

<!-- ortak: docs/modules/auth.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

**Göndermeden önce mobilde kontrol edilenler** (hata alanın altında, NFR-03)

| Alan | Kural | Mesaj |
|---|---|---|
| E-posta | Boş olamaz | "E-posta zorunludur" |
| E-posta (kayıt) | Biçim | "Geçerli bir e-posta girin" |
| Parola (giriş), mevcut parola | Boş olamaz | "Parola zorunludur" / "Mevcut parola zorunludur" |
| Yeni parola (kayıt ve değiştirme) | En az 8 karakter | "Parola en az 8 karakter olmalıdır" |
| | En fazla 72 bayt | "Parola çok uzun" |
| | Yalnızca boşluk olamaz | "Parola yalnızca boşluktan oluşamaz" |
| Yeni parola (değiştirme) | Eskisinden farklı | "Yeni parola mevcut parolayla aynı olamaz" |
| Parola tekrarı | Aynı olmalı | "Parolalar eşleşmiyor" |

Giriş ekranında uzunluk kontrolü yapılmaz; doğru olup olmadığına backend karar verir. E-postanın başındaki ve sonundaki boşluk
atılır, parolaya dokunulmaz.

**Backend'den gelenler**

| Durum | Gösterim |
|---|---|
| 400, `fieldErrors` dolu | İlgili alanın altında |
| 400, yalnızca `message` (örnek: "Mevcut parola hatalı") | SnackBar |
| 401, giriş | Formun içinde backend mesajı |
| 401, diğer | Oturum kapanır, giriş ekranında süre doldu mesajı |
| Ağ hatası, 5xx | Formda SnackBar, girilenler korunur; açılışta "Tekrar dene" |
<!-- /ortak -->

## 1. Rol ve bağlam

Oturumu `AuthProvider` tutar, yönlendirmeyi `go_router` yapar. Ekran yalnızca alanları, kilidi ve hata mesajını bilir.

### Akış

- **Önce:** açılış kontrolü, `AuthProvider`, `FormSubmitProvider`, `validators.dart`.
- **Üretir:** `/login`.
- **Sonra:** başarıda ana sayfa; parola değişimi zorunluysa `/change-password`; "Hesabım yok, kayıt ol" ile `/register`.

## 2. Amaç

Kullanıcı hızlı ve güvenli girsin; giremezse nedenini, hesabın varlığı sızmadan öğrensin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/auth.md` | "1. Giriş", "Ekran durumları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `users` ve `employees` okunur. Başarısız denemede `failed_login_attempts` artar, beşincide `locked_until` dolar; başarılı ve başarısız giriş `audit_logs`'a yazılır.

### API

- `POST /auth/login`, gövde `{"email": "ad.soyad@itops.local", "password": "…"}`; cevap token ve kullanıcıdır.
- 400 alan hatası, 401 hatalı bilgi veya kapalı hesap, 423 kilitli hesap, 429 IP sınırı.

## 4. Kısıtlar

- "E-posta yok" ile "parola yanlış" ayrı söylenmez.
- Parola alanı hatalı girişten sonra temizlenir, e-posta kalır.
- Ekranda hazır hesap veya parola yazmaz.

### Roller ve yetkiler

- Girişsiz açılır; backend'de `/auth/login` ve `/auth/register` herkese açıktır.
- Oturumu olan kullanıcı bu adrese gelirse ana sayfaya yönlendirilir.
- Rol burada seçilmez; cevaptan gelir ve menüyü belirler.

### Güvenlik

- Token yalnızca `flutter_secure_storage`'a yazılır; parola hiçbir yerde saklanmaz ve günlüğe yazılmaz.
- Hesap durumu parola doğrulandıktan sonra söylenir (backend kuralı).

## 5. Adımlar ve onay noktaları

1. Giriş gerektirmeyen ekranların ortak görünümü (`AuthLayout`).
2. E-posta ve parola alanları (`PasswordField`, göster / gizle).
3. `FormSubmitProvider` ile gönderme ve düğme kilidi.
4. Süresi dolan oturum için üstte bilgi kutusu.
5. Form mesajı ve alan hataları.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "1. Giriş" bölümündedir.
- **Doğrulama:** boş veya biçimi bozuk e-posta ve boş parola istek göndermez, hata alanın altında çıkar.
- Gönderirken düğme kilitli ve göstergelidir; ağ hatasında girilenler kalır. Boş durum yoktur.
- Telefon ve tablette form en fazla 560 dp genişliktedir; klavye açıkken sayfa kayar. Hata mesajı ekran okuyucuya duyurulur.

**Kodda geçen diğer metinler** ({…}: değişken): "Hoş geldiniz" · "Kurum hesabınızla giriş yapın." · "E-posta *" · "Sunucu uyanıyor, bu bir dakika kadar sürebilir" · "Parolayı göster" · "Parolayı gizle"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `LoginScreen` | Ekran 1: Giriş (FR-01, FR-07). Başarılı girişten sonra yönlendirmeyi router yapar. |
| `AuthLayout` | Giriş ve kayıt ekranlarının düzeni: üstte büyük marka alanı, altında form. Marka alanı boş yeri doldurur. Klavye açılınca veya ekran yatayken tek satıra iner, böylece form kaydırmadan görünür. Üyeler: `AuthLayout({pageName, welcome, children, showsBack})`, `pageName`, `welcome`, `children`, `showsBack`. |
| `EmailField` | E-posta alanı (giriş ve kayıt). Üyeler: `EmailField({controller, validator, errorText, onChanged})`, `controller`, `validator`, `onChanged`. <br>`errorText`: Backend'in bu alan için verdiği hata. |
| `FormBody` | Kaydırılabilir form gövdesi: klavye açılınca taşmaz, geniş ekranda ortalanır (docs/05). Üyeler: `FormBody({children, maxWidth})`, `children`, `maxWidth`. |
| `FormCard` | Formun alanlarını tutan kart. Üyeler: `FormCard({children})`, `children`. |
| `MessageBox` | Formun içinde duran bilgi veya hata kutusu. Üyeler: `MessageBox({message, isError})`, `message`, `isError`. |
| `SubmitButton` | Formun birincil düğmesi: gönderirken kilitli ve göstergeli; uzun sürerse uyanma mesajı çıkar. Üyeler: `SubmitButton({form, label, onPressed})`, `form`, `label`, `onPressed`. |
| `validateForm(context, formKey)` | Alanları doğrular ve klavyeyi kapatır. Hata varsa ilk hatalı alanı görünür yapar: gönder düğmesi uzun formun en altındadır. |
| `showFormError(context, error)` | Alanın altında gösterilemeyen form hatasını SnackBar ile gösterir. |
| `showMessage(context, message)` | Yardımcı fonksiyon |
| `showSuccessMessage(context, message)` | Başarılı kayıt: çizilen onay işareti ve hafif titreşim. Ekranı bekletmez. |
| `showUndoMessage(context, message, {onUndo})` | "Geri al" düğmeli mesaj. Yalnızca gerçekten geri alınabilen işlemde kullanılır (docs/modules/design-system.md iş kuralı 4).  Dönen değer, mesaj ekrandan kalkınca tamamlanır. |
| `PasswordField` | Gizli yazılan, göster/gizle düğmeli parola alanı. Üyeler: `PasswordField({controller, label, validator, errorText, onChanged, onSubmitted, autofillHint})`, `controller`, `label`, `validator`, `onChanged`, `autofillHint`. <br>`errorText`: Backend'in bu alan için verdiği hata. <br>`onSubmitted`: Verilirse klavyede "bitti" düğmesi formu gönderir; verilmezse sonraki alana geçilir. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/auth/auth_screens_test.dart` | 20 | T11 boş form gönderilmez, hata alan altında (FR-01) · başarılı giriş ana sayfayı, çıkış girişi açar (FR-01, FR-08) · T04 401: mesaj formda, parola temizlenir, e-posta kalır (FR-01) · ağ hatası SnackBar, girilenler korunur (NFR-04) · T11 gönderirken düğme kilitli; 5 sn sonra uyanma mesajı (FR-01) · parola gizli yazılır, düğmeyle gösterilir · token geçerliyse doğrudan ana sayfa (FR-06) · T07 süre dolmuşsa giriş ekranında açıklama (FR-07) · açılışta ağ hatası: Tekrar dene, token kalır (FR-06) · T11 kurallar alan altında gösterilir (FR-02) · T12 başvuru sonrası backend cümlesi ve girişe dönüş (FR-03) · backend alan hatası alanın altında, düzeltince kalkar (NFR-03) · T13 zorunlu kip: geri yok, bitince ana sayfa (FR-04) · T13 zorunlu kipte çıkış yapılabilir (FR-04, FR-08) · T13 isteğe bağlı kip: geri var, bitince önceki ekran (FR-05) · eskisiyle aynı parola gönderilmez (FR-05) · mevcut parola hatalıysa SnackBar, ekran açık kalır (FR-05) · T14 ekranlar … dp ve %130 yazıda taşmaz (NFR-05) · marka alanı büyük, içerik ekranı doldurur, ad okunur (K31) · klavye açılınca … formu kaymadan görünür |

- Backend: `AuthIntegrationTest`, `SecurityWebMvcTest`. Golden: `giris-*.png`.
- Uçtan uca: `integration_test/roles_test.dart` üç rolle bu ekrandan girer.

## 8. Öz denetim listesi

- [ ] Kapalı hesap ile yanlış parola aynı mesajı mı veriyor?
- [ ] Çift dokunma iki istek gönderiyor mu? (Beklenen: hayır)
- [ ] Kodda veya testte gerçek parola var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Sunucu uykuda | Açılış ekranı sunucuyu girişten önce bekler |
| Deneme aracı parolayı yanlış alana yazar | Parola yalnızca giriş ekranı görüldükten sonra yazılır |

## 10. Sonuç ve sapmalar

- Emülatörde bulutla üç rolle denendi (Adım 6 ve sonraki her modül).
- Adım 8.5'te görünümü değişti, davranışı ve testlerin beklentisi aynı kaldı.
