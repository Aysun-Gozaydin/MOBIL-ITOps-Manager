# Prompt: Ekran 4 · Ana sayfa

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/home`, `HomeScreen`: selamlama, arama çubuğu, hızlı işlemler, role göre özet kartları |
| Roller | `EMPLOYEE`: kendi özeti · `ADMIN`, `IT_STAFF`: kurum özeti |
| Gereksinimler | FR-10 - FR-12, FR-42, FR-72 - FR-76 · NFR-01, NFR-02, NFR-05 · AC-29, AC-31 · R06, R08, R14 |
| Dokümanlar | [`docs/modules/dashboard.md`](../../modules/dashboard.md), [`docs/modules/design-system.md`](../../modules/design-system.md) "Premium eki" |
| Dosyalar | `lib/screens/home/home_screen.dart`, `home_content.dart`, `widgets/home_header.dart`, `summary_cards.dart`, `stat_card_grid.dart` |
| Commit'ler | `83a5978` (kartlar), `c30a1b0` (kart filtresi), `9c3bd35`, `f4b3e83` (yeni tasarım), `7187d8a`, `426cc3b` (talepler), `a74921d` (kendiliğinden yenileme), `5041971` (zimmet), `a70998c`, `8e15d1f` (bakım), `49a9145` (genel arama) |
| Günlük | Kayıt 9, 12 |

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

## 1. Rol ve bağlam

Flutter geliştiricisi olarak çalışıyorsun. Giriş ve oturum hazır; girişten sonra açılan geçici sayfanın yerine gerçek ana sayfa yazılır.

### Akış

- **Önce hazır olmalı:** `AuthProvider.user` (ad ve rol), `ReportRepository`, `DashboardProvider`, `can()`, menü iskeleti (`AppScaffold`).
- **Bu ekran üretir:** girişten sonraki ilk sayfa ve bölümlere kısa yol.
- **Sonraki:** kartlar Adım 7'de listeleri filtresiz açtı; her modül kendi listesi bitince kartını filtreye, işlemini hızlı işlemlere bağladı (cihaz Adım 8, talep 9, zimmet 10, bakım 12).
- **İlişkiler:** cihaz, talep, zimmet ve bakım repository'lerinin `changes` bildirimi sayıları yeniler.

## 2. Amaç

Kullanıcı uygulamayı açınca kendisini ilgilendiren sayıları görsün ve tek dokunuşla ilgili listeye gitsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/modules/dashboard.md` | "4. Ana sayfa", "Kendiliğinden yenileme", iş kuralları 1, 2, 7 - 9 |
| `docs/modules/design-system.md` | P1 - P5: arama çubuğu, selamlama, hızlı işlemler, kart, mini grafik |
| `backend/.../repository/query/ReportQueryRepository.java` | `mySummary`, kurum özeti, `ticketTrend` |

### Veri

- **Çalışan:** `assignments` (kendi açık zimmetleri), `support_tickets` (kendi açtıkları). Hiçbir tabloya yazılmaz, kayıt silinmez.
- **Yönetici ve BT:** `assets`, `assignments`, `support_tickets`, `maintenance_records` sayıları ve son altı ayda açılan talepler.
- Zimmet iade edilince "Cihazlarım" sayısı, talep çözülünce "Açık taleplerim" sayısı azalır; "Tüm taleplerim" azalmaz.

### API

| Rol | İstek | Okunan alanlar |
|---|---|---|
| `EMPLOYEE` | `GET /reports/me` | `myAssets`, `pendingAcknowledgements`, `myOpenTickets`, `myTotalTickets` |
| `ADMIN`, `IT_STAFF` | `GET /reports/overview` | `summary` ve `ticketTrend[].opened` |
| Hepsi | `GET /notifications/unread-count` | `unread` (menüdeki rozet) |

Parametre ve gövde yoktur. 401'de giriş ekranına dönülür; 403, 5xx ve ağ hatasında Türkçe mesaj ve "Tekrar dene" çıkar.

## 4. Kısıtlar

