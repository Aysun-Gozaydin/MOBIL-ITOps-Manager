# Prompt: Cihaz · modeller ve iş kuralları

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Model sınıfları, enum'lar, teknik özellik tanımı, durum kuralları |
| Gereksinimler | FR-13 - FR-21 · R03, R17 |
| Dosyalar | `lib/models/asset.dart`, `asset_category.dart`, `department.dart`, `page_result.dart`, `asset_specs.dart`, `asset_event.dart`, `enums.dart`; `lib/core/permissions.dart` |
| Commit'ler | `55025e7`, `7deee7b`, `fd22aed`, `c30a1b0` |
| Günlük | Kayıt 11 |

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

<!-- ortak: modules/assets/module-context.md -->
### Cihazda kim ne yapabilir?

| İşlem | Uç (`/api/v1`) | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|---|
| R: bütün cihazlar | `GET /assets` | `assetListAll` | ✔ | ✔ | ✖ 403 |
| R: kendi cihazları | `GET /assets/my` | `assetListOwn` | ✔ | ✔ | ✔ |
| R: detay | `GET /assets/{id}` | `assetView` | ✔ | ✔ | Yalnızca kendine zimmetli, fiyatsız |
| C: ekleme | `POST /assets` | `assetCreate` | ✔ | ✔ | ✖ 403 |
| U: düzenleme | `PUT /assets/{id}` | `assetUpdate` | ✔ | ✔ | ✖ 403 |
| U: durum | `PATCH /assets/{id}/status` | `assetChangeStatus` | ✔ | ✔ | ✖ 403 |
| U: konum | `POST /assets/{id}/locations` | `assetChangeLocation` | ✔ | ✖ 403 | ✖ 403 |
| R: yaşam döngüsü | `GET /assets/{id}/timeline` | `assetTimeline` | ✔ | ✔ | ✖ 403 |
| R: seçim listeleri | `GET /asset-categories`, `GET /departments` | yok | ✔ | ✔ | ✔ |
| D: silme | Uç yoktur | yok | ✖ | ✖ | ✖ |

- **Rota:** `/assets/new` → `assetCreate`, `/assets/{id}/edit` → `assetUpdate`, `/assets/{id}` ve `/assets/scan` → `assetView` (`actionForPath`); yetkisiz rol `/home`'a döner.
- **Backend rolü:** `SecurityConfig` tablodaki kuralları uygular. **Sahiplik:** `AssetService` başkasının cihazında 403 ve "Yalnızca size zimmetli cihazları görebilirsiniz" döner.
- **Gizlenen alanlar:** `AssetDetail.forEmployee()` çalışana `purchaseId`, `invoiceNumber`, `purchaseDate`, `supplierId`, `supplierName`, `purchasePrice` ve `totalMaintenanceCost` alanlarını `null` gönderir.

### Cihazın tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `assets` | `asset_id`, `asset_tag` (30, tekil), `category_id` + `spec_type` (kategoriye bileşik bağ), `department_id`?, `purchase_id`?, `brand`, `model` (100), `serial_number`? (100, tekil), `purchase_price`? (12,2; negatif olamaz), `warranty_start_date`? ve `warranty_end_date`? (birlikte; bitiş önce olamaz), `physical_condition`, `status`, `notes`? |
| `computer_specs`, `printer_specs`, `network_device_specs`, `monitor_specs` | Cihaz başına en fazla bir satır; kategori türüyle aynı tabloda olmalıdır |
| `asset_location_history` | `building` (100), `floor`? (20), `room`? (50), `valid_from`, `valid_to`?, `changed_by_id`, `note`? (255). Açık satır (`valid_to` boş) cihaz başına bir tanedir |
| `assignments` | Açık satır (`returned_at` boş) cihazın sahibini verir; cihaz başına bir tane |
| `asset_categories`, `departments`, `purchases`, `suppliers`, `employees` | Bağlı kayıtlar, yalnızca okunur |

