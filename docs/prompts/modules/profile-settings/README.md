# Prompt: Profil ve ayarlar modülü

> Profil ve ayarlar modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Profil, telefon güncelleme, tema seçimi, parola ve çıkışın yeni yeri |
| Gereksinimler | FR-53, FR-54; FR-05, FR-08, FR-68 - FR-70'in girişleri · AC-22 · K11 - K17 · R05 - R08, R12, R17 |
| Dokümanlar | [`docs/modules/profile-settings.md`](../../../modules/profile-settings.md) |
| Dosyalar | `lib/screens/profile/profile_screen.dart`, `lib/screens/settings/settings_screen.dart`, `lib/providers/profile_provider.dart`, `lib/providers/settings_provider.dart`, `lib/services/settings_storage.dart`, `docs/modules/profile-settings.md` |
| Commit'ler | Adım 11: `e1d68ac` (Ayarlar, tema), `2d7dc26` (Profil, Yardım) |
| Günlük | [Kayıt 15](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`profile-screen.md`](../../screens/profile-screen.md), [`settings-screen.md`](../../screens/settings-screen.md), [`change-password-screen.md`](../../screens/change-password-screen.md) | Ekranlar | 4 |
| [`security/authorization.md`](../../security/authorization.md) | Rotaların ve düğmelerin yetkisi | 2 - 4 |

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

Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** bildirimler (aynı adımın ilk üç parçası), parola ekranı, `SettingsProvider`, açık ve koyu tema.
- **Henüz yok:** `/profile` ve `/settings` `ComingSoonScreen` gösteriyor; uygulama yalnızca telefonun temasını izliyor; parola ve çıkış "Diğer" sayfasında.

### Akış

- **Önce hazır olmalı:** oturum (`AuthProvider`), tasarım sistemi, `SettingsStorage`.
- **Bu modül üretir:** iki ekran, telefon paneli, kalıcı tema.
- **Sonraki adım:** bakım ve raporlar (Adım 12).
- **İlişkiler:** Profil parola ekranını, Ayarlar çıkışı, Yardım, Hakkında ve tanıtımı açar; "Diğer"deki kart Profil'i açar.

## 2. Amaç

