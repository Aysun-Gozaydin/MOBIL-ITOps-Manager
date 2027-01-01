# Prompt: Ekran 30 · Açılış

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/`, `StartupScreen` |
| Roller | Girişsiz |
| Gereksinimler | FR-06, FR-67 · AC-25 · NFR-01, NFR-07 · R09, R12 |
| Dokümanlar | [`docs/modules/design-system.md`](../../modules/design-system.md), [`docs/modules/auth.md`](../../modules/auth.md) |
| Dosyalar | `lib/screens/startup/startup_screen.dart`, `lib/providers/startup_provider.dart`, `lib/widgets/app_mark.dart` |
| Commit'ler | `29d3135`, `4658365`, `cfa7d53`, `fac64f3`, `9c3bd35` |
| Günlük | Kayıt 6, 7 ve 12; yeni işaret Kayıt 18 |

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

<!-- ortak: docs/modules/design-system.md#30. Açılış -->
### 30. Açılış (`/`)

Önceden yalnızca göstergeydi, ekran sayılmıyordu. Şimdi uygulamanın ilk ekranıdır: indigo gradyan üzerinde kodla çizilen işaret,
"ITOps Mobile" adı ve bağlantı durumu.

| Durum | Görünüm |
|---|---|
| Bağlanıyor | İşaret, ad, "Sunucuya bağlanılıyor..." |
| Uyanıyor (5 sn'den uzun) | "Sunucu uyanıyor, bu bir dakika kadar sürebilir", ilerleme çubuğu ve geçen saniye |
| Hata | Mevcut mesaj ve "Tekrar dene" |
| Ayar yok | Mevcut geliştirici açıklaması |

Kontrol biter bitmez geçilir; ekran güzel görünsün diye **bekletilmez**. Android'in ilk karesi (`launch_background.xml`, Android 12 ve
üstünde `values-v31`) aynı indigo olur, böylece açılışta beyaz parlama görünmez.
<!-- /ortak -->

<!-- ortak: docs/modules/auth.md#Açılış kontrolü -->
### Açılış kontrolü (`/`)

Adım 8.5'te kendi tasarımıyla 30 numaralı ekran oldu (`design-system.md`); kontrolün sırası değişmedi.

1. `GET /api/health` ile sunucu beklenir. 5 sn'de cevap yoksa "Sunucu uyanıyor..." görünür, sınır 120 sn (Adım 5'te yazıldı).
2. Token yoksa giriş ekranı açılır.
3. Token varsa `GET /auth/me` çağrılır:
   - 200 → ana sayfa, parola değişimi zorunluysa parola ekranı
   - 401 → token silinir, süre doldu mesajıyla giriş ekranı
   - Ağ veya sunucu hatası → hata ekranı ve "Tekrar dene"; **token silinmez**

Adım 5'teki "Sunucu hazır" bilgi kartı kaldırılır; kontrol bitince doğrudan yönlendirilir.
<!-- /ortak -->

## 1. Rol ve bağlam

Sunucu uykudaysa kullanıcı donmuş bir ekran değil, ne olduğunu söyleyen bir ekran görür.

### Akış

- **Önce:** `ApiClient`, `HealthRepository`, token deposu.
- **Üretir:** ilk rota `/`.
- **Sonra:** tanıtım, giriş, zorunlu parola ekranı veya ana sayfa.

## 2. Amaç

Uygulama sunucuyu ve oturumu denetlesin, biter bitmez doğru ekranı açsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/design-system.md` | "30. Açılış" |
| `docs/modules/auth.md` | "Açılış kontrolü" |

### Veri

- Telefondaki token ve `intro_seen` okunur; tablolara yazılmaz.

### API

- `GET /api/health` (sınır 120 sn), token varsa `GET /auth/me`.

## 4. Kısıtlar

- Ekran güzel görünsün diye bekletilmez.
- Ağ hatasında token silinmez; yalnızca 401'de silinir.

### Roller ve yetkiler