- `ctrg_assets_consistency` işlem sonunda denetler: emekli cihazın açık zimmeti veya bakımı olamaz; "Bakımda" yalnızca açık bakım varken; "Zimmetli" yalnızca açık zimmet varken; ortak (departmanlı) cihaz zimmetlenemez.
- `trg_assets_02_guard`: "Emekli" geri alınamaz. `trg_assets_no_delete`: cihaz silinemez.
- `trg_location_01_close_previous`: yeni konum eklenince öncekini kapatır; geçmiş konum değiştirilemez.
- Backend her değişikliği `audit_logs`'a yazar.

### Cihazın API örnekleri

`GET /assets?page=0&size=20&q=dell&status=ASSIGNED&categoryId=1` cevabındaki `content` satırı:

```json
{"assetId": 1, "assetTag": "LT-0001", "categoryId": 1, "categoryName": "Dizüstü Bilgisayar", "specType": "COMPUTER", "brand": "Dell", "model": "Latitude 5440",
 "serialNumber": "SN-DL-0001", "status": "ASSIGNED", "physicalCondition": "GOOD", "departmentId": null, "departmentName": null, "holderEmployeeId": 7,
 "holderName": "Ad Soyad", "location": "A Blok / 2 / 201", "warrantyEndDate": "2027-11-20", "warrantyState": "ACTIVE"}
```

`GET /assets/{id}` cevabında `location` yerine aşağıdaki alanlar da gelir:

```json
{"purchaseId": 42, "invoiceNumber": "INV-2025-0101", "purchaseDate": "2025-11-20", "supplierId": 3, "supplierName": "Tedarikçi", "purchasePrice": 38500.50,
 "warrantyStartDate": "2025-11-20", "warrantyDaysLeft": 330, "notes": null, "activeAssignmentId": 15, "assignedAt": "2026-01-05T09:00:00Z", "acknowledgedAt": null,
 "currentLocation": {"locationId": 5, "building": "A Blok", "floor": "2", "room": "201", "validFrom": "2026-01-05T09:00:00Z", "validTo": null, "changedById": 2, "changedByName": "Ad Soyad", "note": null},
 "totalMaintenanceCost": 1250, "specs": {"computerKind": "LAPTOP", "cpu": "i5", "ramGb": 16}, "createdAt": "2025-11-20T08:00:00Z", "updatedAt": "2026-01-05T09:00:00Z"}
```

`POST /assets` gövdesi (`PUT` aynısıdır, `categoryId` yoktur; gönderilmeyen alan silinir):

```json
{"categoryId": 1, "assetTag": "LT-0001", "departmentId": null, "purchaseId": null, "brand": "Dell", "model": "Latitude 5440", "serialNumber": "SN-DL-0001",
 "purchasePrice": 38500.50, "warrantyStartDate": "2025-11-20", "warrantyEndDate": "2027-11-20", "physicalCondition": "GOOD", "notes": null, "specs": {"computerKind": "LAPTOP"}}
```

`PATCH /status` gövdesi `{"status": "FAULTY"}`; `POST /locations` gövdesi `{"building": "A Blok", "floor": "2", "room": "201", "note": null}`; `GET /timeline` olayı
`{"eventTime": "2026-01-05T09:00:00Z", "eventType": "ASSIGNED", "actorName": "Ad Soyad", "subject": "Ad Soyad", "fromValue": null, "toValue": "GOOD", "note": null}`.

