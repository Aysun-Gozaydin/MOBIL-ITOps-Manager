# Prompt: Ekran 20 · Profil

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/profile`, `ProfileScreen` ve telefon paneli |
| Roller | Üç rol, yalnızca kendi kaydı |
| Gereksinimler | FR-05, FR-53 · NFR-01 - NFR-04 · R13 |
| Dokümanlar | [`docs/modules/profile-settings.md`](../../modules/profile-settings.md) |
| Dosyalar | `lib/screens/profile/profile_screen.dart`, `lib/screens/profile/widgets/phone_sheet.dart` |
| Commit'ler | `2d7dc26` |
| Günlük | Kayıt 15 |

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

<!-- ortak: docs/modules/profile-settings.md#20. Profil -->
### 20. Profil (`/profile`)

| Bölüm | İçerik |
|---|---|
| Başlık (`GradientHeader`) | `InitialsAvatar`, ad soyad, unvan (varsa), rol |
| İletişim (`SectionCard`) | E-posta; telefon veya "Eklenmemiş"; son satırda `CardAction`: "Telefonu güncelle" / "Telefon ekle" |
| Kurum (`SectionCard`) | Birim, unvan; altında "Bu bilgileri yöneticiniz günceller." |
| Hesap (`SectionCard`) | Son giriş, hesabın açılış tarihi; `CardAction`: "Parolamı değiştir" → `/change-password` |

**Telefon paneli** (`showAppSheet`): tek alan, dolu gelir, telefon klavyesi. "Kaydet"; alan boşaltılırsa düğmenin üstünde "Telefon numaranız silinecek."
yazar. Değer değişmediyse istek gitmez, panel kapanır. Başarı: panel kapanır, "Telefon güncellendi" / "Telefon silindi".

| Durum | Görünüm |
|---|---|
| Loading | Yok: bilgiler oturumdan hazırdır. Yalnızca birim satırında iskelet |
| Error | Birim alınamazsa satırda "Alınamadı" ve "Tekrar dene"; ekranın kalanı çalışır. Yenileme hatasında SnackBar, eski bilgiler kalır |
| Empty | Telefon veya unvan yoksa "Eklenmemiş" / satır yazılmaz |
| Yenileme | Aşağı çekerek: `GET /auth/me` ve birim |
<!-- /ortak -->

<!-- ortak: docs/modules/profile-settings.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Kendi profili | `profileView` | ✔ | ✔ | ✔ |
| **U** Kendi telefonu | `profileUpdate` | ✔ | ✔ | ✔ |
| **R** Kendi çalışan kaydı (birim) | `profileView` | ✔ | ✔ | Yalnızca kendi |
| Ayarlar | yok (oturum yeterli) | ✔ | ✔ | ✔ |

Başkasının profili bu ekranlardan açılamaz: adreste numara yoktur, kimlik token'dan gelir.

**Backend testleri:** `GET` ve `PUT /auth/me` `PermissionMatrixIntegrationTest`'te üç rolle; çalışanın kendi telefonunu güncellemesi
`AuthIntegrationTest`'te deneniyor. `GET /employees/{id}` yetki matrisinde yoktur ama `EmployeeDepartmentIntegrationTest`'te denenir: çalışan kendi
kaydını okur, başkasınınkinde 403 alır. Üç demo hesabı canlıda kendi kaydını okuyabildi (2026-12-27).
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

Kişi bilgisi oturumda hazırdır; yalnızca birim ayrı istekle gelir.

### Akış

- **Önce:** `AuthProvider`, `ProfileProvider`, `EmployeeRepository`.
- **Üretir:** `/profile`.
- **Sonra:** "Parolamı değiştir" `/change-password`'ü açar. Girişi "Diğer"deki kişi kartı ve Profil satırıdır.

## 2. Amaç

Kullanıcı kurumun kendisi hakkında ne bildiğini görsün, telefonunu kendisi güncellesin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/profile-settings.md` | "20. Profil", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `users`, `employees`, `departments` okunur; yalnızca `employees.phone` yazılır.

### API

- `PUT /auth/me`, gövde `{"phone": null}` veya numara; alan **her zaman** gönderilir, yoksa backend siler.
- Birim: `GET /employees/{employeeId}`; yenileme: `GET /auth/me`.

## 4. Kısıtlar

- Ad, unvan, birim ve rol burada değiştirilemez.
- Değer değişmediyse istek gitmez.

### Roller ve yetkiler

- Üç rol de yalnızca kendi bilgisini görür (`profileView`).
- `EMPLOYEE` `GET /employees/{id}` ucunda yalnızca kendi kaydını okuyabilir.

### Güvenlik

- İstekte kullanıcı numarası yoktur; kayıt token'dan bulunur.
- Telefon denetim kaydına ve günlüğe yazılmaz.

## 5. Adımlar ve onay noktaları

1. Başlık ve üç bölüm.
2. Birim satırının kendi yükleme ve hata durumu.
3. Telefon paneli ve silme uyarısı.
4. Önce panelin kapanması, sonra oturumun güncellenmesi.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "20. Profil" bölümündedir.
- **Doğrulama:** telefon en fazla 30 karakter ve izinli karakterler; hata alanın altında.
- Panel klavyeyle birlikte yukarı kayar. Tablette bölümler iki sütundur.

**Kodda geçen diğer metinler** ({…}: değişken): "Hesap açılışı"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `ProfileScreen` | Ekran 20: Profil (FR-53, FR-05). Kişi bilgisi oturumdan gelir; telefon dışındakileri yönetici değiştirir. |
| `showPhoneSheet(context, {phone, save})` | Telefonu düzenler (FR-53). Kaydedildiyse güncel kullanıcıyla, vazgeçildiyse veya değer değişmediyse null ile kapanır. Oturumu değiştirmez; onu, panel kapandıktan sonra çağıran yapar. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/profile/profile_screen_test.dart` | 11 | T17 … kendi bilgilerini görür (FR-53) · T17 birim yüklenirken ve alınamazken ekranın kalanı çalışır (NFR-01) · T17 telefonsuz ve unvansız kullanıcı (FR-53) · T17 aşağı çekince kişi ve birim yenilenir; hatada eskiler kalır (NFR-02) · T18 telefon güncellenir; panel kapanır, geri gelmez; "Diğer" ve Profil yeni kişiyi gösterir (FR-53) · T18 boşaltınca uyarır ve siler (FR-53) · T18 değişmeyen ve geçersiz değerde istek gitmez (FR-53, NFR-03) · T18 sunucu hatası alanın altında, ağ hatası panelde; yazılan korunur (FR-53, NFR-03) · T18 kaydederken panel kapanmaz, ikinci istek gitmez (FR-53) · T20 "Diğer"de parola ve çıkış yok; parola Profil'den açılır: hatalı parola, sonra başarı (FR-05) · T22 Profil …×… dp, %130 yazı, klavye açık panel: taşma yok (NFR-05) |
| `test/repositories/employee_repository_test.dart` | 1 | T14 tek çalışan: birim adı okunur (FR-53) |

- Golden: `profil-*.png`. Emülatör: E6 (telefon değişti, eski değeri geri yazıldı).

## 8. Öz denetim listesi

- [ ] `phone` her istekte var mı?
- [ ] Birim alınamazsa ekranın kalanı çalışıyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Oturum güncellenince kapanan panel geri gelir | Önce panel kapanır; testli |

## 10. Sonuç ve sapmalar

- `ProfileProvider` planda yoktu; birim ve yenileme için yazıldı.
- **Denenmeyen:** telefonu silme ve telefonsuz kullanıcı yalnızca testlidir.
