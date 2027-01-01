# Prompt: Ekran 7 · Cihaz ekle / düzenle

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/assets/new`, `/assets/:id/edit`; `AssetFormScreen` |
| Roller | `ADMIN`, `IT_STAFF` |
| Gereksinimler | FR-17, FR-18, FR-74 · NFR-03, NFR-04, NFR-05 · R03 |
| Dokümanlar | [`docs/modules/assets.md`](../../modules/assets.md) |
| Dosyalar | `lib/screens/assets/asset_form_screen.dart`, `lib/screens/assets/widgets/asset_form_fields.dart`, `lib/screens/assets/widgets/asset_form_values.dart`, `lib/screens/assets/widgets/asset_spec_fields.dart`, `lib/providers/asset_form_provider.dart`, `lib/widgets/date_field.dart`, `lib/widgets/form_widgets.dart` |
| Commit'ler | `fd22aed`, `df5df4e`, `8438760`, `6b25196`, `0e866ba` |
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

<!-- ortak: docs/modules/assets.md#7. Cihaz ekle -->
### 7. Cihaz ekle / düzenle (`/assets/new`, `/assets/:id/edit`)

- Bölümler: Kimlik · Garanti ve fiyat · Teknik özellik · Notlar. Kategori seçilince o türün teknik alanları görünür;
  kategori değişirse önceki türün alanları temizlenir. `NONE` türünde bölüm hiç çıkmaz.
- Düzenlemede kategori ve durum salt okunurdur; backend bu uçta ikisini de değiştirmez.
- Kaydedince form kapanır, önceki ekran yenilenir ve "Kaydedildi" görünür. Eklemeden sonra yeni cihazın detayı açılır.
- Değişiklik varken geri basılırsa "Değişiklikler kaybolacak" onayı istenir.

| Durum | Görünüm |
|---|---|
| Loading | Kategori, departman ve (düzenlemede) cihaz yüklenirken ortada gösterge; gönderirken yalnızca düğme kilitli |
| Error | Yükleme: mesaj ve "Tekrar dene". Gönderme: girilenler korunur (bkz. "Hata yönetimi") |
| Empty | Kategori listesi boşsa "Önce kategori tanımlanmalı"; form açılmaz |
<!-- /ortak -->

<!-- ortak: docs/modules/assets.md#Yerleşim -->
### Yerleşim

| Ekran | 600 dp altı | 600 dp ve üstü |
|---|---|---|
| Liste | Alt menü, tek sütun | Yan ray; tek sütun, en fazla 720 dp, ortada |
| Detay | Bölümler alt alta | İki sütun: solda genel, teknik, garanti, satın alma; sağda zimmet, konum, yaşam döngüsü |
| Form | Tam genişlik | En fazla 560 dp, ortada |
| Onay | Ekrana yakın genişlik | En fazla 480 dp |
| QR okutma | Kamera tam genişlik, elle yazma altta | Kamera en fazla 560 dp, ortada |

Detay ve form menünün üstünde tam ekran açılır. Filtreler dar ekranda alt satıra geçer. 360 dp'de ve %130 yazıda taşma olmaz.
<!-- /ortak -->

<!-- ortak: docs/modules/assets.md#İş kuralları -->
### İş kuralları

1. Liste ucu `can(role, assetListAll)` ile seçilir: evet ise `/assets`, hayır ise `/assets/my`. `EMPLOYEE` için `/assets` hiç çağrılmaz.
2. Yeni cihaz her zaman "Müsait" başlar; formda durum alanı yoktur.
3. "Zimmetli" ve "Bakımda" elle seçilemez, sistem atar. "Emekli" son durumdur.
4. Aktif zimmeti olan cihaz departmana (ortak kullanıma) verilemez. Kontrol `activeAssignmentId` ile yapılır, durumla değil:
   bakımdaki cihazın da sahibi olabilir. Bu cihazda departman alanı kapalıdır.
5. Seçim listesinde yalnızca aktif departmanlar vardır. Cihazın mevcut departmanı pasifse o da listede kalır.
6. **Güncelleme bütün alanların yerine geçer:** gönderilmeyen alan boşaltılır. Bu yüzden form, göstermediği `purchaseId`
   değerini de geri gönderir; yoksa düzenleme cihazın fatura bağını siler.
7. Teknik özelliklerin hiçbiri girilmemişse `specs` `null` gönderilir. Girilen varsa türün zorunlu alanı da istenir. Yazıcıda
   `color: false` da değer sayılır; yazıcı türü seçilmeden gönderilmez.
8. Var olan teknik özellik değiştirilir ama tamamen kaldırılamaz (bkz. "Bilinen kısıtlar").
9. Durum ve form işlemlerinden sonra detay ve liste yeniden yüklenir; ekranda tahmini değer gösterilmez.
10. Ana sayfadaki Müsait, Zimmetli, Bakımda ve Arızalı kartları listeyi o durumla açar; "Toplam cihaz" filtreleri temizler.
    Karta her dokunuşta önceki arama ve kategori filtresi de temizlenir, liste baştan açılır (etkin filtre görünsün diye).
11. Notlar alanının altında "Cihazın sahibi bu notu görebilir" yazar; backend notu `EMPLOYEE`'ye de gönderir.
12. **Kodla arama:** ayrı bir backend ucu yoktur. `ADMIN` ve `IT_STAFF` için `GET /assets?q={kod}&size=100`, `EMPLOYEE` için `/assets/my`
    çağrılır. Backend "içinde geçen" kayıtları döner, bu yüzden mobil yalnızca **tam eşleşeni** alır (büyük / küçük harf fark etmez;
    önce etiket, sonra seri numarası). `A-0001` kodu `A-00012` cihazını açmaz.
13. Boş veya 100 karakterden uzun kod için istek gönderilmez (seri numarasının sınırı 100).

**Bilinen kısıtlar**

- **Teknik özellikler tamamen silinemez.** Backend boş gelen `specs`'i "değiştirme" sayar ve eski kaydı korur. Form boş kaydetmeye
  izin verseydi kullanıcı sildiğini sanır, eski değerler ise kalırdı. Bu yüzden kayıtlı teknik özelliği olan cihazda türün
  zorunlu alanı istenmeye devam eder; diğer alanlar tek tek boşaltılabilir.
- **Çok kısa kod:** kodla arama en fazla 100 kayıt çeker. Yazılan kod 100'den fazla cihazda geçiyorsa (örnek: yalnızca "A") tam
  eşleşen kayıt bu sayfaya girmeyebilir. Gerçek etiket ve seri numaraları bundan uzundur.
- Cihaz değişince ana sayfadaki sayılar, ana sayfaya dönülünce kendiliğinden yenilenir (2026-12-27, `dashboard.md`).
<!-- /ortak -->

<!-- ortak: docs/modules/assets.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Bütün cihazlar | `assetListAll` | ✔ | ✔ | ✖ 403 |
| **R** Kendi cihazları | `assetListOwn` | ✔ | ✔ | ✔ |
| **R** Detay | `assetView` | ✔ | ✔ | Kendi, fiyatsız; başkasınınki 403 |
| **C** Ekleme | `assetCreate` | ✔ | ✔ | ✖ 403 |
| **U** Güncelleme | `assetUpdate` | ✔ | ✔ | ✖ 403 |
| **U** Durum, emekliye ayırma | `assetChangeStatus` | ✔ | ✔ | ✖ 403 |
| **U** Konum | `assetChangeLocation` | ✔ | ✖ 403 | ✖ 403 |
| **R** Yaşam döngüsü | `assetTimeline` | ✔ | ✔ | ✖ 403 |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Yetki üç yerde uygulanır:

1. **Ekran:** düğme `can()` ile gösterilir veya gizlenir.
2. **Rota:** `/assets/new` `assetCreate`, `/assets/:id/edit` `assetUpdate`, `/assets/scan` `assetView` ister; yetkisi olmayan `/home`'a yönlenir (R13).
3. **Backend:** düğme gizli olsa da istek elle gönderilirse `SecurityConfig` 403 döner. Tablodaki sekiz satırın her biri
   `PermissionMatrixIntegrationTest`'te üç rolle deneniyor. Başkasının cihazını istemek `AssetIntegrationTest`'te,
   silme ucunun olmadığı `AssetWebMvcTest`'te deneniyor.
<!-- /ortak -->

<!-- ortak: docs/modules/assets.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

**Form kuralları** (backend ile aynı kural ve mesaj; tek fark IP kontrolüdür. Hata alanın altında, NFR-03)

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Etiket `assetTag` | ✔ | Boş olamaz | "Demirbaş etiketi zorunludur" |
| | | En fazla 30, tekil | "Etiket en fazla 30 karakter" |
| Kategori `categoryId` | ✔ (eklemede) | Seçilmeli | "Kategori zorunludur" |
| Marka `brand` | ✔ | Boş olamaz, en fazla 100 | "Marka zorunludur" / "Marka en fazla 100 karakter" |
| Model `model` | ✔ | Boş olamaz, en fazla 100 | "Model zorunludur" / "Model en fazla 100 karakter" |
| Seri no `serialNumber` | | En fazla 100, tekil | "Seri numarası en fazla 100 karakter" |
| Departman `departmentId` | | Aktif departman | Listeden seçilir |
| Fiziksel durum `physicalCondition` | ✔ | Eklemede hazır seçili: İyi (backend varsayılanı) | "Fiziksel durum zorunludur" |
| Fiyat `purchasePrice` | | 0 veya üstü | "Fiyat negatif olamaz" |
| | | 10 basamak, 2 ondalık | "Fiyat en fazla 10 basamak ve 2 ondalık olabilir" |
| Garanti `warrantyStartDate`, `warrantyEndDate` | | İkisi birlikte veya ikisi de boş | "Garanti başlangıç ve bitiş tarihi birlikte girilmeli veya ikisi de boş bırakılmalı" |
| | | Bitiş başlangıçtan önce olamaz | "Garanti bitiş tarihi başlangıç tarihinden önce olamaz" |
| Notlar `notes` | | Backend'de sınır yok | |

**Teknik özellik kuralları**

| Alan | Kural | Mesaj |
|---|---|---|
| `computerKind` | Bilgisayarda zorunlu: `LAPTOP` Dizüstü, `DESKTOP` Masaüstü, `SERVER` Sunucu | "Bilgisayar türü zorunludur" * |
| `printerType` | Yazıcıda zorunlu: `LASER` Lazer, `INKJET` Mürekkep püskürtmeli, `DOT_MATRIX` Nokta vuruşlu, `MULTIFUNCTION` Çok işlevli | "Yazıcı türü zorunludur" * |
| `deviceType` | Ağ cihazında zorunlu: `SWITCH` Anahtar, `ROUTER` Yönlendirici, `ACCESS_POINT` Erişim noktası, `FIREWALL` Güvenlik duvarı | "Ağ cihazı türü zorunludur" * |
| `screenSizeInch` | Monitörde zorunlu | "Ekran boyutu zorunludur" * |
| | En az 0,1 | "Ekran boyutu pozitif olmalı" |
| | 3 basamak, 1 ondalık | "Ekran boyutu en fazla 3 basamak ve 1 ondalık" |
| `ramGb`, `storageGb`, `portCount` | Pozitif tam sayı | "RAM pozitif olmalı", "Depolama pozitif olmalı", "Port sayısı pozitif olmalı" |
| `storageType`, `panelType` | `HDD`, `SSD`, `NVME`; `IPS`, `VA`, `TN`, `OLED` | Listeden seçilir |
| `cpu` | En fazla 100 | "İşlemci en fazla 100 karakter" |
| `osName`, `osVersion`, `firmwareVersion` | En fazla 50 | "İşletim sistemi...", "Sürüm...", "Firmware en fazla 50 karakter" |
| `resolution` | En fazla 20 | "Çözünürlük en fazla 20 karakter" |
| `ipAddress` | Gerçek bir IPv4 veya IPv6 adresi. **Mobil backend'den sıkıdır:** backend'in deseni yalnızca karakterlere baktığı için "abc" gibi değerleri de geçirir | "Geçersiz IP adresi" |
| `macAddress` | `00:1A:2B:3C:4D:5E` veya `-` ile | "Geçersiz MAC adresi" |

\* Backend mesajında alanın İngilizce adı da vardır ("(computerKind)"); mobil, kontrolü önceden yapıp sade halini gösterir.

**Konum:** bina zorunlu, en fazla 100 ("Bina zorunludur"); kat 20, oda 50, not 255 karakter.

Ondalık ayırıcı olarak virgül ve nokta kabul edilir, backend'e sayı gider. Sayıya çevrilemeyen girişte "Geçerli bir sayı girin"
yazar. Etiket, marka, model ve seri numarasının başındaki ve sonundaki boşluk atılır.

**Sunucudan gelen hatalar**

| Kod | Ne zaman? | Kullanıcının gördüğü mesaj | Gösterim |
|---|---|---|---|
| 400, `fieldErrors` dolu | Alan kuralı | Backend'in alan mesajı | Alanın altında. Teknik özellikler `specs.ramGb` gibi adla gelir |
| 400, yalnızca `message` | Garanti, kategori veya özellik kuralı | Backend mesajı | SnackBar |
| 401 | Oturum bitti | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| 403 | Yetki yok, cihaz artık kendisinde değil | "Bu işlem için yetkiniz yok." | Detayda hata görünümü, işlemde SnackBar |
| 404 | Cihaz yok | "Kayıt bulunamadı veya kaldırılmış." | Detayda hata görünümü ve "Geri dön" |
| 409, form | Etiket kullanılıyor | "Bu demirbaş etiketi başka bir cihazda kullanılıyor" | Diyalog; form açık kalır, girilenler korunur |
| | Seri no kullanılıyor | "Bu seri numarası başka bir cihaza kayıtlı" | Aynı |
| | Zimmetli cihaza departman | "Zimmetli cihaz ortak kullanıma (departmana) verilemez; önce iade alınmalı" | Aynı |
| | Pasif departman | "Pasif departman ortak cihaz sahibi yapılamaz" | Aynı |
| 409, durum veya konum | Cihaz o sırada zimmetlendi, bakıma alındı veya emekli edildi | Backend mesajı (örnek: "Zimmetli cihazın durumu elle değiştirilemez; önce iade alınmalı") | Diyalog; ardından detay yenilenir |
| Ağ hatası, zaman aşımı | | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." | Ekranda "Tekrar dene"; formda SnackBar, girilenler korunur |
| 5xx, okunamayan cevap | | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." | Aynı |

Kaydetme zaman aşımına uğrarsa kayıt sunucuda oluşmuş olabilir. İkinci gönderimde etiket tekil olduğu için çift kayıt oluşmaz,
409 gelir.
<!-- /ortak -->

## 1. Rol ve bağlam

Uygulamanın en uzun formudur. Teknik özellik alanlarını kategorinin türü belirler.

### Akış

- **Önce:** `AssetRepository`, kategori ve departman repository'leri, `AssetFormProvider`.
- **Üretir:** iki rota; `/assets/new`, `:id`'den önce.
- **Sonra:** eklemede yeni cihazın detayı, düzenlemede önceki ekran ve "Kaydedildi".

## 2. Amaç

Cihaz eksiksiz ve kategorisine uygun teknik bilgiyle kaydedilsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assets.md` | "7. Cihaz ekle", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `assets` ve kategoriye göre `computer_specs`, `printer_specs`, `network_device_specs` veya `monitor_specs` birlikte yazılır.
- Demirbaş etiketi ve seri numarası tekildir.