- Çalışan için ayrı ekran sınıfı yazılmaz; `HomeScreen` tektir, içerik `DashboardProvider`'ın döndürdüğü özete göre değişir.
- Zamanlayıcı ve sürekli sorgulama yoktur.
- Sayı, selam veya grafik için tahmini değer yazılmaz; veri gelmediyse boş bırakılır.

### Roller ve yetkiler

| Öğe | Yetki | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| Kartlar | `reportOverview` / `reportOwn` | Kurum | Kurum | Kendi |
| Arama çubuğu | `assetListAll` | "Cihaz, talep, etiket ara…" → `/search` | Aynı | "Cihaz etiketi ara…" → okutma ekranının elle yazma alanı |
| QR simgesi, "QR okut" | `assetView` | ✔ | ✔ | ✔ |
| "Cihaz ekle" | `assetCreate` | ✔ | ✔ | ✖ |
| "Talep aç" | `ticketCreate` | ✔ | ✔ | ✔ |
| "Zimmetle" | `assignmentCreate` | ✔ | ✔ | ✖ |
| "Bakım planla" | `maintenanceCreate` | ✔ | ✔ | ✖ |
| Özet satırı | rol | Açık talep · geciken bakım | Acil talep · atanmamış talep | Cihaz · açık talep |

Bu ekrandan kayıt eklenmez, değiştirilmez ve silinmez. Backend: `GET /reports/me` Y Y Y, `GET /reports/overview` Y Y N. Rota: `/home` `reportOwn` ister, üç role de açıktır; yetkisiz adreslerin yönlendiği sayfa da budur.

### Güvenlik

- Çalışana kurum sayıları hiç gönderilmez; gizleme ekranda değil, istek yapılmayarak ve backend'de 403 ile sağlanır.
- `/reports/me` kimin özeti olduğunu token'dan okur.
- Maliyet hiçbir rolde ana sayfada yoktur.
- Özet telefona kaydedilmez: internet yokken ana sayfa hata ve "Tekrar dene" gösterir. Çıkışta rozet sıfırlanır.

## 5. Adımlar ve onay noktaları

1. `HomeScreen`: `DashboardProvider`'ı rol ve dört `changes` bildirimiyle kurar, `load()` çağırır.
2. `HomeHeader`, `HomeQuickActions`, altında `AsyncView` içinde `MySummaryCards` veya `OrgSummaryCards`.
3. Aşağı çekme (`AppRefresh`): rozet ve özet yenilenir; hatada eski sayılar kalır, mesaj kısa görünür.
4. Görünürlük: `TickerMode` ile `setVisible`; kayıt değiştiyse dönüşte **bir** istek gider.

Kartın hedefi dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

**Başlık** (`GradientHeader`): avatar, "{selam}, {ad}", altında "{rol} · {tarih}" ve özet satırı.

| Saat | Selam |
|---|---|
| 05.00 - 11.59 | "Günaydın" |
| 12.00 - 17.59 | "İyi günler" |
| Diğer | "İyi akşamlar" |

Özet satırı: çalışanda "{n} cihaz · {n} açık talep", ikisi de 0 ise "Kayıtlı cihaz veya açık talep yok"; diğerlerinde ikisi de 0 ise "Bekleyen iş yok". Yüklenirken yerinde iskelet, hatada boş.

**Hızlı işlemler** (`QuickActions`): başlık "Hızlı işlemler". İkiden az işlem varsa bölüm gösterilmez. Çalışanda "QR okut" ve "Talep aç".

**Çalışanın kartları**

| Kart | Sayı | Açıklama | Dokununca |
|---|---|---|---|
| Uyarı, en üstte, yalnızca sayı 0'dan büyükse | `pendingAcknowledgements` | "{n} cihaz teslim onayınızı bekliyor" | `/assignments?filter=pending` |
| "Cihazlarım" | `myAssets` | "Üzerinize zimmetli" | `/assets` |
| "Açık taleplerim" | `myOpenTickets` | "Henüz çözülmemiş" | `/tickets`, çözülmemiş filtresiyle |
| "Tüm taleplerim" | `myTotalTickets` | "Açtığınız bütün talepler" | `/tickets`, filtresiz |

**Yönetici ve BT kartları**