Her kullanıcı kendi bilgisini görsün, telefonunu güncellesin ve temasını seçsin; seçtiği tema uygulama kapanınca da sürsün.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/profile-settings.md` | "İş kuralları" |
| `docs/modules/auth.md` | Parola ekranı, çıkış, oturum |
| `docs/06` | "Kullanıcı, rol ve profil" yetki tablosu |
| Backend `AuthController`, `ProfileUpdateRequest`, `UserResponse`, `EmployeeResponse` | `PUT /auth/me`, alanlar, 30 karakter sınırı; yalnızca okunur |

### Veri

Sunucuda yalnızca kişinin kendi telefonu değişir. Tema telefonda `shared_preferences` içinde durur; gizli bilgi değildir.

### API

Üç istek: `GET /employees/{id}` (birim bilgisi), `PUT /auth/me` (`phone` her zaman gönderilir), `GET /auth/me`. Parola ve çıkış hazır ekranların uçlarını kullanır.

## 4. Kısıtlar

- Yeni paket ve ikon eklenmez.
- Parola ve çıkış düğmelerinin "Diğer"de ikinci kopyası kalmaz.
- Ara commit'te hiçbir işlev erişilemez olmaz: çıkış Parça 4'te, parola Parça 5'te taşınır.
- Bulutta yalnızca demo çalışanın telefonu değişir ve geri yazılır; parola değiştirilmez.

### Roller ve yetkiler

- Üç rol de yalnızca **kendi** profilini görür ve telefonunu değiştirir (`profileView`, `profileUpdate`).
- Ad, e-posta, unvan, birim ve rol salt okunurdur; bunları yönetici yönetir.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): `/auth/me` okuma ve yazma Y Y Y · `GET /employees/{x}` Y Y K (K: yalnızca kendi kaydı).

### Güvenlik

- Kimlik token'dan okunur; istekte kullanıcı numarası gönderilmez.
- Çıkış token'ı ve çevrimdışı kopyayı siler; tema kalır.
- Gerçek telefon numarası teste, çıktıya ve dokümana girmez.

## 5. Adımlar ve onay noktaları

1. **Parça 4: Tema ve Ayarlar (FR-54, FR-08, FR-68 - FR-70).** `SettingsStorage`, `SettingsProvider`, `main.dart`, Ayarlar ekranı. Test: T16, T19; T20'nin çıkış, T21'in geçiş, T22'nin Ayarlar kısmı.
2. **Parça 5: Profil (FR-53, FR-05, FR-69).** `updatePhone`, tek çalışan isteği, Profil, telefon paneli, "Diğer" kartı, Yardım soruları. Golden G12, G13. Test: T14, T15, T17, T18 ve kalanlar.
3. **DUR 2:** Profil, telefon paneli ve Ayarlar'ın açık ve koyu görüntüsünü göster; onaysız emülatöre geçme.
4. **Emülatör:** E6 (telefonu değiştir, **eski değeri geri yaz**), E7 (parola ekranında uydurma değerlerle "Mevcut parola hatalı"), E8 (tema). Giriş ve parola kuralları `../notifications/README.md` bölüm 5'tedir.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

| Ekran | Rota | Dosyası |
|---|---|---|
| `ProfileScreen` | `/profile` | [`profile-screen.md`](../../screens/profile-screen.md) |
| `SettingsScreen` | `/settings` | [`settings-screen.md`](../../screens/settings-screen.md) |

Tema seçimi anında uygulanır ve açık ekranı kapatmaz. Telefon kaydedilince önce panel kapanır, sonra oturum güncellenir. Ayarlar internetsiz de çalışır.

**Kodda geçen diğer metinler** ({…}: değişken): "Telefon silindi" · "Telefon güncellendi" · "İletişim" · "Telefon ekle" · "Telefonu güncelle" · "Eklenmemiş" · "Bu bilgileri yöneticiniz günceller." · "Parolamı değiştir" · "Son giriş" · "Hesap açılışı" · "Alınamadı" · "Telefonunuzun ayarını izler" · "Seçiminiz kaydedilemedi, uygulama kapanınca eski görünüme döner." · "Görünüm" · "Yardım ve bilgi" · "Tanıtımı yeniden göster" · "Çıkış yap"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar, `auth_repository.dart` ve `employee_repository.dart` ekleri, bölüm 7'deki testler, `docs/screenshots/adim11-*.png`.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `ProfileScreen` | Ekran 20: Profil (FR-53, FR-05). Kişi bilgisi oturumdan gelir; telefon dışındakileri yönetici değiştirir. |
| `SettingsScreen` | Ekran 21: Ayarlar (FR-54, FR-08, FR-68 - FR-70). Sunucudan veri almaz, internetsiz açılır. |
| `ProfileProvider` | Profil ekranının durumu (FR-53). Kişi bilgisi oturumdadır; burada yalnızca oturum cevabında bulunmayan birim adı tutulur. Üyeler: `ProfileProvider({_auth, _employees, _employeeId})`, `department`. <br>`departmentStatus`: Yalnızca birim satırının durumu; ekranın kalanı beklemez. <br>`loadDepartment()`: İlk yükleme ve "Tekrar dene". <br>`refresh()`: Aşağı çekerek yenileme (NFR-02). Hata döner, eski bilgiler kalır. |
| `SettingsProvider` | Telefondaki tercihler: tanıtımın görüldüğü bilgisi (FR-68) ve tema (FR-54). Telefona aittir, kişiye değil; çıkışta silinmez. Üyeler: `SettingsProvider(_storage)`, `load()`. <br>`introSeen`: Okunana kadar ve okunamazsa true: tanıtım kimseyi uygulamadan alıkoymaz. <br>`themeMode`: Seçilmediyse, okunamazsa veya kayıtlı değer tanınmazsa telefonun ayarı izlenir. <br>`setThemeMode(mode)`: Tema hemen değişir. Telefona yazılamazsa false döner; seçim uygulama kapanana kadar geçerlidir. <br>`markIntroSeen()`: Bellekteki değer hemen değişir. Yazılamazsa tanıtım sonraki açılışta yeniden çıkabilir. |
| `PrefsSettingsStorage` | Üyeler: `readIntroSeen()`, `writeIntroSeen()`, `readThemeMode()`, `writeThemeMode(name)`. |

## 7. Kabul kriterleri ve test planı

- FR-53: K11, K12 (T14, T15, T17, T18; E6). FR-54: K13, K14, AC-22 (T16, T19; E8).
- FR-05, FR-08: K15 (T20; E7, E8). FR-68 - FR-70: K16 (T21; E8). NFR-05, NFR-10, NFR-11: K17 (T22, G12, G13).

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/profile/profile_screen_test.dart` | 11 | T17 … kendi bilgilerini görür (FR-53) · T17 birim yüklenirken ve alınamazken ekranın kalanı çalışır (NFR-01) · T17 telefonsuz ve unvansız kullanıcı (FR-53) · T17 aşağı çekince kişi ve birim yenilenir; hatada eskiler kalır (NFR-02) · T18 telefon güncellenir; panel kapanır, geri gelmez; "Diğer" ve Profil yeni kişiyi gösterir (FR-53) · T18 boşaltınca uyarır ve siler (FR-53) · T18 değişmeyen ve geçersiz değerde istek gitmez (FR-53, NFR-03) · T18 sunucu hatası alanın altında, ağ hatası panelde; yazılan korunur (FR-53, NFR-03) · T18 kaydederken panel kapanmaz, ikinci istek gitmez (FR-53) · T20 "Diğer"de parola ve çıkış yok; parola Profil'den açılır: hatalı parola, sonra başarı (FR-05) · T22 Profil …×… dp, %130 yazı, klavye açık panel: taşma yok (NFR-05) |
| `test/screens/settings/settings_screen_test.dart` | 8 | T19 ilk kurulumda "Sistem"; seçim temayı hemen değiştirir ve saklanır (FR-54) · T19 telefon koyuyken "Açık" seçilebilir, "Sistem" telefonu izler (FR-54) · T19 tema değişince açık sekmenin kaydırma yeri korunur (FR-54) · T19 kayıtlı tema ilk karede uygulanır (FR-54, AC-22) · T19 telefona yazılamazsa tema uygulanır ve kullanıcı bilir (FR-54) · T20 çıkış Ayarlar'dadır, tema silinmez (FR-08) · T21 Yardım, tanıtım ve Hakkında açılıp Ayarlar'a döner; ekran sunucuya istek atmaz (FR-68 - FR-70) · T22 Ayarlar …×… dp, %130 yazı: taşma yok (NFR-05) |
| `test/providers/settings_provider_test.dart` | 4 | T16 kayıtlı tema okunur; yoksa veya bozuksa sistem (FR-54) · T16 okunamazsa sistem; tanıtım da engel olmaz (FR-54) · T16 seçim yazılır ve sonraki açılışta okunur (FR-54, AC-22) · T16 yazılamazsa false döner, tema bu oturumda uygulanır (FR-54) |

