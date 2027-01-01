# Prompt: Rapor modülü

> Rapor modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Gerçek verili dokuz grafik: Cihazlar, Talepler, Bakım ve Maliyet sekmeleri |
| Gereksinimler | FR-46, FR-47 · K13 - K18 · R05, R07 - R09, R13, R14, R17 |
| Dokümanlar | [`docs/modules/reporting.md`](../../../modules/reporting.md) |
| Dosyalar | `lib/models/reports.dart`, `lib/repositories/report_repository.dart`, `lib/providers/report_provider.dart`, `lib/screens/reports/reports_screen.dart`, `docs/modules/reporting.md` |
| Commit'ler | Adım 12: `36ccc85` (altyapı, iki sekme), `d2bb99c` (Bakım ve Maliyet, Yardım), `8cc16e9` (özet kutuları) |
| Günlük | [Kayıt 16](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`reports-screen.md`](../../screens/reports-screen.md) | Ekranlar | 4 |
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

<!-- ortak: modules/reporting/module-context.md -->
### Raporların veri kaynağı

Modül hiçbir tabloya yazmaz. Backend sayıları `ReportQueryRepository` içindeki SQL ile üretir: `assets`, `asset_categories`, `assignments`, `departments`, `support_tickets`, `maintenance_records`, `warranty_service_records`, `purchases`;
görünümler `v_department_asset_distribution`, `v_maintenance_schedule`, `v_maintenance_due_by_interval`; fonksiyon `fn_asset_total_maintenance_cost`. Alan adları SQL sütunlarının camelCase halidir.

### Raporların API örnekleri

Aynı sırayla `/reports/inventory`, `/reports/tickets`, `/reports/maintenance` ve `/reports/costs` (yalnızca `ADMIN`); her diziden bir satır ve yalnızca okunan alanlar:

```json
[{"assetStatus": [{"status": "ASSIGNED", "count": 62}], "categories": [{"category": "Yazıcı", "count": 19}],
  "departmentDistribution": [{"departmentName": "Muhasebe", "usageType": "PERSONAL", "assetCount": 30}]},
 {"byCategory": [{"category": "HARDWARE", "total": 66, "open": 12, "resolved": 54, "avgResolutionHours": 30.5}], "trend": [{"month": "2026-12", "opened": 21, "resolved": 9}]},
 {"schedule": [{"maintenanceId": 1, "status": "PLANNED", "overdue": true, "daysUntil": -3}], "due": [{"daysOverdue": 12, "hasPendingPlan": false}]},
 {"byCategory": [{"category": "Yazıcı", "purchaseValue": 120000, "maintenanceCost": 28700}],
  "topMaintenanceCost": [{"assetId": 18, "assetTag": "YZ-0018", "brand": "HP", "model": "LaserJet", "maintenanceCost": 20450}]}]
```

`usageType` üç değerlidir: `PERSONAL` (zimmetli), `SHARED` (departmanın ortak cihazı), `UNASSIGNED`.

