# Prompt: "Diğer" sayfası

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/more`, `MoreScreen`; yardımcı sayfadır, 32 resmî ekrana sayılmaz |
| Roller | Üç rol; satırlar role göre |
| Gereksinimler | FR-09, FR-49 · NFR-05, NFR-10 · R13, R14 |
| Dokümanlar | [`docs/modules/dashboard.md`](../../modules/dashboard.md) |
| Dosyalar | `lib/screens/more/more_screen.dart`, `lib/screens/more/widgets/pending_users_text.dart`, `lib/core/app_menu.dart` |
| Commit'ler | `958b747`, `cfa7d53`, `fac64f3`, `9c3bd35`, `7187d8a`, `5041971`, `e1d68ac`, `2d7dc26`, `a70998c`, `dd2b5b8`, `6b25196`, `5113ea4`, `852d694`, `0e866ba` |
| Günlük | Kayıt 9 |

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

<!-- ortak: modules/dashboard/module-context.md -->
### Ana sayfada kim ne görür?

| İşlem | Uç (`/api/v1`) | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|---|
| R: kendi özeti | `GET /reports/me` | `reportOwn` | ✔ | ✔ | ✔ |
| R: kurum özeti | `GET /reports/overview` | `reportOverview` | ✔ | ✔ | ✖ 403 |
| R: okunmamış bildirim sayısı | `GET /notifications/unread-count` | `notificationList` | Kendi | Kendi | Kendi |

Uç `can(role, AppAction.reportOverview)` ile seçilir; `EMPLOYEE` için `/reports/overview` hiç çağrılmaz. Modül yalnızca okur: ekleme, güncelleme ve silme yoktur. Backend'de `SecurityConfig` rolü denetler,
`/reports/me` kullanıcı numarasını istekten değil token'dan alır; başkasının özeti istenemez.

### Ana sayfanın verisi

Hepsi `count(*)` sonucudur, `null` gelmez. Eksik alan 0 sayılmaz, hata olur.

| `GET /reports/me` alanı | Tablo ve koşul |
|---|---|
| `myAssets` | `assignments`: çalışan benim, `returned_at` boş |
| `pendingAcknowledgements` | Bunlardan `acknowledged_at` boş olanlar |
| `myOpenTickets` | `support_tickets`: açan benim, durum `OPEN`, `IN_PROGRESS`, `WAITING` |
| `myTotalTickets` | Açtığım bütün talepler |
| `assignedOpenTickets`, `assignedMaintenance`, `unreadNotifications` | Gelir, ana sayfada okunmaz |

| `GET /reports/overview` → `summary` alanı | Tablo ve koşul |
|---|---|
| `totalAssets` | `assets`, emekli hariç |
| `availableAssets`, `assignedAssets`, `maintenanceAssets`, `faultyAssets` | `assets.status` |
| `activeAssignments`, `pendingAcknowledgements` | Açık zimmetler; onay bekleyenler |
| `openTickets`, `urgentOpenTickets`, `unassignedTickets` | Açık talepler; önceliği `HIGH` / `CRITICAL`; atanmamış |
| `overdueMaintenance`, `upcomingMaintenance` | `PLANNED` bakımlar; tarihi geçmiş; 30 gün içinde |

### Ana sayfanın API örnekleri

```json
{"myAssets": 2, "pendingAcknowledgements": 1, "myOpenTickets": 1, "myTotalTickets": 4, "assignedOpenTickets": 0, "assignedMaintenance": 0, "unreadNotifications": 3}
```

`GET /reports/overview` (kullanılan kısım; dıştaki `openTickets` bir listedir, sayı `summary` içindedir):

```json
{"summary": {"totalAssets": 148, "availableAssets": 60, "assignedAssets": 75, "maintenanceAssets": 8, "faultyAssets": 5, "activeAssignments": 80, "pendingAcknowledgements": 4,
 "openTickets": 30, "urgentOpenTickets": 9, "unassignedTickets": 6, "overdueMaintenance": 3, "upcomingMaintenance": 12},
 "ticketTrend": [{"month": "2026-12", "opened": 24, "resolved": 20}]}
