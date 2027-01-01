# Prompt: Ekran 21 · Ayarlar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/settings`, `SettingsScreen` |
| Roller | Üç rol |
| Gereksinimler | FR-08, FR-54, FR-68 - FR-70 · AC-22 · NFR-11 |
| Dokümanlar | [`docs/modules/profile-settings.md`](../../modules/profile-settings.md) |
| Dosyalar | `lib/screens/settings/settings_screen.dart`, `lib/providers/settings_provider.dart`, `lib/services/settings_storage.dart` |
| Commit'ler | `fac64f3`, `e1d68ac`, `2d7dc26` |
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

<!-- ortak: docs/modules/profile-settings.md#21. Ayarlar -->
### 21. Ayarlar (`/settings`)

| Bölüm | İçerik |
|---|---|
| Görünüm | Üç seçenek, tek seçim: "Sistem" ("Telefonunuzun ayarını izler"), "Açık", "Koyu". Dokununca hemen uygulanır, kaydet düğmesi yoktur |
| Yardım ve bilgi | "Yardım" → `/help` · "Tanıtımı yeniden göster" → `/intro` · "Hakkında" → `/about` |
| Oturum | Hesabın e-postası; "Çıkış yap" |

- İlk kurulumda "Sistem" seçilidir: bugünkü davranışla aynıdır.
- Seçim açılışta, ilk kare çizilmeden okunur; uygulama yanlış temada açılıp sonra değişmez.
- Çıkışta onay sorulmaz (bugünkü gibi): veri kaybı yoktur, yeniden girilebilir.
- "Tanıtımı yeniden göster" bitince Ayarlar'a dönülür. Yardım'daki aynı düğme kalır.

| Durum | Görünüm |
|---|---|
| Loading, Empty | Yok: ekran sunucudan veri almaz, internetsiz açılır |
| Error | Seçim telefona yazılamazsa tema bu oturumda uygulanır: "Seçiminiz kaydedilemedi, uygulama kapanınca eski görünüme döner." |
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

Ekran sunucuya gitmez; tercihleri `SettingsProvider` telefonda tutar.

### Akış

- **Önce:** `SettingsProvider`, `AppTheme`, `AuthProvider`.
- **Üretir:** `/settings`.
- **Sonra:** Yardım, Hakkında, tanıtım ve çıkıştan sonra giriş ekranı.

## 2. Amaç

Tema seçimi kalıcı olsun; çıkış, yardım ve bilgi tek yerde dursun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/profile-settings.md` | "21. Ayarlar", "Yetkilendirme", "Hata yönetimi" |

### Veri

- Telefonda `theme_mode` ve `intro_seen` (`shared_preferences`). Veritabanında tablo yoktur.

### API

- Ekranın kendi isteği yoktur. "Çıkış yap" `POST /auth/logout` gönderir ve cevabı beklemeden token'ı telefondan siler. Sunucu oturum tutmaz: uç 204 döner, token süresi dolana kadar geçerli kalır.

## 4. Kısıtlar

- Dil, bildirim sesi gibi çalışmayan ayar gösterilmez.
- Kaydet düğmesi yoktur.

### Roller ve yetkiler

- Üç rolde de aynıdır.
- Tema kişiye değil telefona aittir; çıkışta silinmez.

### Güvenlik

- Çıkışta token ve çevrimdışı kopyalar silinir.
- Tercih deposuna hesap bilgisi yazılmaz.

## 5. Adımlar ve onay noktaları

1. Temanın ilk kareden önce okunması (`main`).
2. Üç tema seçeneği, anında uygulama.
3. Yardım ve bilgi satırları.
4. Hesap e-postası ve çıkış.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "21. Ayarlar" bölümündedir. Yükleme ve boş durumu yoktur, internetsiz açılır.
- Seçim yazılamazsa mesaj çıkar, tema uygulama kapanana kadar geçerlidir.
- Erişilebilirlik: seçili tema "seçili" diye okunur.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `SettingsScreen` | Ekran 21: Ayarlar (FR-54, FR-08, FR-68 - FR-70). Sunucudan veri almaz, internetsiz açılır. |
| `SettingsProvider` | Telefondaki tercihler: tanıtımın görüldüğü bilgisi (FR-68) ve tema (FR-54). Telefona aittir, kişiye değil; çıkışta silinmez. Üyeler: `SettingsProvider(_storage)`, `load()`. <br>`introSeen`: Okunana kadar ve okunamazsa true: tanıtım kimseyi uygulamadan alıkoymaz. <br>`themeMode`: Seçilmediyse, okunamazsa veya kayıtlı değer tanınmazsa telefonun ayarı izlenir. <br>`setThemeMode(mode)`: Tema hemen değişir. Telefona yazılamazsa false döner; seçim uygulama kapanana kadar geçerlidir. <br>`markIntroSeen()`: Bellekteki değer hemen değişir. Yazılamazsa tanıtım sonraki açılışta yeniden çıkabilir. |
| `PrefsSettingsStorage` | Üyeler: `readIntroSeen()`, `writeIntroSeen()`, `readThemeMode()`, `writeThemeMode(name)`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/settings/settings_screen_test.dart` | 8 | T19 ilk kurulumda "Sistem"; seçim temayı hemen değiştirir ve saklanır (FR-54) · T19 telefon koyuyken "Açık" seçilebilir, "Sistem" telefonu izler (FR-54) · T19 tema değişince açık sekmenin kaydırma yeri korunur (FR-54) · T19 kayıtlı tema ilk karede uygulanır (FR-54, AC-22) · T19 telefona yazılamazsa tema uygulanır ve kullanıcı bilir (FR-54) · T20 çıkış Ayarlar'dadır, tema silinmez (FR-08) · T21 Yardım, tanıtım ve Hakkında açılıp Ayarlar'a döner; ekran sunucuya istek atmaz (FR-68 - FR-70) · T22 Ayarlar …×… dp, %130 yazı: taşma yok (NFR-05) |
| `test/providers/settings_provider_test.dart` | 4 | T16 kayıtlı tema okunur; yoksa veya bozuksa sistem (FR-54) · T16 okunamazsa sistem; tanıtım da engel olmaz (FR-54) · T16 seçim yazılır ve sonraki açılışta okunur (FR-54, AC-22) · T16 yazılamazsa false döner, tema bu oturumda uygulanır (FR-54) |

- Golden: `ayarlar-*.png`. Emülatör: E8; koyu tema yeniden açılışta sürdü, beyaz parlama görülmedi.

## 8. Öz denetim listesi

- [ ] Tema açılışın ilk karesinden uygulanıyor mu?
- [ ] Çıkıştan sonra çevrimdışı kopya kalıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Tema değişince yönlendirici yeniden kurulur, ekran kaybolur | Yönlendirici tercihleri dinlemez; testli |

## 10. Sonuç ve sapmalar

- Emülatörde denendi (E8, 2026-12-28).
- **Denenmeyen:** yazılamayan tema yalnızca testlidir.
