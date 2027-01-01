# Prompt: Cihaz · provider'lar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Liste, detay, form, yaşam döngüsü ve okutma ekranlarının durumu |
| Gereksinimler | FR-12 - FR-21, FR-62 · NFR-01, NFR-02, NFR-09 · R09 |
| Dosyalar | `lib/providers/asset_list_provider.dart`, `asset_list_request.dart`, `asset_detail_provider.dart`, `asset_form_provider.dart`, `asset_timeline_provider.dart`, `asset_scan_provider.dart` |
| Commit'ler | `7deee7b`, `fd22aed`, `c30a1b0`, `ba25dc7`; ortak liste `4601ff7`; çevrimdışı `28d0430` |
| Günlük | Kayıt 11; ortak liste Kayıt 13; çevrimdışı Kayıt 18.4 |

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

Repository hazır (`repository.md`). Durum yönetimi `ChangeNotifier` iledir. Provider `BuildContext` almaz ve mesaj göstermez; hatayı döner, ekran gösterir.

### Akış

- **Önce:** repository ve modeller; `FormSubmitProvider` (Adım 6).
- **Üretir:** dört ekranın durumu.
- **Sonra:** ekranlar (`screens/asset-*-screen.md`). Zimmet ve bakım modülleri kendi değişikliklerini `relatedChanges` ile buraya bağlar.

## 2. Amaç

