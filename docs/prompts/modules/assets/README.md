# Prompt: Cihaz modülü

> Cihaz (envanter) modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Cihaz listesi, detayı, formu, durumu, konumu, yaşam döngüsü; QR ile bulma |
| Gereksinimler | FR-12 (kart filtresi), FR-13 - FR-21, FR-62 · AC-14, AC-16 · K1 - K9 |
| İsterler | R03, R05 - R08, R13, R14, R17 |
| Modül dokümanı | [`docs/modules/assets.md`](../../../modules/assets.md) |
| Adım ve commit'ler | Adım 8: `55025e7`, `7deee7b`, `fd22aed`, `c30a1b0`, `ba25dc7`, `0384bfe` |
| Günlük | [Kayıt 11](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| `screens/asset-list-screen.md`, `asset-detail-screen.md`, `asset-form-screen.md`, `asset-scan-screen.md` | Ekranlar | 4 |
| [`security/authorization.md`](../../security/authorization.md) | `/assets` rotalarının ve düğmelerin yetkisi | 2 - 4 |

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

Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0 - 7. Giriş, oturum, role göre menü, ana sayfa ve bildirim rozeti çalışıyor. 202 mobil test geçiyor.
- **Hazır:** `ApiClient`, `AppException`, `can()`, `AsyncView`, `CenteredContent`, `FormBody`, `SubmitButton`, `FormSubmitProvider`, `AppSizes`. Yenisi yazılmaz.
- **Henüz yok:** `/assets` `ComingSoonScreen` gösteriyor. Sayfalı liste, durum etiketi, onay diyaloğu, tarih ve para biçimi bu modülde yazılır.
- **Backend:** Render'da canlı; cihaz uçları hazır ve testli.

### Akış

- **Önce hazır olmalı:** giriş ve oturum (Adım 6), role göre menü, rota koruması ve ana sayfa (Adım 7).
- **Bu modül üretir:** dört cihaz ekranı; sonraki modüllerin de kullandığı `StatusChip`, `ConfirmDialog`, `DateField`, `formatters.dart`, `response_parser.dart`.
- **Sonraki adım:** tasarım sistemi (Adım 8.5), ardından talepler (Adım 9).
- **İlişkiler:** zimmet cihazın sahibini ve "Zimmetli" durumunu, bakım "Bakımda" durumunu belirler; talep cihaza bağlanabilir; ana sayfa kartları listeyi filtreli açar.

## 2. Amaç

Yönetici ve BT personeli kurumdaki bütün cihazları bulsun, eklesin, güncellesin ve durumunu değiştirsin. Çalışan yalnızca kendisine zimmetli cihazları, fiyat bilgisi
olmadan görsün. Numaralar Özet kutusundadır.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/modules/assets.md` | Tamamı |
| `docs/02` | FR-12 - FR-21, FR-62, NFR-01 - NFR-05, NFR-08 |
| `docs/03` | Katmanlar, "Durum yönetimi", "Hataların ele alınması" |
| `docs/05` | Durum renkleri, "Bileşenler", "Responsive kurallar" |
| `docs/06` | "Cihazlar" yetki tablosu |
| Backend | Katman dosyalarında adıyla yazılıdır; yalnızca okunur |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

Modül `assets` ve dört teknik özellik tablosuna yazar, `asset_location_history`'ye satır ekler; zimmet, departman, kategori, satın alma ve tedarikçiyi yalnızca okur. Silme yoktur, karşılığı "Emekli"dir ve geri alınamaz.

### API

Dokuz istek, hepsi Ortak modül bağlamındaki tablodadır: liste, kendi listem, detay, ekleme, düzenleme, durum, konum, yaşam döngüsü ve kodla arama (`GET /assets?q=`).

## 4. Kısıtlar

- Yalnızca bu modül. Zimmet, talep, bakım ve bildirim ekranlarına geçilmez.
- `backend/`, `database/` ve `docs/00` değiştirilmez.
- Yeni paketler yalnızca `intl` ve `mobile_scanner`.
- Silme düğmesi ve `DELETE` isteği yok; karşılığı emekliye ayırmadır.
- Satın alma seçimi, departman ve kişi filtresi, sıralama seçimi, fotoğraf ve etiket üretme yok.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve `AppSizes` dışı boşluk yok.
- Uygulamada sahte veri yok; testler gerçek sunucuya gitmez.

### Roller ve yetkiler

- `ADMIN`: bütün işlemler, konum değiştirme dahil.
- `IT_STAFF`: konum değiştirme dışında aynı. Konum düğmesi gizlidir, istek 403 alır.
- `EMPLOYEE`: "Cihazlarım" listesi ve kendi cihazının detayı. Ekleme, düzenleme, durum, konum, yaşam döngüsü, arama ve filtre yoktur; fiyat ve fatura alanları boş gelir ve gösterilmez (`canSeeAssetCosts`).
- **Yetki testi satırları:** `GET /assets` Y Y N · `/assets/my` Y Y Y · `/assets/{x}` Y Y K · `POST` Y Y N · `PUT` Y Y N · `PATCH …/status` Y Y N · `POST …/locations` Y N N · `GET …/timeline` Y Y N (sıra: `ADMIN`, `IT_STAFF`, `EMPLOYEE`; K: yalnızca kendi kaydı).

### Güvenlik

- Fiyatı gizleyen backend'dir (`forEmployee()`); mobil yalnızca boş alanı göstermez.
- Kod okutma sonucu yalnızca arama metnidir; adres olarak açılmaz. 100 karakterden uzun kod gönderilmez.
- Çevrimdışı kopyada seri numarası, konum, not ve fiyat yoktur; detay hiç saklanmaz.

## 5. Adımlar ve onay noktaları

Her parça `dart format .`, `flutter analyze` ve `flutter test` geçince commit'lenir; mesajında FR numarası olur.

1. **Parça 1:** modeller, repository'ler, biçimlendirme (`domain.md`, `repository.md`). T01, T02, T07.
2. **Parça 2:** alt rota yetkisi, liste ve detay. T05, T08, T09, T10, T14.
3. **Parça 3:** form, doğrulama, durum değiştirme, emekliye ayırma onayı. T03, T04, T06, T11, T12.
4. **DUR 1:** test sayısını ve sapmaları bildir, onay bekle.
5. **Parça 4:** konum, yaşam döngüsü, ana sayfa kartından filtreli liste. T10'un kalanı, T13.
6. **Parça 5:** QR / barkod okutma. T15, T16, T17.
7. **DUR 2:** emülatör, E1 - E10, üç rolle. Her girişte dur; parolayı kullanıcı yazar.
8. **DUR 3:** dokümanları güncelle, günlük kaydını öner, onay bekle.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez.

### Ekran ve davranış

| Ekran | Rota | Görevi |
|---|---|---|
| `AssetListScreen` | `/assets` | Arama, durum ve kategori filtresi, sayfalı liste; çalışanda yalnızca kendi cihazları |
| `AssetDetailScreen` | `/assets/:id` | Bilgiler, teknik özellikler, zimmet, garanti, konum, yaşam döngüsü; rolüne göre işlemler |
| `AssetFormScreen` | `/assets/new`, `/assets/:id/edit` | Ekleme ve düzenleme; teknik alanlar kategoriye göre değişir |
| `AssetScanScreen` | `/assets/scan` | QR / barkod okutma veya kodu elle yazma; tek eşleşmede detay açılır |

Dört ekranda da yükleniyor, hata, boş ve veri durumu vardır. Emekliye ayırma onay ister; 409'da detay yenilenir, formda girilenler kalır.

## 6. Beklenen çıktı biçimi

| Katman | Dosyalar (`lib/`) |
|---|---|
| Çekirdek | `core/formatters.dart`, `core/validators.dart`, `core/permissions.dart`, `core/app_router.dart` |
| Model | `models/asset.dart`, `asset_category.dart`, `department.dart`, `page_result.dart`, `asset_specs.dart`, `asset_event.dart`, `enums.dart` |
| Repository | `repositories/asset_repository.dart`, `department_repository.dart`, `response_parser.dart` |
| Provider | `providers/asset_list_provider.dart`, `asset_list_request.dart`, `asset_detail_provider.dart`, `asset_form_provider.dart`, `asset_timeline_provider.dart`, `asset_scan_provider.dart` |
| Ekran | `screens/assets/` altında dört ekran ve `widgets/` |
| Ortak widget | `widgets/status_chip.dart`, `confirm_dialog.dart`, `date_field.dart`, `camera_code_reader.dart` |
| Test | `test/` altında aynı klasör yapısı, `test/fakes/sample_assets.dart` |

300 satırı geçen ekran `screens/assets/widgets/` altında bölünür. Sohbette her parçanın commit numarası, test sayısı ve sapmaları gösterilir.

### Kod

Sınıflar: `AssetRepository`, `DepartmentRepository`, `AssetListProvider`, `AssetDetailProvider`, `AssetFormProvider`, `AssetTimelineProvider`, `AssetScanProvider`, `AssetListRequest`. Yetki soran fonksiyonlar: `can`, `canSeeAssetCosts`,
`selectableStatuses`, `statusLockReason`. Commit örneği: `FR-13 FR-15 cihaz listesi`.

## 7. Kabul kriterleri ve test planı

Senaryoların tam metni modül dokümanının "Test senaryoları" bölümündedir.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-13, FR-15 | K1 | T01, T02, T05, T08 | E1 |
| FR-14 | K2 | T02, T09 | E6 |
| FR-16 | K3 | T01, T10 | E6 |
| FR-17, FR-18 | K4, K5 | T02, T03, T11 | E2, E3 |
| FR-19, NFR-08 | K6 | T04, T12 | E5 |
| FR-12 | K1 | T13 | E1 |
| FR-20, FR-21 | K7 | T01, T02, T10 | E4 |
| R13, R14, R17 | K2 | T06, T09, T10 | E6 |
| NFR-01, NFR-05, AC-14 | K8 | T08, T14 | E7, E8 |
| FR-62, AC-16 | K9 | T15, T16, T17 | E9, E10 |

## 8. Öz denetim listesi

- [ ] Bölüm 7'deki her satırın testi var ve geçiyor mu?
- [ ] Alan adları, sınırlar ve mesajlar backend dosyalarıyla karşılaştırıldı mı?
- [ ] `EMPLOYEE` oturumunda `GET /assets` hiç çağrılmıyor mu?
- [ ] Düzenleme `purchaseId`'yi ve değişmeyen alanları koruyor mu?
- [ ] Emekliye ayırma onaysız istek gönderiyor mu? (Beklenen: hayır)
- [ ] 409'da formdaki girilenler kalıyor mu?
- [ ] 360, 599, 600, 800 dp ve %130 yazı testi var mı?
- [ ] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Güncelleme bütün alanların yerine geçer | Fatura bağı silinir | `repository.md`, `AssetInput.fromDetail`; T02, E3 |
| Bakımdaki cihazın da sahibi olabilir | Kayıt 409 alır | Kontrol `activeAssignmentId` ile; T11 |
| Sekme durumunu korur | Karta ikinci dokunuş filtreyi uygulamaz | `AssetListRequest`; T13 |
| `/assets/new` `:id` ile eşleşir | "new" cihaz numarası sanılır | Sabit rotalar önce tanımlanır; T06, T17 |
| Kamera aynı kodu birkaç kez bildirir | Üst üste istek ve detay | `onRead` ilk koddan sonrasını atar; T16 |
| Cihaz silinemez | Denemede kalıcı kayıt oluşur | Tek cihaz açılır, sonunda "Emekli" yapılır |

## 10. Sonuç ve sapmalar

- **Test:** 341 test geçti (önce 202); `flutter analyze` 0 sorun.
- **Emülatör:** E1 - E10 bulutla, üç rolle geçti (2026-12-26). Görüntüler: `docs/screenshots/adim8-*.png`.
- **Testlerin bulduğu hatalar:** "Kaydet"e çift dokununca form çöküyordu (T11). `go_router` açık sekmeye yeni parametre iletmiyordu (T13).
- **Emülatörün bulduğu hatalar** (`0384bfe`; önce test, sonra düzeltme): kaydırılmış liste karttan baştan açılmıyordu; konum kutusu daralıyordu; detaydan dönünce klavye açılıyordu.
- **Sapmalar:** IP kontrolü backend'den sıkıdır. Kamera `widgets/camera_code_reader.dart` içindedir ve `main.dart`'ta verilir; testte sahtesi konur. Ortak JSON okuma `response_parser.dart`'a alındı.
- **Denenmeyenler:** gerçek telefon ve tablet, kâğıt etiket, loş ışık, arka planda kameranın kapanması. İki kişinin aynı anda işlemi ve boş liste yalnızca testlidir.

**Sonraki adımlarda modüle eklenenler**

| Commit | Değişiklik |
|---|---|
| `8438760` | Yeni tasarım: `AppListRow`, kaydırarak durum değiştirme, alt işlem çubuğu, "Geri al" |
| `4601ff7` | Liste ortak `PagedListProvider` ve `PagedListView` üzerine taşındı |
| `239598c`, `8e15d1f` | Zimmet ve bakım değişince cihaz yenilenir; detaydan "Zimmetle", "İade al" ve bakım açılır |
| `49a9145` | Genel aramadan gelen metin listeye taşınır |
| `28d0430`, `7c7badb`, `a22f237` | Çevrimdışı okuma; çevrimdışıyken yazma, arama, filtre ve QR kapalı |