| Başlık | Kart → açıklama | Hedef |
|---|---|---|
| Cihazlar | "Toplam cihaz" → "Emekli hariç"; "Müsait" → "Boştaki ve ortak cihazlar"; "Zimmetli" → "Kullanımda olan cihazlar"; "Bakımda" → "Bakımı süren cihazlar"; "Arızalı" → "Onarım bekleyen cihazlar" | `/assets`, aynı durum filtresiyle |
| Zimmet | "Aktif zimmet" → "Bakımdaki cihazlar dahil", varsa "{n} teslim onayı bekliyor" | `/assignments`, aktif |
| Talepler | "Açık talep" → altı aylık mini grafik (yoksa "Henüz çözülmemiş"); "Acil talep" → "Yüksek veya kritik öncelikli"; "Atanmamış talep" → "Sorumlusu belli değil" | `/tickets`, aynı filtreyle |
| Bakım | "Geciken bakım" → "Planlanan tarihi geçmiş"; "Yaklaşan bakım" → "30 gün içinde" | `/maintenance`, aynı süzgeçle |

Her başlığın sağında "Tümünü gör" vardır. Arızalı, acil ve geciken kartları sayı 0'dan büyükse uyarı rengi alır. Kartın tamamı düğmedir.

| Durum | Görünüm |
|---|---|
| Yükleniyor | `StatCardGridSkeleton`; menü ve başlık kullanılabilir |
| Hata | Türkçe mesaj ve "Tekrar dene" |
| Boş, çalışan (`myAssets` ve `myTotalTickets` 0) | "Üzerinize kayıtlı cihaz veya talep yok" ve "Yenile" |
| Boş, diğerleri | "Kurumda henüz kayıt yok" ve "Yenile" |
| Kendiliğinden yenileme | İskelet yok; eski sayı yenisine sayarak geçer. Hata gösterilmez, sonraki dönüşte yeniden denenir |

**Form ve doğrulama yoktur.** Arama çubuğu yazı almaz, yalnızca ilgili ekranı açar.

**Yerleşim:** kartlar 600 dp altında 2, 600 - 899 dp'de 3, 900 dp ve üstünde 4 sütun; son satırda kalan kart satırı doldurur. Yükseklik sabit değildir, %130 yazıda kart uzar. Telefonda alt menü, tablette yan ray.

**Ekran okuyucunun okuduğu işlemler** (`StatCard.openLabel`): "Cihazlarımın listesini aç", "Açık taleplerimin listesini aç", "Bütün taleplerimin listesini aç" · "Bütün cihazların listesini aç", "Müsait cihazların listesini aç", "Zimmetli cihazların listesini aç",
"Bakımdaki cihazların listesini aç", "Arızalı cihazların listesini aç" · "Aktif zimmetlerin listesini aç" · "Açık taleplerin listesini aç", "Acil taleplerin listesini aç", "Atanmamış taleplerin listesini aç" · "Geciken bakımların listesini aç",
"Yaklaşan bakımların listesini aç". Mini grafiğin adı "Son 6 ayda açılan"dır.

**Erişilebilirlik:** kart tek düğme olarak okunur ve işlemi söyler; uyarı rengi yanında başlık yazılıdır; QR simgesinin ipucu "QR / barkod okut"; animasyonlar kapalıysa sayı doğrudan yazılır.

## 6. Beklenen çıktı biçimi

Özet kutusundaki beş dosya ve aşağıdaki testler. Sohbette telefon ve tablet görüntüsü gösterilir.

### Kod

| Dosya | Sınıf ve fonksiyonlar |
|---|---|
| `home_screen.dart` | `HomeScreen` |
| `home_content.dart` | `Clock`, `greetingFor`, `headerDetails`, `summaryLine`: widget'sız, saat dışarıdan verilir |
| `widgets/home_header.dart` | `HomeHeader`, `HomeQuickActions` |
| `widgets/summary_cards.dart` | `MySummaryCards`, `OrgSummaryCards` |
| `widgets/stat_card_grid.dart` | `StatCardGrid`, `StatCardGridSkeleton` |
| Ortak | `StatCard`, `AppCard`, `GradientHeader`, `AppSearchBar.link`, `QuickActions`, `SectionHeader`, `InitialsAvatar`, `TitlelessPage`, `AppRefresh` |
| Provider | `DashboardProvider`: `status`, `error`, `mine`, `organization`, `load()`, `refresh()`, `setVisible()` |
| Model | `MySummary` (`assets`, `pendingAcknowledgements`, `openTickets`, `totalTickets`, `isEmpty`), `OrgSummary` (`summary` alanları, `openedPerMonth`, `isEmpty`) |