Dört ekran durumu (yükleniyor, hata, boş, veri), sayfalama, arama ve yenileme ekrandan ayrı, test edilebilir sınıflarda olsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/modules/assets.md` | Liste davranışı, iş kuralları 1, 5, 9, 10 |
| `docs/03` | "Durum yönetimi" |
| `lib/providers/form_submit_provider.dart` | Form gönderiminin ortak durumu |
| `lib/providers/notification_badge_provider.dart` | Geç gelen cevabı atlama yöntemi |

### Veri

Provider veritabanını bilmez. Bellekte tuttukları: yüklenen sayfalar (20'şer satır), toplam, filtreler, açık cihazın detayı ve olayları. Ekran kapanınca hepsi atılır; kalıcı tek veri çevrimdışı liste kopyasıdır.

### API

| Provider | Çağırdığı uçlar |
|---|---|
| `AssetListProvider` | `GET /assets` veya `GET /assets/my`, `GET /asset-categories`, `PATCH /assets/{id}/status` |
| `AssetDetailProvider` | `GET /assets/{id}`, `PATCH /assets/{id}/status` |
| `AssetFormProvider` | `GET /asset-categories`, `GET /departments?active=true`, `GET /assets/{id}`, `POST /assets`, `PUT /assets/{id}` |
| `AssetTimelineProvider` | `GET /assets/{id}/timeline` |
| `AssetScanProvider` | `GET /assets?q=` veya `GET /assets/my` |

## 4. Kısıtlar

- Yeni durum yönetimi paketi yok.
- Uç seçimi rolle değil `can(role, AppAction.assetListAll)` ile yapılır. `EMPLOYEE` için `/assets` hiç çağrılmaz.
- İşlemden sonra ekranda tahmini değer gösterilmez; sunucunun döndürdüğü kayıt gösterilir.

### Roller ve yetkiler

| Provider | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Liste | `showsAll` doğru: bütün cihazlar, arama, filtre, durum değiştirme | Yalnızca `/assets/my` |
| Detay | Durum değiştirir | Yalnızca okur |
| Form | Kullanır | Açamaz: rota `/home`'a döner |
| Yaşam döngüsü | Kullanır | İstek gitmez (`assetTimeline` yetkisi yok) |
| Okutma | Bütün cihazlarda arar | Kendi cihazlarında arar |

### Güvenlik

- Oturum bitince provider'lar ekranla birlikte kapanır; eski kullanıcının geç gelen cevabı gösterilmez.
- Liste 403 alırsa çevrimdışı kopya silinir. 401, 403 ve 5xx'te kopya gösterilmez, yalnızca `network` hatasında gösterilir.

## 5. Adımlar ve onay noktaları

1. **`AssetListProvider`** (`showsAll`, `categories`, `statusFilter`, `categoryFilter`)
   - `load`, `refresh`, `loadMore({retry})`, `setQuery`, `setStatusFilter`, `setCategoryFilter`, `clearFilters`, `showOnly(status)`.
   - Yazma 400 ms durunca istek gider. Filtre veya arama değişince ilk sayfaya dönülür.
   - Her isteğin numarası vardır; geç gelen eski cevap yok sayılır. İki sayfada gelen cihaz bir kez gösterilir.
   - Yenileme hatasında eski liste kalır, hata döner. Sonraki sayfa hatasında yüklenenler kalır; `loadMore(retry: true)` yeniden dener.
   - Kategoriler yalnızca filtre içindir; gelmezse filtre gizlenir, liste çalışır.
   - Alt sınıfın `onReload` metodu kategorileri, `notify` ekranı yeniler.
2. **`AssetListRequest`:** ana sayfa kartının istediği filtreyi açık listeye taşır. `open(status, {query})` haber verir, `take()` isteği verir ve siler.
3. **`AssetDetailProvider`** (`assetId`): `load`, `refresh`, `changeStatus(status)`, `show(updated)`; `isChanging` iken ikinci istek gitmez.
4. **`AssetFormProvider`** (`FormSubmitProvider`'dan türer): kategori, aktif departman ve düzenlemede cihaz birlikte yüklenir. `loadStatus`, `loadError`, `saved`; `save(input, categoryId:)`. Kategori yoksa `empty`. Cihazın pasif
   departmanı listede kalır.
5. **`AssetTimelineProvider`** (`events`): detaydan ayrı istektir, hatası sayfayı bozmaz. Cihaz değişince sessizce yenilenir.
6. **`AssetScanProvider`:** `AssetScanStatus` (`reading`, `searching`, `notFound`, `error`); `onRead(code)` yalnızca `reading` iken arar, `search(code)`, `restart()`; `searchesAll` yetkili rolde bütün cihazlarda arar. Cihaz bulununca durum değişmez, böylece kamera yeniden açılmaz.

Hepsi kapandıktan sonra gelen cevapta hata vermez. Davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

`status` (`ViewStatus`) ekranın dört durumunu belirler: `loading` iskelet, `error` mesaj ve "Tekrar dene", `empty` açıklama, `data` içerik. `isChanging` ve `isSubmitting` iken yalnızca ilgili düğme kilitlenir.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar; `test/providers/asset_list_provider_test.dart`. Diğer provider'lar ekran testleriyle, gerçek repository ve sahte HTTP cevabıyla denenir.

### Kod

Provider'lar ekranla birlikte `ChangeNotifierProvider` ile kurulur; yalnızca `AssetListRequest` uygulama ömürlüdür (`main.dart`). Her asenkron metot `AppException` yakalar; `dispose` sonrası bildirim gönderilmez.

## 7. Kabul kriterleri ve test planı

| Test | Beklenen |
|---|---|
| T05 | Sonraki sayfa, son sayfa, tekrar eden kayıt, filtrede başa dönme, geç gelen cevap, tek arama isteği, yenileme hatası |
| T10 | Yaşam döngüsü hatası detayı bozmaz |
| T11 | Çift dokunma tek istek; pasif departman listede kalır |
| T12 | 409'da detay yenilenir |
| T13 | Aynı karta yeniden dokununca filtre yine uygulanır |
| T16 | Art arda gelen aynı kod tek istek gönderir |

## 8. Öz denetim listesi

- [ ] `EMPLOYEE` için `/assets` çağrılıyor mu? (Beklenen: hayır)
- [ ] Ekran kapandıktan sonra gelen cevap hata veriyor mu? (Beklenen: hayır)
- [ ] Yenileme hatası ekrandaki veriyi siliyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Hızlı aramada eski cevap geç gelir | İstek numarası; T05 |
| Açık sekme yeniden kurulmaz | Filtre adresle değil `AssetListRequest` ile gider; T13 |
| Çift dokunmada ikinci çağrı `false` döner | Ekran bunu hata saymaz; T11 |

## 10. Sonuç ve sapmalar

T05, T10 - T13 ve T16 geçti. `AssetListRequest` ve `AssetTimelineProvider` planda yoktu; nedenleri 5. bölümdedir.

| Sonraki commit | Değişiklik |
|---|---|
| `8438760` | `filters` (`AssetFilters`) ve `applyFilters`: temizlenen filtre "Geri al" ile döner; listeden `changeStatus` |
| `4601ff7` | Sayfalama, arama ve yenileme ortak `PagedListProvider`'a taşındı; cihaz yalnızca `fetchSlice`, `idOf`, `isFiltered` ve filtrelerini tanımlar |
| `239598c`, `8e15d1f` | `relatedChanges`: zimmet veya bakım değişince liste, detay ve yaşam döngüsü yenilenir |
| `28d0430` | `ListCache` kopyası `assets` adıyla saklanır (en fazla 20 satır, yalnızca filtresiz ilk sayfa); ağ hatasında gösterilir, `isOffline` ve `updatedAt` dolar |
