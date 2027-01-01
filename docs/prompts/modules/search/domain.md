# Prompt: Genel arama · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Genel aramanın kullandığı modeller |
| Gereksinimler | FR-71 |
| Dokümanlar | [`docs/modules/search.md`](../../../modules/search.md) |
| Dosyalar | `lib/models/page_result.dart`, `lib/models/asset.dart`, `lib/models/ticket.dart`, `lib/models/assignment.dart`, `lib/models/maintenance.dart` |
| Commit'ler | `55025e7`, `02bbfb9`, `50ddb37`, `e1c2f34`, `8e15d1f`, `f1ae5b2`, `28d0430` |
| Günlük | Kayıt 17 |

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

<!-- ortak: modules/search/module-context.md -->
### Aramanın verisi

Yeni tablo ve yeni uç yoktur. Dört liste ucu aynı metinle çağrılır; sonuçlar `assets`, `support_tickets`, `assignments` ve `maintenance_records` tablolarından gelir, hiçbirine yazılmaz.

### Aramanın API örnekleri

`GET /assets?q=LT-0136&size=5&page=0` ve aynı parametrelerle `/tickets`, `/assignments`, `/maintenance`. Dördü de aynı sayfa biçimini döner; satırların alanları kendi modülünün modelidir (`AssetListItem`, `TicketItem`, `Assignment`, `MaintenanceItem`):

```json
{"content": [{"assetId": 285, "assetTag": "LT-0136"}], "page": 0, "size": 5, "totalElements": 1, "totalPages": 1}
```

`EMPLOYEE` `/assets`, `/assignments` ve `/maintenance` uçlarında 403 alır.

### Aramanın dosyaları

| Katman | Dosyalar |
|---|---|
| Provider | `lib/providers/search_provider.dart` |
| Ekran | `lib/screens/search/search_screen.dart`, `lib/screens/search/widgets/search_group_card.dart` |
| Kullanılan | Dört modülün repository'leri ve liste satırları |
| Backend | `AssetQueryRepository`, `TicketQueryRepository`, `AssignmentQueryRepository`, `MaintenanceQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/search.md#Veri modelleri -->
### Veri modelleri

Yeni backend modeli yoktur; `Asset`, `Ticket`, `Assignment` ve `MaintenanceItem` kullanılır. `SearchGroup<T>`: ilk 5 kayıt, toplam sayı, yükleniyor / hata durumu.
<!-- /ortak -->

<!-- ortak: docs/modules/search.md#İş kuralları -->
### İş kuralları

1. En az 2 karakterde, yazma durduktan 400 ms sonra aranır (cihaz listesiyle aynı süre).
2. Dört istek birlikte gider (`size=5`); her grup kendi cevabı gelince görünür.
3. Yeni arama başlayınca eskisinin geç gelen cevabı gösterilmez.
4. Metin baştaki ve sondaki boşluktan arındırılır; aynı metin yeniden aranmaz.
5. Sonuçlar kapalı talepleri, geçmiş zimmetleri ve emekli cihazları da içerir; durum etiketi ayırt eder.

**Bilinen kısıtlar**

- Kullanıcı, kategori ve departman uçları `q` almaz; genel aramada çıkmazlar.
- Arama alanları uçlara göre farklıdır. "monitör" talep başlıklarında bulunur ama "Monitör" kategorisindeki cihazları getirmez, çünkü cihaz araması
  kategori adına bakmaz (canlıda 11 talep, 0 cihaz). Bakım, cihaz modelinde aramaz. Kutunun altındaki yazı bu yüzden kategori demez.
<!-- /ortak -->

## 1. Rol ve bağlam

Bu modül için yeni model **yazılmadı**. Dosya, hangi hazır modellerin neden yettiğini anlatır.

### Akış

- **Önce:** dört modülün modelleri.
- **Üretir:** yeni dosya yok; `PageResult` ile dört satır modeli yeniden kullanılır.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Arama sonucu, listedeki satırla aynı nesneden çizilsin; iki ayrı görünüm oluşmasın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/search.md` | "Veri modelleri", "İş kuralları" |