```

`GET /notifications/unread-count` → `{"unread": 3}`. Hatalar: 401 ve 403; hatalı giriş alanı olmadığı için 400 ve 409 yoktur.

### Ana sayfanın dosyaları

| Katman | `lib/` altındaki dosyalar |
|---|---|
| Model | `models/dashboard_summary.dart` (`MySummary`, `OrgSummary`) |
| Repository | `repositories/report_repository.dart` (`fetchMySummary`, `fetchOrgSummary`), `notification_repository.dart` |
| Provider | `providers/dashboard_provider.dart` (`DashboardProvider`), `notification_badge_provider.dart` |
| Ekran | `screens/home/home_screen.dart`, `home_content.dart`, `widgets/home_header.dart`, `summary_cards.dart`, `stat_card_grid.dart` |
| Menü ve rota | `core/permissions.dart`, `core/app_menu.dart`, `core/app_router.dart`, `widgets/app_scaffold.dart` |
| Backend | `ReportController`, `ReportService`, `ReportQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/dashboard.md#"Diğer" sayfası -->
### "Diğer" sayfası (`/more`, ekran sayılmaz)

1. Bilgi kartı: ad, e-posta, rol (geçici ana sayfadan taşınır).
2. Role göre satırlar (`05`): Zimmetler (`EMPLOYEE`'de "Zimmetlerim"), Bakımlar, Raporlar, Kullanıcılar, Profil, Ayarlar.
3. "Parolamı değiştir" ve "Çıkış yap" Adım 11'de taşındı: parola Profil'de, çıkış Ayarlar'da; bilgi kartı Profil'i açar (`profile-settings.md`).

Satırlar sayfayı menünün üstüne tam ekran açar; geri oku ve Android geri tuşu gelinen sayfaya döner.
<!-- /ortak -->

<!-- ortak: docs/modules/dashboard.md#Menü -->
### Menü (bütün kök sayfalar)

- 600 dp altında `NavigationBar`, 600 dp ve üstünde solda `NavigationRail`. Öğeler ve sıra aynıdır.
- Sekmeler: Ana sayfa · Cihazlar · Talepler · Bildirimler · Diğer. `EMPLOYEE`'de adlar "Cihazlarım" ve "Taleplerim" olur.
- Sekmeler arasında geçiş geri yığınına eklenmez; her sekme durumunu korur.
- Android geri tuşu sekmenin kökünde Ana sayfaya döner, Ana sayfada uygulamadan çıkar (`05` "Geçiş kuralları").
- Bildirimler ikonunda okunmamış sayısı görünür. 0 ise rozet yoktur, 99'dan büyükse "99+" yazar.
<!-- /ortak -->

<!-- ortak: docs/modules/dashboard.md#Yetkilendirme -->
### Yetkilendirme

**Bölümler ve gereken yetki**

| Bölüm | Rota | Gereken `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|---|
| Ana sayfa | `/home` | `reportOwn` | ✔ | ✔ | ✔ |
| Cihazlar | `/assets` | `assetListOwn` | ✔ | ✔ | ✔ |
| Talepler | `/tickets` | `ticketList` | ✔ | ✔ | ✔ |
| Bildirimler | `/notifications` | `notificationList` | ✔ | ✔ | ✔ |
| Diğer | `/more` | yalnızca oturum | ✔ | ✔ | ✔ |
| Zimmetler | `/assignments` | `assignmentListOwn` | ✔ | ✔ | ✔ |
| Bakımlar | `/maintenance` | `maintenanceView` | ✔ | ✔ | ✖ |
| Raporlar | `/reports` | `reportOverview` | ✔ | ✔ | ✖ |
| Kullanıcılar | `/users` | `userView` | ✔ | ✔ | ✖ |
| Profil | `/profile` | `profileView` | ✔ | ✔ | ✔ |
| Ayarlar | `/settings` | yalnızca oturum | ✔ | ✔ | ✔ |

`redirect` fonksiyonuna `auth.md`'deki kurallardan **sonra** eklenenler (R13):

| Durum | Sonuç |
|---|---|
| Oturum açık, bölüm için `can()` hayır diyor (`/maintenance/5` gibi alt adresler dahil) | `/home` |
| Tanımsız adres | Oturum varsa `/home`, yoksa `/login` |

Alt sayfaların daha dar yetkileri (örnek: `/users/new` yalnızca `ADMIN`) o modülün adımında eklenir.
<!-- /ortak -->

## 1. Rol ve bağlam

Alt menüye sığmayan bölümlerin listesidir. Satırlar `app_menu.dart`'tan gelir; ekran rol karşılaştırmaz.

### Akış

- **Önce:** `permissions.dart`, `app_menu.dart`, `AppScaffold`.
- **Üretir:** `/more` sekmesi.
- **Sonra:** her satır bir modülün kök ekranını menünün üstüne açar; geri tuşu buraya döner.

## 2. Amaç

Kullanıcı yalnızca yetkisi olan bölümleri, tek yerde ve aynı sırada görsün.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/dashboard.md` | ""Diğer" sayfası", "Menü", "Yetkilendirme" |

### Veri

- Kişi kartı oturumdaki kullanıcıdan gelir. Yöneticideki "onay bekliyor" sayısı kullanıcı listesinden hesaplanır.

### API

- Yalnızca `ADMIN`'de `GET /users`; sayı alınamazsa yazı kalkar, hata gösterilmez.

## 4. Kısıtlar

- Yetkisi olmayan bölüm soluk değil, **hiç** gösterilmez.
- Yapılmamış bölüm bırakılmaz.

### Roller ve yetkiler

| Satır | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Zimmetler / Zimmetlerim | Var | Var | Var (kendi) |
| Bakımlar, Raporlar | Var | Var | Yok |
| Kullanıcılar | Var | Var (salt okunur) | Yok |
| Kategoriler | Var | Var | Yok |
| Departmanlar, Denetim kaydı | Var | Yok | Yok |
| Profil, Ayarlar, Yardım, Hakkında | Var | Var | Var |

### Güvenlik

- Menüde görünmemek yetki değildir: rota koruması ve backend ayrıca denetler.

## 5. Adımlar ve onay noktaları

1. Kişi kartı, Profil'e bağlantı.
2. Role göre bölümler (`moreMenuFor`).
3. Onay bekleyen sayısı.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- İçerik yukarıdaki "Diğer" bölümündedir. Yükleme, hata ve boş durumu yoktur; yalnızca sayı sonradan gelir.
- Form ve doğrulama yoktur.
- 600 dp üstünde alt menü yerine yan ray görünür. Her satır tek düğmedir ve en az 48 dp yüksekliktedir.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MoreScreen` | "Diğer" sayfası: alt menüye sığmayan bölümler (FR-09). Üstteki kart Profil'i açar; parola Profil'de, çıkış Ayarlar'dadır. Başvuruları onaylayan rol bekleyenlerin sayısını görür (FR-48). |
| `PendingUsersText` | "Kullanıcılar" satırının altındaki "2 onay bekliyor" yazısı (FR-48). "Diğer" her göründüğünde ve bir hesap değişince yenilenir. Bekleyen yoksa veya sayı alınamazsa yazı çıkmaz, sayfa bozulmaz. |
| `AppSectionMenu` (extension) | Bölümlerin görünen adı, ikonu ve rotası (docs/05 "Role göre menü"). Kimin hangi bölümü göreceği burada değil, `permissions.dart` içinde belirlenir. Üyeler: `route`, `icon`. <br>`label(role)`: Yalnızca kendi kayıtlarını gören rolde ad da bunu söyler ("Cihazlarım"). |
| `sectionsWithList` | Listesi yapılmış bölümler; "Tümünü gör ›" yalnızca bunlarda çıkar. Her modül kendini ekler. |
| `sectionOf(location)` | Adresin ait olduğu bölüm; alt adresler de dahildir (`/maintenance/5` → bakım). Hiçbir bölüme ait değilse null (örnek: `/login`). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/more/pending_users_test.dart` | 4 | T09 yönetici bekleyen sayısını görür; onaydan sonra kalkar (FR-48, FR-49) · T09 sekmeye dönünce sayı tazelenir (FR-48) · T09 sayı alınamazsa yazı yok, sayfa bozulmaz (NFR-01) · T09 … için sayı istenmez (R14) |
| `test/core/app_menu_test.dart` | 3 | T03 … menüsü doğru öğe, ad ve sırada (FR-09) · T04 her rol × her bölüm: yetkisiz olan ana sayfaya gider (R13) · T04 benzer adres bölümün parçası sayılmaz (R13) |

- Emülatör: üç rolün menüsü Adım 7, 11 ve 13'te görüldü.

## 8. Öz denetim listesi

- [ ] `EMPLOYEE`'de yönetim satırı var mı? (Beklenen: hayır)
- [ ] `IT_STAFF`'ta Departmanlar var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Menü ile rota yetkisi ayrışır | İkisi aynı `AppAction` değerini okur; testli |

## 10. Sonuç ve sapmalar

- Parola ve çıkış düğmeleri Adım 11'de Profil ve Ayarlar'a taşındı.
- Geçici `ComingSoonScreen` Adım 13'te silindi.
