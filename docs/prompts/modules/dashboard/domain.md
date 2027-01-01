# Prompt: Ana sayfa · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Özet modelleri, yetki tablosu ve menü |
| Gereksinimler | FR-09 - FR-12, FR-42, FR-76 · R13, R14 |
| Dokümanlar | [`docs/modules/dashboard.md`](../../../modules/dashboard.md) |
| Dosyalar | `lib/models/dashboard_summary.dart`, `lib/core/permissions.dart`, `lib/core/app_menu.dart` |
| Commit'ler | `2fdfe74`, `2bef878`, `958b747`, `7deee7b`, `fd22aed`, `ba25dc7`, `cfa7d53`, `fac64f3`, `9c3bd35`, `02bbfb9`, `7187d8a`, `50ddb37`, `5113ea4`, `49a9145` |
| Günlük | Kayıt 9; eğilim grafiği Kayıt 12 |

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

<!-- ortak: docs/modules/dashboard.md#Veri modelleri -->
### Veri modelleri

İki rapor ucu da DTO sınıfı değil, `Map` döner. JSON adları, SQL sütun adlarının camelCase halidir. Bütün değerler
`count(*)` sonucudur: tam sayıdır ve `null` olmaz.

**`MySummary`** (`models/dashboard_summary.dart`), `GET /reports/me`:

| JSON alanı | Anlamı (SQL'den) | Kullanım |
|---|---|---|
| `myAssets` | İade edilmemiş zimmetlerim | Kart |
| `pendingAcknowledgements` | Bunlardan teslimini onaylamadıklarım | Uyarı kartı |
| `myOpenTickets` | Açtığım talepler: `OPEN`, `IN_PROGRESS`, `WAITING` | Kart |
| `myTotalTickets` | Açtığım bütün talepler | Kart |
| `assignedOpenTickets`, `assignedMaintenance` | Bana atanan açık talep ve bakımlar | Okunmaz: `EMPLOYEE`'ye iş atanmaz |
| `unreadNotifications` | Okunmamış bildirimlerim | Okunmaz: rozet bu sayıyı kendi ucundan alır |

**`OrgSummary`** (aynı dosya), `GET /reports/overview` cevabındaki `summary` nesnesi:

| JSON alanı | Anlamı (SQL'den) |
|---|---|
| `totalAssets` | Emekli (`RETIRED`) olanlar **hariç** cihaz sayısı |
| `availableAssets`, `assignedAssets`, `maintenanceAssets`, `faultyAssets` | Duruma göre cihaz sayısı |
| `openTickets` | `OPEN`, `IN_PROGRESS`, `WAITING` talepler |
| `urgentOpenTickets` | Bunlardan önceliği `HIGH` veya `CRITICAL` olanlar |
| `unassignedTickets` | Bunlardan kimseye atanmamış olanlar |
| `overdueMaintenance` | Durumu `PLANNED`, planlanan tarihi geçmiş bakımlar |
| `upcomingMaintenance` | Durumu `PLANNED`, tarihi bugün ile 30 gün sonrası arasında olan bakımlar |

`summary` içinde olup bu adımda okunmayanlar: `retiredAssets`, `warrantyExpiring`, `warrantyExpired`, `openFaults`, `repeatedFaultAssets`.

`/overview` ayrıca dokuz liste döner: `assetStatus`, `categories`, `departmentDistribution`, `warranty`, `openTickets`,
`maintenanceSchedule`, `repeatedFaults`, `workload`, `ticketTrend`. Bu adımda kullanılmazlar. **Dikkat:** `openTickets` iki
yerde vardır; `summary.openTickets` sayı, dıştaki `openTickets` listedir.

**Okunmamış sayısı:** `GET /notifications/unread-count` → `{ "unread": 3 }`. Tek sayı olduğu için ayrı model yazılmaz.

**`AppSection`** (menüdeki bölümler, `permissions.dart`): `home`, `assets`, `tickets`, `notifications`, `more`,
`assignments`, `maintenance`, `reports`, `users`, `profile`, `settings`.
<!-- /ortak -->

<!-- ortak: docs/modules/dashboard.md#İş kuralları -->
### İş kuralları

1. Menü, rota ve ana sayfa içeriği yalnızca `permissions.dart` üzerinden belirlenir. Ekranda `role == ...` yazılmaz.
2. Ana sayfanın ucu `can(role, reportOverview)` ile seçilir: evet ise `/reports/overview`, hayır ise `/reports/me`. `EMPLOYEE`
   için `/overview` hiç çağrılmaz.
3. Okunmamış sayısı şu anlarda alınır: oturum açılınca (açılıştaki geri yükleme dahil), ana sayfa yenilenince, Bildirimler
   sekmesine girilince ve uygulama arka plandan dönünce. Sürekli sorgulama yapılmaz; pil ve uyuyan sunucu gereksiz yorulmaz.
4. Rozet yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır.
5. Çıkışta rozet sıfırlanır. Eski kullanıcının geç gelen cevabı yeni oturumda gösterilmez.
6. Parola değişimi zorunluyken menü ve rozet yüklenmez (backend bu uçlara 403 döner).
7. Kullanıcı ana sayfayı aşağı çekerek yenilerken hata olursa eski sayılar ekranda kalır, hata SnackBar'da gösterilir.
8. Kayıt değişikliğini repository'ler haber verir (`changes`; listelerin kullandığı bildirimle aynı). Yeni modül kendi
   repository'sini ana sayfaya bağlar. Zamanlayıcı veya sürekli sorgulama yoktur.
9. Kendiliğinden yenileme yalnızca özet ucunu çağırır, rozeti istemez (kural 3'teki "yenilenince" aşağı çekmedir): kullanıcının
   kendi işlemi bildirimi çoğunlukla başkasına üretir.

**Bilinen sınırlar**

- Admin bir kullanıcının rolünü değiştirirse backend yeni rolü hemen uygular, mobil menü ise uygulama yeniden açılınca veya
  yeniden giriş yapılınca değişir. Arada yetkisiz istek 403 alır, veri sızmaz.
- Başka bir kullanıcının yaptığı değişiklik kendiliğinden görünmez; aşağı çekince gelir. Sunucu telefona haber göndermez.
- Uygulama açıkken sunucu uyursa ilk istek 20 sn sınırına takılabilir (`03`) ve "Tekrar dene" görünür.
<!-- /ortak -->

## 1. Rol ve bağlam

Rol farkının tek kaynağı burada yazılır: `AppAction` ne yapılabileceğini, `app_menu.dart` bölümün adını ve adresini söyler.

### Akış

- **Önce:** `UserRole` ve ilk yetki tablosu (Adım 5).
- **Üretir:** `MySummary`, `OrgSummary`, bölümler ve menü.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Menü, rota ve düğmeler aynı yetki tablosundan okunsun; biri değişince diğeri geride kalmasın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/dashboard.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `MySummary` kişinin, `OrgSummary` kurumun sayılarıdır; ikisi de hesaplanmış cevaptır, tablo değildir.

### API

- `GET /reports/me` → `MySummary`; `GET /reports/overview` → `OrgSummary` (`summary` ve `ticketTrend`).

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.
- Ekranda `role == …` yazılmaz; `can(role, action)` sorulur.
- Yeni `AppAction` eklenince `switch` eksikse kod derlenmez.

### Roller ve yetkiler

- `reportOwn` üç rol; `reportOverview` `ADMIN`, `IT_STAFF`.
- Alt menü üç rolde aynı beş sekmedir; "Diğer" içeriği role göre değişir.

### Güvenlik

- `EMPLOYEE` için kurum özeti istenmez; istense 403 döner.

## 5. Adımlar ve onay noktaları

1. İki özet modeli.
2. `AppAction`, `allowedRoles`, `can`.
3. `AppSection`, rota, etiket, ikon; `sectionOf`, `actionForPath`.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Zimmetli cihazın durumu, iade alınınca değişir" · "Durum, bakım kaydı kapatılınca değişir" · "Emekli cihazın durumu değiştirilemez" · "Bakımdaki cihaz devredilemez" · "Arızalı cihaz devredilemez" · "Bu cihaz şu anda devredilemez" · "\n— Kapanış notu: " · "Bakımlar" · "Kullanıcılar" · "Hakkında"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MySummary` | Kullanıcının kendi özeti: `GET /reports/me` (FR-10). Üyeler: `MySummary({assets, pendingAcknowledgements, openTickets, totalTickets})`, `isEmpty`. <br>`assets`: İade edilmemiş zimmetlerim. <br>`pendingAcknowledgements`: Teslimini henüz onaylamadığım zimmetler (`assets` içindedir). <br>`openTickets`: Açtığım, henüz çözülmemiş talepler. <br>`totalTickets`: Açtığım bütün talepler. |
| `OrgSummary` | Kurum özeti: `GET /reports/overview` cevabındaki `summary` nesnesi (FR-11). Üyeler: `OrgSummary({totalAssets, availableAssets, assignedAssets, maintenanceAssets, faultyAssets, activeAssignments, pendingAcknowledgements, openTickets, urgentOpenTickets, unassignedTickets, overdueMaintenance, upcomingMaintenance, openedPerMonth})`, `availableAssets`, `assignedAssets`, `maintenanceAssets`, `faultyAssets`, `openTickets`, `unassignedTickets`, `isEmpty`. <br>`OrgSummary.fromOverview(json)`: Cevabın tamamı: sayılar `summary`, aylık seri `ticketTrend` içindedir. Dıştaki `openTickets` listedir, sayıyla karıştırılmaz. <br>`totalAssets`: Emekli cihazlar hariç. <br>`activeAssignments`: Kapanmamış zimmetler. Sahibi olan bakımdaki cihazlar da sayıldığı için `assignedAssets`'ten büyük olabilir. <br>`pendingAcknowledgements`: Teslimi henüz onaylanmamış olanlar (`activeAssignments` içindedir). <br>`urgentOpenTickets`: Önceliği yüksek veya kritik olan açık talepler. <br>`overdueMaintenance`: Planlanan tarihi geçmiş bakımlar. <br>`upcomingMaintenance`: Önümüzdeki 30 günde planlanan bakımlar. <br>`openedPerMonth`: Son 6 ayda, ay başına açılan talep (FR-76). Son ay henüz tamamlanmamıştır. |
| `AppAction` (enum) | Uygulamadaki bütün işlemler. Her değer docs/06 tablosunda bir satıra karşılık gelir. Üyeler: `assetListAll`, `assetListOwn`, `assetView`, `fiyatsız`, `assetCreate`, `assetUpdate`, `assetChangeStatus`, `assetChangeLocation`, `assetTimeline`, `assignmentListAll`, `assignmentListOwn`, `assignmentView`, `assignmentCreate`, `assignmentAcknowledge`, `assignmentReturn`, `assignmentTransfer`, `ticketList`, `ticketView`, `ticketCreate`, `ticketChoosePriority`, `commentCreate`, `commentDelete`, `diğerleri`, `ticketUpdate`, `ticketAssign`, `ticketChangeStatus`, `maintenanceView`, `maintenanceCreate`, `maintenanceChangeStatus`, `maintenanceUpdate`, `notificationList`, `notificationMarkRead`, `notificationDelete`, `reportOwn`, `reportOverview`, `reportCosts`, `userView`, `userCreate`, `userChangeStatus`, `userChangeRole`, `profileView`, `profileUpdate`, `categoryManage`, `departmentManage`, `auditView`. |
| `allowedRoles(action)` | Bu işlemi hangi roller yapabilir? `switch` bütün değerleri kapsamak zorunda olduğu için yeni bir AppAction eklenip burası unutulursa kod derlenmez. |
| `can(role, action)` | Rol bu işlemi yapabilir mi? Ekranlarda `role == ...` yazılmaz, bu fonksiyon kullanılır. |
| `actionForPath(location)` | Bölümün alt adresinin gerektirdiği işlem (docs/03 "Tek merkezi yetki dosyası"). Genel arama gibi menüde bölümü olmayan adres de buradadır. Null: ayrı bir yetki gerekmez, bölümün kendi yetkisi yeterlidir. |
| `canSeeAssetCosts(role)` | Cihazın fiyat, fatura ve maliyet bilgisini görebilir mi? Backend bu alanları EMPLOYEE'ye boş gönderir; bütün cihazları görebilen roller bunları da görür (FR-16). |
| `selectableStatuses(role, current)` | Elle seçilebilen yeni durumlar (FR-19). "Zimmetli" ve "Bakımda"yı yalnızca sistem atar. |
| `statusLockReason(current)` | Durum elle değiştirilemiyorsa nedeni; değiştirilebiliyorsa null. |
| `canAcknowledge(user, assignment)` | Teslimi yalnızca cihazı alan kişi onaylar; ADMIN başkasının yerine onaylayamaz (FR-25). |
| `canReturn(role, assignment)` | Aktif zimmet her durumda iade alınabilir; cihaz bakımda olsa bile (FR-26). |
| `canTransfer(role, assignment)` | Devir yalnızca cihaz "Zimmetli" iken olur. Bakımdaki cihazın da sahibi olabilir ama backend devrini reddeder (FR-27, iş kuralı 5). |
| `transferLockReason(assignment)` | Aktif zimmetteki cihaz devredilemiyorsa nedeni; devredilebiliyorsa null (iş kuralı 5). |
| `canAssignAsset(role, status, departmentId)` | Yalnızca müsait ve ortak kullanımda olmayan cihaz kişiye zimmetlenir (FR-24, iş kuralı 2). `departmentId` doluysa cihaz departmanın ortak cihazıdır. |
| `nextTicketStatuses(role, current)` | Talebin geçebileceği durumlar (FR-36). Kuralı veritabanı uygular (`fn_tickets_guard`); çözülen talep yeniden işleme alınmaz, kapanan talep hiç değişmez. |
| `canBeAssignedTickets(role)` | Talep yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 4 ve 6). |
| `canDeleteComment(user, comment, status)` | Yorumu yazan veya ADMIN siler; kapalı talepte kimse silemez (FR-33). |
| `maxTicketNote` | Çözüm ve kapanış notunun en fazla uzunluğu (backend `TicketStatusRequest`). |
| `closingNoteLimit(resolutionNote)` | Backend kapanış notunu çözüm notunun sonuna ekler ve birleşimi 1000 karakterde sessizce keser. Sınır kalan yere göre konur ki yazılan kaybolmasın (iş kuralı 3). |
| `AppSection` (enum) | Menüdeki bölümler (docs/modules/dashboard.md "Yetkilendirme"). Adı, ikonu ve rotası `app_menu.dart` içindedir; burada yalnızca yetkisi durur. Üyeler: `home`, `assets`, `tickets`, `notifications`, `more`, `assignments`, `maintenance`, `reports`, `users`, `categories`, `departments`, `audit`, `profile`, `settings`, `help`, `about`. |
| `requiredAction(section)` | Bölümü açmak için gereken işlem. Null: oturum açık olması yeterli. |
| `canOpen(role, section)` | Rol bu bölümü açabilir mi? Menü ve rota koruması aynı fonksiyonu kullanır (FR-09, R13). |
| `tabSections` | Alt menüdeki sekmeler, sırasıyla. |
| `moreSections` | "Diğer" sayfasındaki satırlar, sırasıyla. |
| `bottomMenuFor(role)` | Yardımcı fonksiyon |
| `moreMenuFor(role)` | Yardımcı fonksiyon |
| `AppSectionMenu` (extension) | Bölümlerin görünen adı, ikonu ve rotası (docs/05 "Role göre menü"). Kimin hangi bölümü göreceği burada değil, `permissions.dart` içinde belirlenir. Üyeler: `route`, `icon`. <br>`label(role)`: Yalnızca kendi kayıtlarını gören rolde ad da bunu söyler ("Cihazlarım"). |
| `sectionsWithList` | Listesi yapılmış bölümler; "Tümünü gör ›" yalnızca bunlarda çıkar. Her modül kendini ekler. |
| `sectionOf(location)` | Adresin ait olduğu bölüm; alt adresler de dahildir (`/maintenance/5` → bakım). Hiçbir bölüme ait değilse null (örnek: `/login`). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/dashboard_summary_test.dart` | 5 | T01 MySummary alanları doğru okunur (FR-10) · T01 OrgSummary alanları doğru okunur (FR-11, FR-12) · T01 eksik alan 0 sayılmaz, hata olur (FR-10, FR-11) · T06 MySummary boş: cihaz da talep de yok (NFR-01) · T06 OrgSummary boş: gösterilen bütün sayılar 0 (NFR-01) |
| `test/core/permissions_test.dart` | 2 | tablo bütün AppAction değerlerini bir kez kapsar · …: ADMIN=…, IT_STAFF=…, EMPLOYEE=… |
| `test/core/app_menu_test.dart` | 3 | T03 … menüsü doğru öğe, ad ve sırada (FR-09) · T04 her rol × her bölüm: yetkisiz olan ana sayfaya gider (R13) · T04 benzer adres bölümün parçası sayılmaz (R13) |

- Backend karşılığı: `PermissionMatrixIntegrationTest`.

## 8. Öz denetim listesi

- [ ] Yetki tablosu `docs/06` ile aynı mı?
- [ ] Her sekmenin adı role uygun mu ("Cihazlar" / "Cihazlarım")?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Mobil ve backend yetkisi ayrışır | İki tarafta da tablo testi vardır |

## 10. Sonuç ve sapmalar

- Adım 7'de yazıldı; her modül kendi `AppAction` değerlerini ekledi.