### Veri

- Gruplar `AssetListItem`, `TicketItem`, `Assignment`, `MaintenanceItem` taşır.

### API

- Dört uç da `PageResult` döner; `totalElements` grup başlığındaki toplamdır.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.

### Roller ve yetkiler

- Modelde rol farkı yoktur; ekran `EMPLOYEE`'ye kapalıdır.

### Güvenlik

- Arama geçmişi için model veya kayıt yoktur.

## 5. Adımlar ve onay noktaları

1. Dört satır modelinin yeterli olduğunun doğrulanması.
2. Toplamın `totalElements`'ten okunması.

Yeni bir alan gerekiyorsa önce **DUR** ve ilgili modülün dokümanını güncelle.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Az önce açıldı" · "{…} ${isDays ? " · "} açık" · "sonuçlandı" · "1 saatten kısa sürede {…}" · "Talep açıldı" · "Teslim bekliyor" · "Teslim alındı" · "İade edildi"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `PageResult` | Sayfalı liste cevabı (backend `PageResponse`). `page` 0'dan başlar. Üyeler: `PageResult({content, page, size, totalElements, totalPages})`, `content`, `page`, `size`, `totalPages`, `hasNext`. <br>`totalElements`: Bütün sayfalardaki toplam kayıt sayısı. |
| `AssetListItem` | Liste satırı: `GET /assets` ve `GET /assets/my` (FR-13, FR-14). Üyeler: `AssetListItem({id, assetTag, categoryId, categoryName, specType, brand, model, status, physicalCondition, warrantyState, serialNumber, departmentId, departmentName, holderEmployeeId, holderName, location, warrantyEndDate})`, `id`, `categoryId`, `categoryName`, `specType`, `brand`, `model`, `serialNumber`, `status`, `physicalCondition`, `departmentName`, `holderEmployeeId`, `holderName`, `warrantyEndDate`, `warrantyState`, `title`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. <br>`assetTag`: Demirbaş etiketi; kurumda tekildir. <br>`departmentId`: Cihazı ortak kullanan departman; kişiye zimmetli cihazda boştur. <br>`location`: Hazır metin: "A Blok / 2 / 201". |
| `AssetLocation` | Cihazın bulunduğu yer. `validTo` boşsa güncel konumdur. Üyeler: `AssetLocation({id, building, validFrom, changedById, changedByName, floor, room, validTo, note})`, `id`, `building`, `floor`, `room`, `validFrom`, `validTo`, `changedById`, `changedByName`, `note`. |
| `AssetDetail` | Cihaz detayı: `GET /assets/{id}` (FR-16). Backend `EMPLOYEE`'ye satın alma alanlarını ve `totalMaintenanceCost`'u boş gönderir. Üyeler: `AssetDetail({id, assetTag, categoryId, categoryName, specType, brand, model, status, physicalCondition, warrantyState, specs, createdAt, updatedAt, serialNumber, departmentId, departmentName, purchaseId, invoiceNumber, purchaseDate, supplierId, supplierName, purchasePrice, warrantyStartDate, warrantyEndDate, warrantyDaysLeft, notes, holderEmployeeId, holderName, activeAssignmentId, assignedAt, acknowledgedAt, currentLocation, totalMaintenanceCost})`, `id`, `assetTag`, `categoryId`, `categoryName`, `specType`, `brand`, `model`, `serialNumber`, `status`, `physicalCondition`, `departmentId`, `departmentName`, `purchaseId`, `invoiceNumber`, `purchaseDate`, `supplierId`, `supplierName`, `purchasePrice`, `warrantyStartDate`, `warrantyEndDate`, `warrantyState`, `notes`, `holderEmployeeId`, `holderName`, `assignedAt`, `acknowledgedAt`, `currentLocation`, `totalMaintenanceCost`, `createdAt`, `updatedAt`, `title`. <br>`warrantyDaysLeft`: Garanti bitmişse eksidir. <br>`activeAssignmentId`: Doluysa cihazın sahibi vardır. Bakımdaki cihazın da sahibi olabilir; `status`'a bakmak yetmez. <br>`specs`: Kategoriye göre teknik özellikler; girilmemişse boştur. |
| `AssetInput` | Ekleme ve düzenleme isteğinin gövdesi (FR-17, FR-18). Üyeler: `AssetInput({assetTag, brand, model, physicalCondition, departmentId, purchaseId, serialNumber, purchasePrice, warrantyStartDate, warrantyEndDate, notes, specs})`, `assetTag`, `brand`, `model`, `physicalCondition`, `departmentId`, `purchaseId`, `serialNumber`, `purchasePrice`, `warrantyStartDate`, `warrantyEndDate`, `notes`, `specs`. <br>`AssetInput.fromDetail(asset)`: Var olan cihazın bütün düzenlenebilir alanları. Güncelleme bütün alanların yerine geçtiği için formda görünmeyen `purchaseId` de taşınır; yoksa fatura bağı silinirdi (iş kuralı 6). <br>`toCreateJson(categoryId)`: Kategori yalnızca eklemede gönderilir; sonradan değişmez. <br>`toUpdateJson()`: Boş alanlar da `null` olarak yazılır: kullanıcı alanı temizlediyse backend de temizler. |
| `TicketItem` | Liste satırı ve detayın üst bilgisi: `GET /tickets` (FR-28). Üyeler: `TicketItem({id, title, type, category, priority, status, requesterId, requesterName, requesterDepartment, createdAt, updatedAt, ageHours, assigneeId, assigneeName, assetId, assetTag, resolvedAt})`, `id`, `title`, `type`, `category`, `priority`, `status`, `requesterName`, `requesterDepartment`, `assigneeName`, `assetId`, `assetTag`, `createdAt`, `updatedAt`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. <br>`requesterId`: Talebi açan çalışan. <br>`assigneeId`: Talebin atandığı BT personelinin çalışan numarası. <br>`resolvedAt`: Çözülme zamanı; çözülmeden kapatıldıysa kapanma zamanı. <br>`ageHours`: Açılıştan çözüme, çözülmediyse şimdiye kadar geçen saat. <br>`ageText`: "3 gündür açık", "5 saatte çözüldü". Kapalı talep çözülmeden de kapatılmış olabilir. |
| `TicketComment` | Yorum (FR-32). Düzenlenmez, yalnızca eklenir veya silinir. Üyeler: `TicketComment({id, authorId, authorName, body, createdAt, authorRole})`, `id`, `authorName`, `body`, `createdAt`. <br>`authorId`: Yazanın **çalışan** numarası; kullanıcı numarası değildir (iş kuralı 10). <br>`authorRole`: Yazanın hesabı yoksa boştur. |
| `TicketHistoryItem` | Durum geçmişinin bir satırı; veritabanı yazar (FR-31). Üyeler: `TicketHistoryItem({newStatus, changedByName, changedAt, oldStatus})`, `newStatus`, `changedByName`, `changedAt`, `title`. <br>`oldStatus`: İlk kayıtta boştur: talep açıldı. |
| `TicketDetail` | Talep detayı: `GET /tickets/{id}`; bütün işlemler de bunu döner (FR-31). Üyeler: `TicketDetail({ticket, comments, history, description, resolutionNote, resolutionMinutes})`, `ticket`, `description`, `resolutionMinutes`. <br>`resolutionNote`: Çözüm notu; kapanınca backend kapanış notunu sonuna ekler (iş kuralı 3). <br>`comments`: Eskiden yeniye. <br>`history`: Eskiden yeniye. |
| `StaffWorkload` | Atanabilecek BT personeli ve iş yükü, en az yüklü önce (FR-35). Üyeler: `StaffWorkload({employeeId, name, activeTickets, urgentTickets, openMaintenance})`, `employeeId`, `name`, `urgentTickets`. <br>`activeTickets`: Yalnızca işlemde ve beklemede olanlar; atanmış ama başlanmamış talep sayılmaz. <br>`openMaintenance`: Devam eden ve bekleyen bakımlar; planlanmış olan sayılmaz (`v_it_staff_workload`). |
| `TicketInput` | Yeni talep formunun gönderdiği alanlar (FR-30). Üyeler: `TicketInput({title, type, category, description, priority, assetId})`, `title`, `description`, `type`, `category`, `assetId`, `toJson()`. <br>`priority`: EMPLOYEE'de null: alan hiç gönderilmez, yoksa backend 403 döner (iş kuralı 11). |
| `AssignmentState` (enum) | Zimmetin durumu. Backend'de böyle bir alan yoktur, tarihlerden çıkarılır. Üyeler: `pending`, `received`, `returned`, `transferred`, `AssignmentState(label)`, `label`. <br>`isActive`: Cihaz hâlâ bu kişide mi? |
| `Assignment` | Bir cihazın bir çalışana verilmesi. Liste, detay ve bütün işlemler aynı nesneyi döner (FR-22 - FR-27). Üyeler: `Assignment({id, assetId, assetTag, categoryName, brand, model, assetStatus, employeeId, employeeName, departmentName, assignedAt, assignedByName, deliveryCondition, state, serialNumber, employeeTitle, notes, acknowledgedAt, returnedAt, returnedByName, returnCondition, damageDescription})`, `id`, `assetId`, `assetTag`, `categoryName`, `brand`, `model`, `serialNumber`, `employeeId`, `employeeName`, `departmentName`, `employeeTitle`, `assignedAt`, `assignedByName`, `deliveryCondition`, `notes`, `acknowledgedAt`, `returnedAt`, `returnedByName`, `returnCondition`, `damageDescription`, `state`, `assetName`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. Not ve hasar açıklaması yazılmaz. <br>`assetStatus`: Cihazın bugünkü durumu; zimmetin durumu değildir. Eski zimmette cihaz artık başkasında olabilir. |
| `AssignInput` | Zimmetleme isteği (FR-24). Üyeler: `AssignInput({assetId, employeeId, condition, notes})`, `assetId`, `employeeId`, `condition`, `notes`, `toJson()`. |
| `ReturnInput` | İade isteği (FR-26). Üyeler: `ReturnInput({condition, damageDescription, markFaulty})`, `condition`, `damageDescription`, `toJson()`. <br>`markFaulty`: İadeden sonra cihaz "Arızalı" yapılsın mı? |
| `TransferInput` | Devir isteği (FR-27). Üyeler: `TransferInput({newEmployeeId, condition, damageDescription})`, `newEmployeeId`, `condition`, `damageDescription`, `toJson()`. |
| `MaintenanceItem` | Bir cihazın bakım kaydı: `GET /maintenance` (FR-37). Üyeler: `MaintenanceItem({id, assetId, assetTag, assetModel, type, status, scheduledDate, coveredByWarranty, isOverdue, startedDate, completedDate, assigneeId, assigneeName, cost, serviceProvider, description, partsReplaced, ticketId, faultId})`, `id`, `assetId`, `assetTag`, `type`, `status`, `scheduledDate`, `startedDate`, `completedDate`, `assigneeId`, `assigneeName`, `cost`, `serviceProvider`, `description`, `partsReplaced`, `ticketId`, `faultId`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. Maliyet, firma, açıklama ve değişen parça yazılmaz. <br>`assetModel`: Marka ve model birlikte. <br>`coveredByWarranty`: true ise tutar garantiye aittir, maliyet toplamına girmez (iş kuralı 8). <br>`isOverdue`: Planlanan günü geçmiş ve başlatılmamış. Backend hesaplar, telefonda hesaplanmaz. |
| `MaintenanceEvent` | Durum geçmişinin bir satırı. Üyeler: `MaintenanceEvent({id, newStatus, changedByName, changedAt, oldStatus})`, `id`, `oldStatus`, `newStatus`, `changedByName`, `changedAt`. |
| `MaintenanceDetail` | Kayıt ve durum geçmişi. Bütün işlemler de bunu döner. Üyeler: `MaintenanceDetail({item, history})`, `item`. <br>`history`: En eski üstte. |
| `MaintenancePlanInput` | Bakım planlama isteği (FR-38). Üyeler: `MaintenancePlanInput({assetId, type, scheduledDate, assigneeId, ticketId, serviceProvider, description})`, `assetId`, `type`, `scheduledDate`, `assigneeId`, `ticketId`, `serviceProvider`, `description`, `toJson()`. |
| `MaintenanceUpdateInput` | Bakım güncelleme isteği (FR-40). Backend gönderilmeyen alanı siler; bu yüzden bütün alanlar zorunlu parametredir ve hepsi gider (iş kuralı 6). Üyeler: `MaintenanceUpdateInput({scheduledDate, assigneeId, cost, coveredByWarranty, serviceProvider, description, partsReplaced})`, `scheduledDate`, `assigneeId`, `cost`, `coveredByWarranty`, `serviceProvider`, `description`, `partsReplaced`, `toJson()`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/asset_test.dart` | 10 | T01 liste satırı bütün alanlarıyla okunur (FR-13) · T01 liste satırında isteğe bağlı alanlar boş olabilir (FR-13) · T01 zorunlu alan eksikse hata olur, varsayılan uydurulmaz (FR-13) · T01 enum değerleri çevrilir, bilinmeyen değer hatadır (FR-16) · T01 detay satın alma, konum ve teknik özelliği okur (FR-16) · T01 EMPLOYEE cevabında fiyat ve satın alma boştur (FR-16) · T01 konumu ve teknik özelliği olmayan cihaz okunur (FR-16) · T01 ekran boyutu metin de sayı da gelse sayı olur (FR-16) · T01 sayfa bilgisi ve sonraki sayfa (FR-13) · T01 kategori ve departman okunur (FR-15, FR-17) |
| `test/models/ticket_test.dart` | 4 | T01 detayın bütün alanları okunur (FR-31) · T01 boş olabilen alanlar boş gelir (FR-31) · T01 eksik zorunlu alan ve bilinmeyen değer hatadır · T06 süre metinleri (FR-28, FR-31) |
| `test/models/assignment_test.dart` | 5 | T01 aktif zimmetin alanları okunur (FR-22, FR-23) · T01 iade alanları okunur (FR-26) · T01 durum tarihlerden çıkarılır (FR-22, FR-25) · T01 zorunlu alan eksikse veya değer bilinmiyorsa hata olur · T01 çalışan seçeneği okunur, unvan boş olabilir (FR-24) |
| `test/models/maintenance_test.dart` | 10 | dolu kayıt · boş alanlar null kalır; "Gecikti" cevaptan okunur · eksik zorunlu alan ve bilinmeyen durum hatadır · detay: ilk satırda önceki durum yoktur (FR-39) · dokuz durum seçeneğinin isteği · tür, bana atanan, cihaz ve arama birlikte gider · gün sunucunundur: Türkiye'de 01.30 iken UTC hâlâ önceki gündür · ay ve yıl sonu · adresteki değerler: kart, "Tümünü gör", menü ve cihaz (FR-12) · copyWith süzgeci hem değiştirir hem kaldırır |

## 8. Öz denetim listesi

- [ ] Yeni model eklendi mi? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Satır değişince arama görünümü de değişir | Bilerek: tek satır bileşeni |

## 10. Sonuç ve sapmalar

- Adım 13, Parça 5'te karar verildiği gibi yeni model yazılmadı.