| Kod | Ne zaman? | Mesaj |
|---|---|---|
| 400 | Alan kuralı | `fieldErrors`, örnek: "Marka zorunludur" |
| 400 | Garanti tarihleri | "Garanti başlangıç ve bitiş tarihi birlikte girilmeli veya ikisi de boş bırakılmalı" · "Garanti bitiş tarihi başlangıç tarihinden önce olamaz" |
| 409 | Tekil alan | "Bu demirbaş etiketi başka bir cihazda kullanılıyor" · "Bu seri numarası başka bir cihaza kayıtlı" |
| 409 | Departman | "Zimmetli cihaz ortak kullanıma (departmana) verilemez; önce iade alınmalı" · "Pasif departman ortak cihaz sahibi yapılamaz" |
| 409 | Durum | "Emekliye ayrılmış (RETIRED) cihazın durumu değiştirilemez" · "Zimmetli cihazın durumu elle değiştirilemez; önce iade alınmalı" · "Bakımdaki cihazın durumu elle değiştirilemez; bakım kaydı kapatılınca değişir" |
| 409 | Konum | "Emekliye ayrılmış cihazın konumu değiştirilemez" |

### Cihaz modülünün dosyaları

| Katman | `lib/` altındaki dosyalar |
|---|---|
| Model | `models/asset.dart` (`AssetListItem`, `AssetDetail`, `AssetLocation`, `AssetInput`), `asset_specs.dart`, `asset_event.dart`, `asset_category.dart`, `department.dart`, `page_result.dart`, `enums.dart` |
| Repository | `repositories/asset_repository.dart` (`AssetRepository`), `department_repository.dart`, `response_parser.dart` |
| Provider | `providers/asset_list_provider.dart`, `asset_list_request.dart`, `asset_detail_provider.dart`, `asset_form_provider.dart`, `asset_timeline_provider.dart`, `asset_scan_provider.dart` |
| Ekran | `screens/assets/asset_list_screen.dart`, `asset_detail_screen.dart`, `asset_form_screen.dart`, `asset_scan_screen.dart` ve `widgets/` |
| Backend | `AssetController`, `AssetService`, `AssetValidation`, `AssetDtos`, `AssetQueryRepository`, `AssetSpecRepository` |
<!-- /ortak -->

## 1. Rol ve bağlam

Cihaz modülünün ilk katmanını yazıyorsun. `UserRole`, `can()` ve `AppException` hazır. Model, HTTP'yi ve ekranı bilmez.

### Akış

- **Önce:** `UserRole`, `can()`, `AppException` (Adım 5).
- **Üretir:** modeller ve durum kuralları.
- **Sonra:** repository bu modelleri döndürür (`repository.md`). `PageResult`, `Department` ve `AssetStatus` talep, zimmet ve bakım modüllerinde de kullanılır.

## 2. Amaç

Backend cevabı tek biçimde Dart nesnesine dönsün; durum kuralları ekrandan önce tek yerde dursun (FR-13, FR-16, FR-19, FR-21).

## 3. Girdiler

| Kaynak | Doğrulanacak bilgi |
|---|---|
| `docs/modules/assets.md` | "Veri modelleri", "İş kuralları", "Teknik özellik kuralları" |
| `backend/.../dto/AssetDtos.java`, `CatalogDtos.java`, `DepartmentResponse.java`, `PageResponse.java` | Alan adı, boş olabilirlik |
| `backend/.../service/AssetService.java` | Durum geçişleri |
| `backend/.../repository/query/AssetSpecRepository.java`, `InsightQueryRepository.java` | Teknik özellik anahtarları, olaylar |

### Veri

- `AssetStatus` = `assets.status`, `PhysicalCondition` = `assets.physical_condition`, `SpecType` = `assets.spec_type`. Veritabanı başka değeri `CHECK` ile reddeder.
- `WarrantyState` kolon değildir, backend garanti bitişinden hesaplar.
- `specs` haritası dört teknik özellik tablosundan gelir; anahtarlar kolonların camelCase halidir (`ram_gb` → `ramGb`).

### API

Modeller bu JSON'lardan okunur: `GET /assets` satırı → `AssetListItem`, `GET /assets/{id}` → `AssetDetail`, `GET /assets/{id}/timeline` olayı → `AssetEvent`, sayfa → `PageResult`. `AssetInput` `POST` ve `PUT` gövdesini yazar. Örnekler
Ortak modül bağlamındadır.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur. Varsayılan değer uydurulmaz.
- Ekrandaki Türkçe ad enum'un `label` alanındadır, ekranda yeniden yazılmaz.