Kartın hedefi filtreli açılacaksa `AssetListRequest` veya `TicketListRequest` kullanılır; alt menüdeki bölüme `go`, diğerine `push` ile gidilir.

**Ayrıntı adları.** Sayfa `didChangeDependencies` içinde `TickerMode` değerine bakar: başka sekme açıkken veya üstte tam sayfa varken görünmez sayılır ve bunu `setVisible` ile provider'a bildirir.

## 7. Kabul kriterleri ve test planı

| Tür | Dosya | Denenen |
|---|---|---|
| Birim | `test/models/dashboard_summary_test.dart` | T01: alanlar, eksik alan hatası, boş özet |
| Ekran | `test/screens/home/home_screen_test.dart` | T05: çalışan yalnızca `/reports/me` çağırır · T06: dört durum · T07: yenileme · T08: teslim uyarısı · T09: kart hedefi · T10: rozet · T11, T12: genişlikler ve %130 yazı |
| Ekran | `home_auto_refresh_test.dart` | T15, T16: dönüşte tek istek, hata sessiz |
| Ekran | `home_asset_filter_test.dart` | T13: karttan filtreli liste |
| Ekran | `home_premium_test.dart` | T19, T25 - T28: arama çubuğu, selam, hızlı işlemler, mini grafik |
| Golden | `test/golden/images/ana-sayfa-*.png` | Telefon ve tablet, açık ve koyu |
| Erişilebilirlik | `test/accessibility/` | Üç rolle ana sayfa |
| Uçtan uca | `integration_test/roles_test.dart` | Giriş, arama çubuğundan cihaz bulma, yetkisiz adresten ana sayfaya dönüş |
| Emülatör | `docs/modules/dashboard.md` E1 - E6 | Üç rol, buluttan gelen sayılar, internet kapalı, tablet genişliği |

- **FR-10:** çalışan kendi dört sayısını görür. **FR-11:** yönetici ve BT kurum sayılarını görür. **FR-12:** her kart doğru listeyi açar.

## 8. Öz denetim listesi

- [ ] Çalışan oturumunda `/reports/overview` çağrılıyor mu? (Beklenen: hayır)
- [ ] Eksik alan "0" olarak görünüyor mu? (Beklenen: hayır, hata)
- [ ] Kayıt değişmeden sekme değiştirince istek gidiyor mu? (Beklenen: hayır)
- [ ] Teslim uyarısı yalnızca sayı 0'dan büyükken mi çıkıyor?
- [ ] 360 dp'de %130 yazıyla taşma var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| `openTickets` cevapta iki yerdedir (sayı ve liste) | Sayı `summary` içinden okunur; T01 |
| "Zimmetli" ile "Aktif zimmet" farklı çıkar | Bakımdaki cihazın da sahibi olabilir; kart açıklaması bunu yazar |
| İstek sürerken kayıt değişir | İstek bitince bir istek daha; T16 |
| Başkasının değişikliği kendiliğinden gelmez | Aşağı çekince gelir; sunucu telefona haber göndermez |

## 10. Sonuç ve sapmalar

- Adım 7'de üç rolle bulutta denendi; 202 test geçti. Kendiliğinden yenileme 2026-12-27'de emülatörde denendi.
- **Değişenler:** ilk sürümdeki düz kartlar Adım 8.5'te yenilendi; zimmet ve bakım bağlantıları kendi adımlarında eklendi.
- **Denenmeyen:** demo hesapların kaydı olduğu için boş durum ve 99'dan büyük rozet yalnızca otomatik testlidir.