### API

- `POST /assets`, `PUT /assets/{id}`; seçim listeleri `GET /asset-categories` ve `GET /departments?active=true`.
- Aynı etiket veya seri numarası 409 döner ve alanın altında gösterilir.

## 4. Kısıtlar

- Düzenlemede kategori ve durum salt okunurdur.
- Kategori değişince önceki türün alanları gönderilmez.

### Roller ve yetkiler

- `assetCreate`, `assetUpdate`: `ADMIN` ve `IT_STAFF`.
- `EMPLOYEE` adresten ana sayfaya döner, istek 403 alır.

### Güvenlik

- Fiyat yalnızca bu iki rolün formundadır.
- Alan hatası backend'in `fieldErrors` cevabından alana bağlanır.

## 5. Adımlar ve onay noktaları

1. Kategori, departman ve kaydın yüklenmesi.
2. Kimlik, teknik özellik, satın alma ve garanti bölümleri.
3. Alan doğrulamaları ve ilk hatalı alana kaydırma.
4. Gönderme, 409 mesajı.
5. Kaydedilmemiş değişiklikte çıkış onayı.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "7. Cihaz ekle / düzenle" bölümündedir; alan sınırları "Hata yönetimi" tablosundadır.
- Yüklenirken gösterge, hatada "Tekrar dene"; kategori yoksa "Önce kategori tanımlanmalı".
- Yerleşim yukarıdaki "Yerleşim" bölümündedir; klavye açıkken alan görünür kalır.

