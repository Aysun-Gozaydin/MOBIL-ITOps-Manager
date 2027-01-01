# Prompt: Rapor · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Dört rapor modeli ve hesapları |
| Gereksinimler | FR-46, FR-47 |
| Dokümanlar | [`docs/modules/reporting.md`](../../../modules/reporting.md) |
| Dosyalar | `lib/models/reports.dart` |
| Commit'ler | `36ccc85`, `8cc16e9` |
| Günlük | Kayıt 16 |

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

<!-- ortak: docs/modules/reporting.md#Veri modelleri -->
### Veri modelleri

Rapor uçları DTO değil `Map` döner; adlar SQL sütunlarının camelCase halidir. Modeller `models/reports.dart` içindedir. Zorunlu sayı eksikse hata olur, 0 yazılmaz.

| Model | Kaynak | Okunan alanlar |
|---|---|---|
| `InventoryReport` | `/reports/inventory` | `assetStatus[]{status, count}`, `categories[]{category, count}`, `departmentDistribution[]{departmentName, usageType, assetCount}` |
| `TicketReport` | `/reports/tickets` | `trend[]{month, opened, resolved}`, `byCategory[]{category, total, open, resolved, avgResolutionHours?}` |
| `MaintenanceReport` | `/reports/maintenance` | `schedule[]{status, overdue, daysUntil}`, `due[]{daysOverdue, hasPendingPlan}` |
| `CostReport` | `/reports/costs` | `byCategory[]{category, purchaseValue, maintenanceCost}`, `topMaintenanceCost[]{assetId, assetTag, brand, model, maintenanceCost}` |

Cevaptaki `warranty`, `workload`, `open`, `repeatedFaults` ve `departmentAssetValue` okunmaz.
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

Backend bazı satırları ham verir; sayım ve sıralama modelde yapılır, grafik yalnızca sayı görür.

### Akış

- **Önce:** `AssetStatus`, `TicketCategory`, `MaintenanceStatus`.
- **Üretir:** dört rapor modeli ve satır sınıfları.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Grafikteki her sayı, denenebilir bir hesaptan gelsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/reporting.md` | "Veri modelleri", "İş kuralları" |

### Veri

- Satırlar SQL görünümlerinden gelir; model toplam, sıralama ve "kişisel / ortak" ayrımını yapar.

### API

- `InventoryReport`, `TicketReport`, `MaintenanceReport`, `CostReport` dört uca birebir karşılık gelir.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.
- Cevapta olmayan durum gerçekten 0'dır ve 0 olarak yazılır.

### Roller ve yetkiler

- `CostReport` yalnızca `ADMIN` oturumunda oluşur.

### Güvenlik

- Modelde kişi bilgisi yoktur; en küçük birim cihaz ve departmandır.

## 5. Adımlar ve onay noktaları

1. Cihaz raporu: durum, kategori, departman, zimmetsiz.
2. Talep raporu: altı ay ve kategoriler.
3. Bakım raporu: geciken, planlanan, periyodik ihtiyaç.
4. Maliyet raporu: kategori ve ilk 10 cihaz.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Bilinmeyen kullanım türü: {…}" · "] as String}-01" · "]} ${row["

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `InventoryReport` | `GET /reports/inventory` (FR-46). Üyeler: `InventoryReport({statuses, categories, departments, unassigned})`, `total`. <br>`statuses`: Emekliler dahil. <br>`categories`: Emekliler hariç. <br>`departments`: Çok cihazı olan birim önce. <br>`unassigned`: Kimseye ve hiçbir birime verilmemiş cihazlar. <br>`countOf(status)`: Cevap yalnızca cihazı olan durumları içerir; olmayan durum gerçekten 0'dır. |
| `TicketReport` | `GET /reports/tickets` (FR-46). Üyeler: `TicketReport({trend, categories})`, `categories`, `total`, `open`. <br>`trend`: Son 6 ay, eskiden yeniye. Son ay henüz bitmemiştir. |
| `MaintenanceReport` | `GET /reports/maintenance` (FR-46). Backend satırları gönderir, sayım burada yapılır. Üyeler: `MaintenanceReport({openCount, overdue, upcoming, planned, inProgress, waiting, dueWithoutPlan, dueWithPlan, notDue})`, `openCount`, `planned`, `inProgress`, `waiting`, `dueWithPlan`, `notDue`, `isTruncated`. <br>`maxScheduleRows`: Backend'in gönderdiği en fazla açık bakım satırı (iş kuralı 6). <br>`overdue`: Tarihi geçmiş planlar; `planned` bunları saymaz. <br>`upcoming`: Önümüzdeki 30 günün planları; `planned` bunları da sayar. <br>`dueWithoutPlan`: Kategorisinin bakım aralığı dolmuş cihazlar. |
| `CostReport` | `GET /reports/costs`; yalnızca ADMIN (FR-47). Üyeler: `CostReport({categories, topAssets})`, `topAssets`, `totalMaintenanceCost`, `totalPurchaseValue`. <br>`categories`: Bakım maliyeti yüksek olan önce. |

**Ayrıntı adları.** Satır türleri kayıttır (`typedef`): `DepartmentAssets` (`name`, `personal`, `shared`), `MonthlyTickets` (`month`, `opened`, `resolved`), `CategoryTickets` (`category`, `total`, `open`), `CategoryCost` (`name`, `purchaseValue`, `maintenanceCost`), `AssetCost` (`assetId`, `tag`, `name`, `cost`).

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/reports_test.dart` | 11 | cihaz raporu cevaptaki değerleri taşır · talep raporu: ay ayın ilk günüdür, ortalama süre boş gelebilir · maliyet raporu bakım maliyetine göre sıralanır · boş listeler hata değildir · ….… eksikse 0 yazılmaz, hata olur · cihaz: toplam emeklileri sayar; birimler toplanıp sıralanır · cevapta olmayan durum 0 sayılır · talep: toplam ve açık, kategorilerin toplamıdır · bakım: geciken plan "Planlandı" içinde sayılmaz; bugün dolan süre geçmiş sayılmaz · 100 satır gelirse liste kesilmiş sayılır · maliyet: toplamlar kategorilerin toplamıdır |

## 8. Öz denetim listesi

- [ ] Geciken plan "Planlandı" içinde iki kez sayılıyor mu? (Beklenen: hayır)
- [ ] Emekli cihaz hangi grafikte sayılıyor, ekranda yazıyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Açık bakım 100'ü geçerse sayım eksik kalır | `isTruncated` ekranda belirtilir |

## 10. Sonuç ve sapmalar

- Adım 12, Parça 4 ve 5'te yazıldı; dört sekmenin değerleri bulutta API ile karşılaştırıldı.