### Roller ve yetkiler

- Durum seçenekleri role bağlıdır: `selectableStatuses` `EMPLOYEE`'ye boş liste döner; `ADMIN` ve `IT_STAFF` aynıdır.
- `canSeeAssetCosts` `ADMIN` ve `IT_STAFF` için doğrudur.
- Backend karşılığı: `PATCH /assets/{x}/status` Y Y N; geçersiz geçiş `AssetService` ve `fn_assets_guard` ile reddedilir.

### Güvenlik

- Model, `EMPLOYEE` cevabında fiyat ve fatura alanlarının `null` gelmesini kabul eder; 0 veya örnek değer yazmaz.
- `toCacheJson` yalnızca satırda görünen alanları yazar: etiket, kategori, marka, model, durum, fiziksel durum, departman ve sahip adı, garanti durumu. Seri numarası ve konum yazılmaz.

## 5. Adımlar ve onay noktaları

1. **Enum'lar** (`enums.dart`): her biri `LabeledEnum`'dur (`apiValue`, `label`) ve `enumFromApi` ile okunur.

   | Enum | Değerler |
   |---|---|
   | `AssetStatus` | `AVAILABLE` Müsait · `ASSIGNED` Zimmetli · `IN_MAINTENANCE` Bakımda · `FAULTY` Arızalı · `RETIRED` Emekli |
   | `PhysicalCondition` | `NEW` Yeni · `GOOD` İyi · `FAIR` Orta · `POOR` Kötü · `DAMAGED` Hasarlı |
   | `WarrantyState` | `ACTIVE` Garantili · `EXPIRING_SOON` Garantisi bitiyor · `EXPIRED` Garantisi bitti · `NO_WARRANTY` Garanti bilgisi yok |
   | `SpecType` | `COMPUTER` · `PRINTER` · `NETWORK` · `MONITOR` · `NONE` |

2. **`asset.dart`**

   | Sınıf | İçerik |
   |---|---|
   | `AssetListItem` | Liste satırı. `id` (JSON `assetId`), `assetTag`, `categoryId`, `categoryName`, `specType`, `brand`, `model`, `status`, `physicalCondition`, `warrantyState`; boş olabilenler: `serialNumber`, `departmentId`, `departmentName`, `holderEmployeeId`, `holderName`, `location`, `warrantyEndDate`. `title` = marka + model |
   | `AssetLocation` | `id` (JSON `locationId`), `building`, `floor?`, `room?`, `validFrom`, `validTo?`, `changedById`, `changedByName`, `note?` |
   | `AssetDetail` | Listedekilere ek: satın alma (`purchaseId`, `invoiceNumber`, `purchaseDate`, `supplierId`, `supplierName`, `purchasePrice`), garanti (`warrantyStartDate`, `warrantyDaysLeft`), zimmet (`activeAssignmentId`, `assignedAt`, `acknowledgedAt`), `currentLocation`, `totalMaintenanceCost`, `notes`, `specs`, `createdAt`, `updatedAt` |
   | `AssetInput` | Ekleme ve düzenleme gövdesi. `fromDetail`, `toCreateJson(categoryId)`, `toUpdateJson()` |

   `specs` bir haritadır. `screenSizeInch` cevapta metin (`"27"`) gelir, sayıya çevrilir.