## 8. Öz denetim listesi

- [ ] `PUT /auth/me` isteğinde `phone` her zaman var mı?
- [ ] Telefon kaydedilince panel kapalı ve Profil açık kalıyor mu?
- [ ] Koyu tema, uygulama kapatılıp açılınca ilk kareden itibaren sürüyor mu?
- [ ] Denemeden sonra telefon eski değerinde mi?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Telefon güncellenince yönlendirici yığını yeniden kurar, kapanan panel geri gelir | Önce panel kapanır, sonra oturum güncellenir; T18 |
| `phone` gönderilmezse backend telefonu siler | T14 gövdeyi birebir karşılaştırır |
| Tema sonradan okunur, açılışta beyaz parlama olur | `main` içinde ilk kareden önce okunur; T19, E8 |
| Tema değişince açık ekran kaybolur | Yönlendirici tercihleri dinlemez; T19 |

## 10. Sonuç ve sapmalar

- Tarih 2026-12-27 ve 28. Adımın sonunda 846 test (52 golden) geçti.
- **E6:** geçersiz değer gönderilmedi, yeni telefon kaydedildi, eski değer uygulamadan geri yazıldı. **E7:** "Mevcut parola hatalı". **E8:** koyu tema yeniden açılışta sürdü, beyaz parlama görülmedi.
- **Sapma:** `ProfileProvider` yazıldı (birim ve yenileme); ilk dosya listesinde yoktu.
- **Sapma:** Yardım testinin beklenen soru listesi de değişti; dört yeni soru eklendi.
- **Yalnızca testli:** başarılı parola değişimi, telefonu silme, telefonsuz kullanıcı, yazılamayan tema.