### Rapor modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/reports.dart` |
| Repository | `lib/repositories/report_repository.dart` |
| Provider | `lib/providers/report_provider.dart` |
| Ekran | `lib/screens/reports/reports_screen.dart` ve `widgets/` (dört sekme, özet kutuları) |
| Grafik | `lib/widgets/charts/` (`fl_chart` yalnızca burada kullanılır) |
| Backend | `ReportController`, `ReportQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#İş kuralları -->
### İş kuralları

1. `IT_STAFF` için "Maliyet" sekmesi yoktur ve `/reports/costs` isteği **hiç gitmez**. Gitse de backend 403 döner (canlıda görüldü).
2. Grafiklerde yalnızca cevaptaki sayılar vardır; eksik seri tahminle doldurulmaz.
3. **Benzer sayılar farklı şeyleri sayar**, bu yüzden kartın altında açıklaması yazar:
   - "Geciken" (9): planlanmış, tarihi geçmiş bakım. "Süresi geçti" (55 = 37 + 18): kategorisinin bakım aralığı dolmuş cihaz; planı olmayabilir.
   - Ç1 emekli cihazları da sayar (151), Ç2 saymaz (138).
4. Maliyet, tamamlanmış ve garanti dışı bakımlar ile ücretli servis kayıtlarının toplamıdır; emekli cihazlar dahildir.
5. `daysOverdue` 0'dan büyükse süre geçmiştir; bugün dolan "gelmedi" sayılır.
6. `schedule` en fazla 100 satır döner. 100 satır gelirse Ç6'nın altında "En eski 100 açık bakıma göre" yazar (canlıda 26).
7. Hiç çözülen talebi olmayan kategoride ortalama süre boş gelir, satırda yazılmaz.
8. Rapor sayfası açılışta ve aşağı çekince yenilenir; kendiliğinden yenilenmez.

**Bilinen kısıtlar**

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Tamamlanan bakımların aylık veya türe göre sayısını veren uç yok | Çizilmez. Toplam, bakım listesinin "Tamamlandı" süzgecinde görünür (74) |
| 2 | Rapor uçlarında tarih aralığı yok | Seçici konmaz |
| 3 | Aylar sunucu saatine (UTC) göre bölünür | Ay sınırındaki birkaç saatlik kayıt komşu ayda sayılabilir |
| 4 | `Map` cevabının tipi derleme zamanında denetlenmez | Model eksik alanda hata verir, testi vardır |
<!-- /ortak -->

## 1. Rol ve bağlam

Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** bakım ekranları (aynı adımın ilk üç parçası) ve bütün önceki modüller.
- **Henüz yok:** `/reports` `ComingSoonScreen` gösteriyor; grafik paketi ve grafik renkleri yok.
- **Backend:** rapor uçları hazır ve testlidir; sayıları SQL hesaplar.

### Akış

- **Önce hazır olmalı:** cihaz, talep ve bakım verisi; `ReportRepository`'nin özet metotları (Adım 7).
- **Bu modül üretir:** `/reports` ekranı ve `lib/widgets/charts/` altındaki grafik bileşenleri.
- **Sonraki adım:** yönetim ekranları (Adım 13).
- **İlişkiler:** maliyet satırından cihaz detayına gidilir; ana sayfadaki eğilim grafiği aynı bileşenleri kullanır.

## 2. Amaç

Yönetici ve BT personeli kurumun durumunu gerçek verili grafiklerden izlesin; her değer renk ve dokunma olmadan da okunabilsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/reporting.md` | "İş kuralları" |
| `docs/05` | Grafik renkleri, responsive kurallar |
| `docs/06` | "Raporlar" yetki tablosu |
| Backend `ReportController` | Dört uç ve alan adları; yalnızca okunur |

### Veri

Modül hiçbir tabloya yazmaz. Backend `assets`, `support_tickets`, `maintenance_records` ve `purchases` verisinden hesaplar; mobil yalnızca toplama ve gruplama yapar.

### API

Dört istek: `GET /reports/inventory`, `GET /reports/tickets`, `GET /reports/maintenance`, `GET /reports/costs`. Sekme ilk açıldığında bir kez istenir.

## 4. Kısıtlar

- Tek yeni paket `fl_chart` 1.3.2'dir ve yalnızca `lib/widgets/charts/` içinde kullanılır.
- Backend cevabında olmayan sayı çizilmez; `lib/` altına örnek veri girmez.
- `backend/`, `database/` ve `docs/00` değişmez.
- Ekranda `role == ...`, renk kodu ve sabit `fontSize` yazılmaz.

### Roller ve yetkiler

- `ADMIN`: dört sekme.
- `IT_STAFF`: "Maliyet" dışındaki üç sekme; `GET /reports/costs` isteği hiç atılmaz.
- `EMPLOYEE`: erişimi yoktur; menüde görmez, adresten ana sayfaya döner, istekte 403 alır.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): `inventory`, `tickets`, `maintenance` Y Y N · `costs` Y N N.

### Güvenlik

- Maliyet yetkisi `reportCosts` ile sorulur, backend ayrıca 403 döner.
- Rapor cevabı telefonda saklanmaz.

## 5. Adımlar ve onay noktaları

1. **Parça 4: rapor altyapısı, Cihazlar ve Talepler (FR-46).** Paketi ekle, `pubspec.lock` farkında yalnızca `fl_chart` ve `equatable` olduğunu gör; modeller, repository, provider, grafik bileşenleri, Ç1 - Ç5. Test: T14, T15, T16, T19; T17, T18, T20'nin bu iki sekmesi; G15.
2. **Parça 5: Bakım ve Maliyet, Yardım (FR-46, FR-47, FR-69).** Ç6 - Ç9, role göre sekme, yardım soruları. Test: T17, T18, T20'nin kalanı; G16.
3. **DUR 2:** dört sekmenin açık ve koyu görüntüsünü göster; onaysız emülatöre geçme.
4. **Emülatör:** E6 (`IT_STAFF`, üç sekme, değerler API ile karşılaştırılır) ve E7 (`ADMIN`, maliyet). Giriş ve parola kuralları `../maintenance/README.md` bölüm 5'tedir.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