3. **Yardımcılar:** `AssetCategory` (`id`, `name`, `specType`), `Department` (`id`, `name`, `active`), `PageResult<T>` (`content`, `page`, `size`, `totalElements`, `totalPages`, `hasNext`).
4. **`asset_specs.dart`:** `SpecField` (`key`, `label`, `kind`, `unit`, `options`, `maxLength`; `parse`, `validate`, `display`), `SpecFieldKind` (`text`, `integer`, `decimal`, `ip`, `mac`, `toggle`, `choice`) ve
   `specFieldsOf(SpecType)`. Her türün **ilk alanı zorunludur**: `computerKind`, `printerType`, `deviceType`, `screenSizeInch`. Detay ve form aynı tanımı kullanır. `SpecField.isNumber` sayı alanlarını ayırır. Sınır ve mesajlar aşağıdaki
   tablodadır.

   | Tür | Alan → ekrandaki ad |
   |---|---|
   | `COMPUTER` | `computerKind` Bilgisayar türü · `cpu` İşlemci · `ramGb` RAM (GB) · `storageGb` Depolama (GB) · `storageType` Depolama türü · `osName` İşletim sistemi · `osVersion` Sürüm |
   | `PRINTER` | `printerType` Yazıcı türü · `color` Renkli · `duplex` Çift taraflı · `ipAddress` IP adresi |
   | `NETWORK` | `deviceType` Ağ cihazı türü · `portCount` Port sayısı · `ipAddress` IP adresi · `macAddress` MAC adresi · `firmwareVersion` Firmware |
   | `MONITOR` | `screenSizeInch` Ekran boyutu (inç) · `resolution` Çözünürlük · `panelType` Panel türü |

5. **`asset_event.dart`:** `AssetEventType` (`valueName` değerin adıdır: zimmette "Fiziksel durum", arızada "Önem", garantiden dönüşte "Sonuç", diğerlerinde "Durum"): `created` Kaydedildi, `assigned` Zimmetlendi, `returned` İade alındı, `transferred` Devredildi, `location` Konum değişti, `fault` Arıza bildirildi, `faultClosed` Arıza kapandı, `maintenance` Bakım durumu değişti, `warrantySent` Garantiye gönderildi, `warrantyReturned` Garantiden döndü, `ticket` Talep açıldı; ve `AssetEvent` (`time`, `type`, `actorName`, `subject`, `change`, `note`). `change` Türkçedir: "Durum: Planlandı → Devam ediyor".
6. **Durum kuralları** (`permissions.dart`)

   | Fonksiyon | Kural |
   |---|---|
   | `selectableStatuses(role, current)` | Müsait → Arızalı, Emekli · Arızalı → Müsait, Emekli · diğerleri ve yetkisiz rol → boş |
   | `statusLockReason(current)` | "Zimmetli cihazın durumu, iade alınınca değişir" · "Durum, bakım kaydı kapatılınca değişir" · "Emekli cihazın durumu değiştirilemez" |
   | `canSeeAssetCosts(role)` | Bütün cihazları görebilen rol fiyatı da görür |

Modelde doküman ile backend çelişirse **DUR** ve sor.

**Form ve teknik alan sınırları** (backend ile aynı; hata alanın altında)