**Kodda geçen diğer metinler** ({…}: değişken): "Cihazı düzenle" · "Kaydetmeden çıkarsanız girdiğiniz bilgiler silinir." · "Demirbaş etiketi *" · "Kategori sonradan değiştirilemez" · "Kategori *" · "Marka *" · "Model *" · "Fiziksel durum *" · "Ortak kullanan departman" · "Zimmetli cihaz departmana verilemez; önce iade alınmalı" · "Garanti başlangıcı" · "Garanti bitişi" · "Seçilmedi" · "{…} tarihini temizle" · "Sunucu uyanıyor, bu bir dakika kadar sürebilir"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssetFormScreen` | Ekran 7: Cihaz ekleme (`assetId` yok) ve düzenleme (FR-17, FR-18). Üyeler: `AssetFormScreen({assetId})`, `assetId`. |
| `AssetFormFields` | Cihaz formunun alanları; kurallar ve mesajlar docs/modules/assets.md "Form kuralları". Üyeler: `AssetFormFields({form, values, onChanged})`, `form`, `values`. <br>`onChanged`: Her değişiklikte çağrılır: eski hata kalkar, form "değişti" sayılır. |
| `AssetFormValues` | Cihaz formunda girilenler; düzenlemede var olan kayıtla başlar. Üyeler: `AssetFormValues(asset)`, `tag`, `brand`, `model`, `serial`, `notes`, `price`, `departmentId`, `condition`, `warrantyStart`, `warrantyEnd`, `specs`, `categoryId`, `toInput()`. <br>`asset`: Düzenlenen cihaz; eklemede null. <br>`isAssigned`: Bakımdaki cihazın da sahibi olabilir; bu yüzden durumla değil zimmetle bakılır (iş kuralı 4). <br>`selectCategory(category)`: Türü farklı bir kategori seçilince önceki türün teknik alanları temizlenir. |
| `SpecFormValues` | Formdaki teknik özelliklerin değerleri. Kategori değişince yenisi oluşturulur, böylece önceki türün alanları temizlenir. Üyeler: `SpecFormValues(type, initial)`, `type`, `fields`, `controllers`, `toMap()`. <br>`selected`: Seçim ve işaret kutusu değerleri. <br>`isRequired(field)`: İlk alan, herhangi bir değer girildiyse zorunludur (iş kuralı 7). |
| `AssetSpecFields` | Seçilen kategorinin teknik özellik alanları (FR-17, FR-18). Üyeler: `AssetSpecFields({values, fieldError, onChanged})`, `values`, `onChanged`. <br>`fieldError`: Backend'in alan hatası; teknik alanlar `specs.ramGb` gibi adla gelir. |
| `AssetFormProvider` | Cihaz formunun durumu: seçim listelerini yükler, formu gönderir (FR-17, FR-18). Üyeler: `AssetFormProvider({_assets, _categoryRepo, _departments, assetId})`, `loadError`, `asset`, `categories`, `departments`, `load()`, `save(input, {categoryId})`. <br>`assetId`: Düzenlenen cihaz; eklemede null. <br>`loadStatus`: Form açılmadan önceki yüklemenin durumu; kategori yoksa `empty`. <br>`saved`: Başarılı gönderimden sonra sunucunun döndürdüğü kayıt. |
| `DateField` | Takvimden seçilen tarih alanı; zorunlu değilse temizlenebilir. Üyeler: `DateField({label, onChanged, initialValue, validator, isRequired, firstDate, serverError})`. |
| `FormBody` | Kaydırılabilir form gövdesi: klavye açılınca taşmaz, geniş ekranda ortalanır (docs/05). Üyeler: `FormBody({children, maxWidth})`, `children`, `maxWidth`. |
| `FormCard` | Formun alanlarını tutan kart. Üyeler: `FormCard({children})`, `children`. |
| `MessageBox` | Formun içinde duran bilgi veya hata kutusu. Üyeler: `MessageBox({message, isError})`, `message`, `isError`. |
| `SubmitButton` | Formun birincil düğmesi: gönderirken kilitli ve göstergeli; uzun sürerse uyanma mesajı çıkar. Üyeler: `SubmitButton({form, label, onPressed})`, `form`, `label`, `onPressed`. |
| `validateForm(context, formKey)` | Alanları doğrular ve klavyeyi kapatır. Hata varsa ilk hatalı alanı görünür yapar: gönder düğmesi uzun formun en altındadır. |
| `showFormError(context, error)` | Alanın altında gösterilemeyen form hatasını SnackBar ile gösterir. |
| `showMessage(context, message)` | Yardımcı fonksiyon |
| `showSuccessMessage(context, message)` | Başarılı kayıt: çizilen onay işareti ve hafif titreşim. Ekranı bekletmez. |
| `showUndoMessage(context, message, {onUndo})` | "Geri al" düğmeli mesaj. Yalnızca gerçekten geri alınabilen işlemde kullanılır (docs/modules/design-system.md iş kuralı 4).  Dönen değer, mesaj ekrandan kalkınca tamamlanır. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/assets/asset_form_screen_test.dart` | 17 | T11 zorunlu alanlar boşken istek gitmez (FR-17, NFR-03) · T11 teknik alanlar kategoriye göre değişir (FR-17) · T11 ekleme: doğru gövde gider, detay açılır, liste yenilenir (FR-17) · T11 409: diyalog çıkar, girilenler kalır (FR-17) · T11 backend alan hatası alanın altında, düzeltince kalkar (NFR-03) · T11 ağ hatasında SnackBar, girilenler kalır (NFR-01) · T11 çift dokunma tek istek gönderir (FR-17) · T11 düzenleme: kategori değişmez, fatura bağı korunur, detay güncellenir (FR-18) · T11 sahibi olan cihaz bakımdayken de departman kapalı (FR-18) · T11 pasif mevcut departman listede kalır (FR-18) · T11 garanti tarihi temizlenince çift kuralı çalışır (FR-18) · T11 tarih takvimden seçilir (FR-17) · T11 kaydetmeden çıkma onayı (FR-17) · T11 değişiklik yoksa sormadan çıkılır (FR-17) · T11 seçim listeleri gelmezse hata ve "Tekrar dene" (NFR-01) · T11 kategori yoksa açıklama (NFR-01) · T14 form …×… dp ve %130 yazıda taşmaz (NFR-05) |
| `test/repositories/asset_repository_test.dart` | 17 | tam eşleşen alınır, önce etiket sonra seri no · içinde geçen kayıt açılmaz · boş ve 100 karakterden uzun kodda istek gitmez · EMPLOYEE için yalnızca kendi cihazlarına bakılır · T02 konum: boşluklar atılır, boş alan null gider (FR-20) · T02 yaşam döngüsü (FR-21) · T02 liste: boş arama ve filtre gönderilmez (FR-13) · T02 liste: arama, durum, kategori ve sayfa birlikte (FR-15) · T02 kendi cihazlarım /assets/my ucundan gelir (FR-14) · T02 detay (FR-16) · T02 ekleme: kategori gider, metinler kırpılır (FR-17) · T02 güncelleme bütün düzenlenebilir alanları ve purchaseId'yi taşır (FR-18) · T02 değer girilmemiş teknik özellik null gider (FR-17) · T02 yazıcı türü seçilince işaretsiz kutular da gider (FR-17) · T02 durum değiştirme (FR-19) · T02 okunamayan cevap server hatası olur (NFR-04) · T02 403, 404 ve 409 kendi türüyle döner (FR-16, FR-17) |

- Emülatör: `LT-0135` ve `LT-0136` bu formdan eklendi.

## 8. Öz denetim listesi

- [ ] Kategori değişince eski tür alanı gidiyor mu? (Beklenen: hayır)
- [ ] 409 doğru alanın altında mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Tarih hatası seçimden sonra kalır | Adım 12'de `DateField`'da düzeltildi |
| Form 300 satırı geçer | Teknik alanlar ayrı dosyada |

## 10. Sonuç ve sapmalar

- Adım 8'de yazıldı ve emülatörde bulutla denendi.
- Tarih alanındaki kalan hata yazısı Adım 12'de ortak bileşende düzeldi.