`ReportsScreen` (`/reports`) tek ekrandır; sekmeler birbirinden bağımsız yüklenir ve birinin hatası diğerini etkilemez. Her sekmede dört durum vardır. Ayrıntı: [`reports-screen.md`](../../screens/reports-screen.md).

**Kodda geçen diğer metinler** ({…}: değişken): "Bilinmeyen kullanım türü: {…}" · "] as String}-01" · "]} ${row["

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar, `lib/widgets/charts/`, bölüm 7'deki testler ve `docs/screenshots/adim12-*.png`.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `InventoryReport` | `GET /reports/inventory` (FR-46). Üyeler: `InventoryReport({statuses, categories, departments, unassigned})`, `total`. <br>`statuses`: Emekliler dahil. <br>`categories`: Emekliler hariç. <br>`departments`: Çok cihazı olan birim önce. <br>`unassigned`: Kimseye ve hiçbir birime verilmemiş cihazlar. <br>`countOf(status)`: Cevap yalnızca cihazı olan durumları içerir; olmayan durum gerçekten 0'dır. |
| `TicketReport` | `GET /reports/tickets` (FR-46). Üyeler: `TicketReport({trend, categories})`, `categories`, `total`, `open`. <br>`trend`: Son 6 ay, eskiden yeniye. Son ay henüz bitmemiştir. |
| `MaintenanceReport` | `GET /reports/maintenance` (FR-46). Backend satırları gönderir, sayım burada yapılır. Üyeler: `MaintenanceReport({openCount, overdue, upcoming, planned, inProgress, waiting, dueWithoutPlan, dueWithPlan, notDue})`, `openCount`, `planned`, `inProgress`, `waiting`, `dueWithPlan`, `notDue`, `isTruncated`. <br>`maxScheduleRows`: Backend'in gönderdiği en fazla açık bakım satırı (iş kuralı 6). <br>`overdue`: Tarihi geçmiş planlar; `planned` bunları saymaz. <br>`upcoming`: Önümüzdeki 30 günün planları; `planned` bunları da sayar. <br>`dueWithoutPlan`: Kategorisinin bakım aralığı dolmuş cihazlar. |
| `CostReport` | `GET /reports/costs`; yalnızca ADMIN (FR-47). Üyeler: `CostReport({categories, topAssets})`, `topAssets`, `totalMaintenanceCost`, `totalPurchaseValue`. <br>`categories`: Bakım maliyeti yüksek olan önce. |
| `ReportRepository` | Rapor uçları (`/api/v1/reports`): ana sayfa özetleri ve Raporlar ekranı. Üyeler: `ReportRepository(_api)`, `fetchTickets()`, `fetchMaintenance()`. <br>`fetchMySummary()`: Kullanıcının kendi özeti; bütün roller çağırabilir (FR-10). <br>`fetchOrgSummary()`: Kurum özeti; yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır (FR-11). <br>`fetchInventory()`: Cihaz, talep ve bakım raporları; yalnızca ADMIN ve IT_STAFF (FR-46). <br>`fetchCosts()`: Yalnızca ADMIN; IT_STAFF 403 alır (FR-47). |
| `ReportProvider` | Raporlar ekranında tek sekmenin durumu. Her sekme kendi örneğini kullanır, böylece birinin hatası diğerini etkilemez (K17). Üyeler: `ReportProvider({_fetch, _isEmpty})`, `status`, `error`. <br>`report`: `status` `data` iken doludur. <br>`load()`: İlk yükleme ve "Tekrar dene". <br>`refresh()`: Aşağı çekerek yenileme. Hata olursa eski grafikler kalır ve hata döner. |
| `ReportsScreen` | Ekran 17: gerçek verili raporlar (FR-46, FR-47). Her sekme verisini ilk açıldığında ister. |

**Ayrıntı adları.** Satır türleri kayıttır (`typedef`): `DepartmentAssets` (ad, kişisel, ortak), `MonthlyTickets` (ay, açılan, çözülen), `CategoryTickets` (kategori, toplam, açık), `CategoryCost` (ad, satın alma, bakım), `AssetCost` (numara, etiket, ad, tutar).

## 7. Kabul kriterleri ve test planı