| Alan | Kural | Mesaj |
|---|---|---|
| `assetTag` | Zorunlu, en fazla 30 | "Demirbaş etiketi zorunludur" · "Etiket en fazla 30 karakter" |
| `brand`, `model` | Zorunlu, en fazla 100 | "Marka zorunludur" · "Marka en fazla 100 karakter" · "Model zorunludur" · "Model en fazla 100 karakter" |
| `serialNumber` | En fazla 100 | "Seri numarası en fazla 100 karakter" |
| `purchasePrice` | 0 veya üstü; 10 basamak, 2 ondalık | "Fiyat negatif olamaz" · "Fiyat en fazla 10 basamak ve 2 ondalık olabilir" |
| `computerKind` | `LAPTOP` Dizüstü, `DESKTOP` Masaüstü, `SERVER` Sunucu | "Bilgisayar türü zorunludur" |
| `printerType` | `LASER` Lazer, `INKJET` Mürekkep püskürtmeli, `DOT_MATRIX` Nokta vuruşlu, `MULTIFUNCTION` Çok işlevli | "Yazıcı türü zorunludur" |
| `deviceType` | `SWITCH` Anahtar, `ROUTER` Yönlendirici, `ACCESS_POINT` Erişim noktası, `FIREWALL` Güvenlik duvarı | "Ağ cihazı türü zorunludur" |
| `screenSizeInch` | En az 0,1; 3 basamak, 1 ondalık | "Ekran boyutu zorunludur" · "Ekran boyutu pozitif olmalı" · "Ekran boyutu en fazla 3 basamak ve 1 ondalık" |
| `ramGb`, `storageGb`, `portCount` | Pozitif tam sayı | "RAM pozitif olmalı" · "Depolama pozitif olmalı" · "Port sayısı pozitif olmalı" |
| `storageType`, `panelType` | `HDD`, `SSD`, `NVME`; `IPS`, `VA`, `TN`, `OLED` | Listeden seçilir |
| `cpu`; `osName`, `osVersion`, `firmwareVersion`; `resolution` | En fazla 100; 50; 20 | "İşlemci en fazla 100 karakter" · "Firmware en fazla 50 karakter" · "Çözünürlük en fazla 20 karakter" |
| `ipAddress` | Gerçek IPv4 veya IPv6 | "Geçersiz IP adresi" |
| `macAddress` | `00:1A:2B:3C:4D:5E` veya `-` ile | "Geçersiz MAC adresi" |

### Ekran ve davranış

Bu katmanın ekranı yoktur. Ekranlar `label` alanını gösterir; kilitli durumda `statusLockReason` metni düğmenin yerinde yazar.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar; testleri `test/models/asset_test.dart`, `asset_event_test.dart`, `test/core/asset_rules_test.dart`, örnek veri `test/fakes/sample_assets.dart`.

### Kod

Sınıflar 5. bölümdedir. Alanlar `final`, kurucular `const`; her modelin `fromJson` fabrikası vardır. Enum'lar `LabeledEnum` arayüzünü uygular.

**Ayrıntı adları.** Devredilemeyen cihazın nedeni de bu dosyadadır: "Bakımdaki cihaz devredilemez", "Arızalı cihaz devredilemez", "Bu cihaz şu anda devredilemez". `AppSection` menü bölümlerini tutar. `closingNoteLimit` talebindir: çözüm notu ile kapanış notu yeni satırda "— Kapanış notu: " ayracıyla (`separator`) birleşir, toplam (`joined`) 1000 karakteri geçemez.

## 7. Kabul kriterleri ve test planı

| Test | Beklenen |
|---|---|
| T01 | Tam cevap, boş alanlar, eksik zorunlu alan, bilinmeyen enum, metin ve sayı gelen ekran boyutu, `EMPLOYEE` cevabında boş fiyat |
| T03 | Teknik alanların sınırı ve bir fazlası |
| T04 | Beş durumun seçenekleri; `EMPLOYEE` için hiçbiri |

## 8. Öz denetim listesi

- [ ] Her alan adı `AssetDtos.java` ile aynı mı?
- [ ] Eksik zorunlu alan sessizce geçiyor mu? (Beklenen: hayır)
- [ ] Ekranda ham backend değeri kalıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Yazıcıda işaretsiz kutu (`false`) backend'de değer sayılır | Yalnızca `false` değerler varsa `specs` `null` gider |
| Bakımdaki cihazın da sahibi vardır | Sahiplik `status` ile değil `activeAssignmentId` ile anlaşılır |
| "Emekli" geri alınamaz | Seçenek listesi boştur; onay ekrandadır |

## 10. Sonuç ve sapmalar

Commit'ler Özet kutusundadır; T01, T03 ve T04 geçti. `asset_specs.dart` planda yoktu, detay ve form aynı alan adlarını kullansın diye eklendi.
Sonradan: `AssetCategory.assetCount` ve `maintenanceIntervalDays` (`6b25196`), çevrimdışı kopya için `AssetListItem.toCacheJson` (`28d0430`; yalnızca satırda görünen alanlar).