- Oturum aranmaz; rol ancak `GET /auth/me` cevabıyla bilinir.

### Güvenlik

- Token geçerliliğine telefon değil sunucu karar verir.
- Backend adresi yalnızca derleme ayarındadır.

## 5. Adımlar ve onay noktaları

1. Bağlanma, uyanma (5 sn) ve hata görünümleri.
2. Ayar yoksa geliştirici açıklaması.
3. Oturum kontrolü ve yönlendirme.
4. Android'in ilk karesinin aynı renge getirilmesi.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "30. Açılış" ve "Açılış kontrolü" bölümlerindedir. Form yoktur; boş durum yoktur.
- Erişilebilirlik: durum metni değişince duyurulur.

**Kodda geçen diğer metinler** ({…}: değişken): "Sunucu adresi ayarlanmamış" · "Uygulamayı şu komutla çalıştırın:" · "flutter run --dart-define-from-file=config/cloud.json"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `StartupScreen` | Açılış kontrolü (`/`): sunucu beklenir, saklı oturum sınanır (FR-06). Kontrol bitince router giriş ekranını veya ana sayfayı açar. |
| `StartupView` | Açılış ekranının görünümü (FR-67); durumu `StartupProvider`'dan okur. Kontrol bitince router hemen geçer, ekran güzel görünsün diye bekletilmez. |
| `StartupStatus` (enum) | — |
| `StartupProvider` | Açılış kontrolü (docs/03 "Sunucunun uyanması" ve "Oturum ve token saklama"): 1. `GET /api/health` çağrılır. 2. `wakeNoticeAfter` (5 sn) içinde cevap yoksa durum `StartupStatus.waking` olur. 3. Üyeler: `StartupProvider({repository, isConfigured, restoreSession, wakeNoticeAfter, timeout})`, `wakeNoticeAfter`, `timeout`, `status`, `error`. <br>`restoreSession`: Saklı oturumu sınar; ağ veya sunucu hatasında AppException fırlatır. <br>`elapsedSeconds`: Kontrol başlayalı geçen saniye (uyanma ekranında gösterilir). <br>`check()`: Kontrolü başlatır; "Tekrar dene" de bunu çağırır. |
| `AppMark` | Uygulamanın kodla çizilen işareti: birbirine bağlı cihazlar. Yanında ad yazar, okuyucu atlar. Üyeler: `AppMark({color, size})`, `color`, `size`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/startup/startup_screen_test.dart` | 4 | ilk 5 sn "bağlanılıyor", sonra "Sunucu uyanıyor" ve geçen saniye (FR-67) · 120 sn'de cevap yoksa hata ve "Tekrar dene" (FR-67) · T16 … dp, %130 yazı: dört durumda taşma yok (FR-67, NFR-05) · adres yoksa nasıl çalıştırılacağı anlatılır (FR-67) |
| `test/providers/startup_provider_test.dart` | 7 | adres ayarlı değilse istek atılmaz: notConfigured (FR-67) · checking → waking → ready (FR-67) · hızlı cevapta beklemeden geçer, uyanma mesajı çıkmaz (FR-67) · süre dolunca network hatası (FR-67) · sunucu hatası error durumuna geçer; Tekrar dene yeni istek atar (FR-67) · sunucu hazır olmadan oturum sınanmaz (FR-06) · oturum sınanırken ağ hatası: error, Tekrar dene mümkün (FR-06) |

- Emülatör: bulutla denendi; uykudaki sunucunun uyanması 75,7 sn ölçüldü.

## 8. Öz denetim listesi

- [ ] İnternetsiz açılışta token korunuyor mu?
- [ ] Kontrol bitince bekleme var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Sunucu 120 sn'den uzun uyanmaz | "Tekrar dene"; 2026-12-29'da bir kez yaklaşık 13 dakika sürdü |

## 10. Sonuç ve sapmalar

- Adım 5'te geçici ekrandı, 8.5'te 30 numaralı ekran oldu.
- Uygulama işareti Adım 14'te yenilendi.