- FR-46: K13, K15 (T14, T15, T18; E6). FR-47: K13, K14 (T14, T16, T17, T18; E6, E7).
- R13, R14: K14 (T16, T17). NFR-01, NFR-05, NFR-10, NFR-11: K15 - K18 (T17, T18, T19, T20, G15, G16).

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/reports_test.dart` | 11 | cihaz raporu cevaptaki değerleri taşır · talep raporu: ay ayın ilk günüdür, ortalama süre boş gelebilir · maliyet raporu bakım maliyetine göre sıralanır · boş listeler hata değildir · ….… eksikse 0 yazılmaz, hata olur · cihaz: toplam emeklileri sayar; birimler toplanıp sıralanır · cevapta olmayan durum 0 sayılır · talep: toplam ve açık, kategorilerin toplamıdır · bakım: geciken plan "Planlandı" içinde sayılmaz; bugün dolan süre geçmiş sayılmaz · 100 satır gelirse liste kesilmiş sayılır · maliyet: toplamlar kategorilerin toplamıdır |
| `test/repositories/report_repository_test.dart` | 2 | T16 GET /reports/… (FR-46, FR-47) · T16 /reports/…: 403 yetki, bozuk cevap sunucu hatası olur (NFR-04) |
| `test/screens/reports/reports_screen_test.dart` | 19 | sekme ilk açılışta bir kez istenir, geri dönünce yeniden istenmez · bir sekmenin hatası diğerini etkilemez, "Tekrar dene" yalnızca onu ister · yüklenirken iskelet görünür · hiç kayıt yoksa boş durum çizimi ve "Yenile" · aşağı çekince yalnızca açık sekme yenilenir; hatada eski grafikler kalır (NFR-02) · T18 özet kutuları: Cihazlar ve Talepler; değerler sekmenin tek isteğinden gelir (FR-46, K13) · Ç1 - Ç3: her ad ve değer yazıyla ve ekran okuyucuda; sıfır olan satır da yazılır · çubukların uzunluğu değerle orantılı, ölçek ortaktır · Ç5: açık, çözülen ve ortalama süre; süresi olmayan yazılmaz · Ç4: aya dokununca değerleri yazar; tablo aynı on iki sayıyı verir · yalnızca bir grafiğin değerleri 0 ise kartında yazar · IT_STAFF: "Maliyet" yok ve isteği hiç gitmez · ADMIN: "Maliyet" var, isteği sekme açılınca gider · Ç6, Ç7: sayılar ve kapsam notları · Ç6: 100 satır gelirse sınır yazar · Ç8, Ç9: tutarlar; satır cihaz detayını açar · … × …, yazı ×…: taşma yok · tablette iki sütun, telefonda tek sütun · animasyonlar kapalıyken grafik beklemeden çizilir (NFR-12) |

## 8. Öz denetim listesi

- [ ] Emülatörde okunan değerler API cevabıyla aynı mı?
- [ ] `lib/` altında elle yazılmış grafik verisi var mı? (Beklenen: hayır)
- [ ] `IT_STAFF` oturumunda `/reports/costs` isteği gidiyor mu? (Beklenen: hayır)
- [ ] Her grafiğin değeri renk ve dokunma olmadan okunabiliyor mu?
- [ ] Grafik renkleri iki temanın gerçek yüzeyinde ölçüldü mü?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| `fl_chart` yazıları %130'da taşar | Ad ve değer Flutter yazısıdır, paket yalnızca çubuk çizer; T20 |
| `fl_chart` ekran okuyucuya bilgi vermez | Çizim gizlenir, satırlar etiketlenir; T18 |
| Yatay çubuk satırlarla hizalanmaz | Her satır kendi çubuğunu taşır, üst sınır ortaktır |

## 10. Sonuç ve sapmalar

- Tarih 2026-12-28. Adımın sonunda 1024 test (76 golden) geçti; `8cc16e9` CI'da yeşildi.
- **E6:** üç sekmenin değerleri API ile aynı, "Maliyet" yok; Ç4'te aya dokununca açılan ve çözülen sayısı, tablo görünümünde aynı değerler. **E7:** maliyet toplamları E0 ile aynı; Ç9 satırı cihaz detayını açtı.
- **Sapma, Ç4'te dokunma:** değer sütunun üstünde değil grafiğin altında yazar; `fl_chart` kutusu yazı boyutuyla büyümez ve ekran okuyucu okuyamaz.
- **Sapma, yatay çubuklar:** tek grafik yerine her satır kendi `BarChart`'ını taşır; iki satıra inen adda çubuk kaymaz.
- **Sapma, büyük yazı:** yazı %115'ten büyükse çubuk adın altına iner.
- **Sapma, golden:** 6 yerine 10 görüntü. **Özet satırı:** DUR 2'de kullanıcı isteğiyle özet kutusu oldu (`report_kpis.dart`), ek istek yok.
- `IT_STAFF`'ta maliyet isteğinin gitmediği testlidir; emülatörde ağ trafiği ayrıca izlenmedi.
