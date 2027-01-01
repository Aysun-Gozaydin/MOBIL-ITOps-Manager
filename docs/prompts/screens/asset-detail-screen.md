# Prompt: Ekran 6 · Cihaz detayı

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/assets/:id`, `AssetDetailScreen`; durum, konum ve yaşam döngüsü |
| Roller | `ADMIN`, `IT_STAFF`: bütün cihazlar · `EMPLOYEE`: kendi cihazı, fiyatsız |
| Gereksinimler | FR-16, FR-19 - FR-21 · AC-05, AC-06, AC-14 · NFR-03, NFR-08 · R03, R13, R14 |
| Dokümanlar | [`docs/modules/assets.md`](../../modules/assets.md) |
| Dosyalar | `lib/screens/assets/asset_detail_screen.dart`, `lib/screens/assets/widgets/asset_detail_sections.dart`, `lib/screens/assets/widgets/asset_action_bar.dart`, `lib/screens/assets/widgets/asset_status_action.dart`, `lib/screens/assets/widgets/asset_status_flow.dart`, `lib/screens/assets/widgets/asset_location_action.dart`, `lib/screens/assets/widgets/asset_timeline_section.dart` |
| Commit'ler | `7deee7b`, `fd22aed`, `c30a1b0`, `0384bfe`, `ddae149`, `cfa7d53`, `8438760`, `3caa9cc`, `426cc3b`, `61eeff3`, `239598c`, `86d77a3`, `8e15d1f` |
| Günlük | Kayıt 11, 12; zimmet bağlantıları Kayıt 14 |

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

<!-- ortak: docs/modules/assets.md#6. Cihaz detayı -->
### 6. Cihaz detayı (`/assets/:id`)

| Bölüm | İçerik | Kim görür? |
|---|---|---|
| Başlık | Marka, model, etiket, durum etiketi | Hepsi |
| Genel | Kategori, seri no, fiziksel durum, departman, notlar | Hepsi |
| Teknik özellik | Yalnızca dolu alanlar; hiç yoksa "Teknik özellik girilmemiş" | Hepsi |
| Zimmet | Sahibi, veriliş zamanı, teslim onayı var / bekliyor; "Zimmet detayını aç" (Adım 10) | Hepsi |
| Konum | Bina / kat / oda; yoksa "Konum girilmemiş" | Hepsi |
| Garanti | Başlangıç, bitiş, durum, kalan gün | Hepsi |
| Satın alma ve maliyet | Fiyat, fatura, tarih, tedarikçi, toplam bakım maliyeti | `ADMIN`, `IT_STAFF` |
| Yaşam döngüsü | Olaylar, en yeni üstte | `ADMIN`, `IT_STAFF` |

**İşlemler:** Düzenle ve Durum değiştir (`ADMIN`, `IT_STAFF`), Konum değiştir (`ADMIN`). `EMPLOYEE` bu düğmeleri görmez; onun tek düğmesi "Sorun bildir"dir (Adım 9), yeni talep
formunu cihaz seçili açar.
Adım 10'dan sonra çubuğun birincil düğmesi müsait ve kişisel cihazda "Zimmetle", zimmetli cihazda "İade al"dır; tablo `assignments.md`
"Diğer ekranlardaki bağlantılar" bölümündedir.

| Durum | Görünüm |
|---|---|
| Loading | Ortada gösterge. Yaşam döngüsü ayrı istektir, kendi bölümünde yüklenir |
| Error | Mesaj ve "Tekrar dene". 404: "Kayıt bulunamadı veya kaldırılmış." ve "Geri dön". Yaşam döngüsü hatası yalnızca kendi bölümünü etkiler |
| Empty | Kayıt ya vardır ya 404'tür; boş bölümler yukarıdaki metinleri gösterir |

**Durum değiştirme** (alttan açılan seçim)

| Şu anki durum | Seçilebilenler |
|---|---|
| Müsait | Arızalı, Emekli |
| Arızalı | Müsait, Emekli |
| Zimmetli | Kapalı: "Zimmetli cihazın durumu, iade alınınca değişir" |
| Bakımda | Kapalı: "Durum, bakım kaydı kapatılınca değişir" |
| Emekli | Kapalı: "Emekli cihazın durumu değiştirilemez" |

**Emekliye ayırma onayı** (silme onayının karşılığı): başlık "Cihaz emekliye ayrılsın mı?", metin "{etiket} bir daha zimmetlenemez
ve bu işlem geri alınamaz. Geçmiş kayıtları korunur.", düğmeler "Vazgeç" ve hata renginde "Emekliye ayır".

**Konum değiştirme:** `ADMIN` için küçük form; bina, kat, oda, not. Kutu ekrana yakın genişliktedir ("Yerleşim"
tablosundaki "Onay" satırı). Emekli cihazda kapalıdır.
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

`AssetDetailProvider` kaydı, `AssetTimelineProvider` yaşam döngüsünü getirir. Ekran, rolün görebildiği bölümleri ve yapabildiği işlemleri gösterir.

### Akış

- **Önce:** cihaz listesi, iki provider, `selectableStatuses`.
- **Üretir:** `/assets/:id`.
- **Sonra:** düzenleme, zimmetleme, iade, bakım planlama ve "Sorun bildir" buradan başlar. QR okutma, arama ve bildirimler buraya gelir.

## 2. Amaç

Cihazın kimliği, sahibi, konumu, garantisi ve geçmişi tek ekranda; durumu güvenle değişsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assets.md` | "6. Cihaz detayı", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `assets`, teknik özellik tablosu, `asset_location_history`, açık zimmet ve satın alma bilgisi okunur.
- Durum `assets.status`'u günceller; konum yeni satır ekler, eskisini tetikleyici kapatır. Cihaz silinmez, emekliye ayrılır.

### API

- `GET /assets/{id}`, `GET /assets/{id}/timeline`, `PATCH /assets/{id}/status`, `POST /assets/{id}/locations`.
- `EMPLOYEE` cevabında fiyat alanları yoktur; yaşam döngüsü ona 403'tür ve istenmez.

## 4. Kısıtlar

- Silme düğmesi yoktur.
- Zimmetli ve bakımdaki cihazın durumu elle değiştirilmez; nedeni yazar.
- Emekliye ayırma onay ister.

### Roller ve yetkiler

| İşlem | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Görme | Bütün cihazlar | Bütün cihazlar | Kendi; diğerleri 403 |
| Fiyat ve maliyet | Var | Var | Yok |
| Yaşam döngüsü | Var | Var | Yok |
| Düzenle, durum değiştir | Var | Var | Yok |
| Konum değiştir | Var | Yok | Yok |
| "Sorun bildir" | Yok | Yok | Var |

### Güvenlik

- Fiyatı gizleyen backend'dir; mobil yalnızca gelen alanı çizer.
- Konum değiştirme `IT_STAFF` için backend'de de 403'tür.

## 5. Adımlar ve onay noktaları

1. Başlık ve bölümler (`asset_detail_sections.dart`).
2. Kendi yükleme ve hata durumu olan yaşam döngüsü.
3. İşlem çubuğu (`AssetActionBar`); birincil düğme duruma göre.
4. Durum seçimi ve emekliye ayırma onayı.
5. Konum penceresi: bina, kat, oda, not.
6. İşlemden sonra kaydın ve listenin yenilenmesi.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "6. Cihaz detayı" bölümündedir.
- **Doğrulama:** konumda bina zorunludur ("Bina zorunludur"); uzunluk sınırları "Hata yönetimi" tablosundadır.
- İstek sürerken düğmeler kilitlidir; 409'da mesaj çıkar ve kayıt yenilenir.
- Tablette ve yatayda detay iki sütundur. Erişilebilirlik: durum etiketi ikon ve yazı taşır, olay satırı bütün okunur.

**Kodda geçen diğer metinler** ({…}: değişken): "Bu cihaz şu anda size zimmetli değil." · "Veriliş" · "Teslim onayı" · "Kimseye zimmetli değil" · "Kalan süre" · "Satın alma tarihi" · "Toplam bakım maliyeti" · "Satın alma bilgisi girilmemiş" · "Bakım kayıtları" · "Bakım planla" · "Bugün bitiyor" · "{…} gün önce bitti" · "Yeni durum" · "Geri alındı" · "Emekli cihazın konumu değiştirilemez" · "Bina *" · "Bina en fazla 100 karakter" · "Kat en fazla 20 karakter" · "Oda en fazla 50 karakter" · "Not en fazla 255 karakter" · "Henüz olay yok"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssetDetailScreen` | Ekran 6: Cihaz detayı. Çalışan yalnızca kendi cihazını, fiyat bilgisi olmadan görür (FR-16). Üyeler: `AssetDetailScreen({assetId, specType})`, `assetId`. <br>`specType`: Listeden gelen cihaz türü: ikon kutusu detay yüklenmeden yerine uçar. Bilinmiyorsa genel ikon görünür. |
| `AssetDetailSections` | Cihaz detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05). Üyeler: `AssetDetailSections({asset, role})`, `asset`. <br>`role`: Satın alma, konum değiştirme ve yaşam döngüsü role göre görünür (FR-16, FR-20, FR-21). |
| `AssetActionBar` | Cihaz detayının yönetim çubuğu. Birincil işlem cihazın durumuna göre "Zimmetle", "İade al" veya "Durumu değiştir"dir (docs/modules/assignments.md "Diğer ekranlardaki bağlantılar"). Üyeler: `AssetActionBar({role})`, `role`. |
| `startAssetStatusChange(context, role)` | Detaydaki cihazın durumunu değiştirme akışı; çubuktaki düğme ve "İşlemler" menüsü başlatır. |
| `AssetStatusAction` | Detaydaki birincil işlem (FR-19). Durum elle değiştirilemiyorsa düğmenin yerinde nedeni yazar. Üyeler: `AssetStatusAction({role})`, `role`. |
| `changeAssetStatus(context, {role, assetTag, current, change, reload})` | Durum değiştirmenin tamamı: seçim paneli, emekli onayı, sonuç ve "Geri al" (FR-19, NFR-08). Detaydaki düğme ve listedeki kaydırma aynı akışı kullanır. |
| `AssetLocationAction` | "Konum değiştir" düğmesi ve formu; yalnızca ADMIN (FR-20). Emekli cihazda kapalıdır. |
| `AssetTimelineSection` | Cihazın yaşam döngüsü, en yeni olay üstte (FR-21). |

**Ayrıntı adları.** `showUndoMessage(messenger, …)` işlemden sonra "Geri al" düğmeli mesajı gösterir. Bölüm bileşenleri `title`, `icon`, satırlar (`rows`), altlık (`footer`) ve boş metin (`emptyText`) alır; durum panelinde seçilen yeni durum `target`, kayıt `detail` adıyladır.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/assets/asset_detail_screen_test.dart` | 9 | T10 … bütün bölümleri görür (FR-16) · T10 EMPLOYEE satın alma ve maliyet bölümünü görmez (FR-16) · T10 boş bölümler açıklama yazar (FR-16) · T10 yükleniyor ve ağ hatası (NFR-01) · T12 başkasının cihazı 403: neden yazar, "Geri dön" götürür (FR-16, FR-45, R14) · T10 olmayan cihaz 404, "Geri dön" listeye götürür (FR-16) · T10 listeden detay açılır, geri listeye döner (R06) · T10 yenileme hatasında bilgi ekranda kalır (NFR-02) · T14 detay …×… dp ve %130 yazı: … sütun, taşma yok (NFR-05) |
| `test/screens/assets/asset_status_test.dart` | 7 | T12 arızalı yapma: istek gider, yeni durum görünür (FR-19) · T12 durum değişince ve geri alınınca sayfa kaymaz, konum … (NFR-05) · T12 emekliye ayırma: "Vazgeç" istek göndermez, onay bir istek gönderir (FR-19, NFR-08) · T12 409: mesaj gösterilir, detay yenilenir (FR-19) · T12 ağ hatasında durum değişmez, SnackBar çıkar (NFR-01) · T12 … cihazda düğme yok, nedeni yazar (FR-19) · T10 EMPLOYEE düzenleme ve durum düğmesi görmez (FR-16, R14) |
| `test/screens/assets/asset_location_timeline_test.dart` | 10 | T10 yaşam döngüsü yetkili rollerde görünür (FR-21) · T10 EMPLOYEE yaşam döngüsü ve konum düğmesi görmez, istek de gitmez (FR-20, FR-21, R14) · T10 yaşam döngüsü hatası sayfayı bozmaz (FR-21, NFR-01) · T10 IT_STAFF konum düğmesi görmez (FR-20, R14) · T10 emekli cihazda konum düğmesi kapalı (FR-20) · T10 bina boşken istek gitmez; kaydedince detay ve yaşam döngüsü yenilenir (FR-20, FR-21) · T10 kaydederken diyalog kapanmaz, tek istek gider (FR-20) · T10 konum: ağ hatasında form kalır, 409'da detay yenilenir (FR-20, NFR-01) · T14 konum formu yatayda ve %130 yazıda taşmaz (NFR-05) · T14 konum kutusu başlığı kadar daralmaz, izin verilen genişliği kullanır (FR-20, NFR-05) |
| `test/screens/assets/asset_assignment_test.dart` | 5 | T16 çubuk: … cihaz · T16 "İşlemler": düzenle ve durumu değiştir (FR-18, FR-19) · T16 "Zimmet detayını aç" üç rolde; zimmetsiz cihazda yok; çalışan iade düğmesi ve durum açıklaması görmez (FR-23) · T16 "Zimmetle" cihaz seçili açılır; dönünce cihaz detayı, yaşam döngüsü ve liste kendiliğinden yenilenmiştir (FR-24) · T16 "İade al": başarıda ve kayıt önceden kapanmışsa cihaz yenilenir (FR-26) |

- Golden: `cihaz-detayi-*.png`. Backend: `AssetIntegrationTest.employeeSeesOnlyOwnAssignedAssetWithoutPrice`.
- Emülatör: üç rolle denendi; `LT-0135` bu ekrandan emekliye ayrıldı.

## 8. Öz denetim listesi

- [ ] `EMPLOYEE`'de fiyat veya yaşam döngüsü isteği var mı? (Beklenen: hayır)
- [ ] `IT_STAFF` konum düğmesi görüyor mu? (Beklenen: hayır)
- [ ] Emeklilik onaysız gidiyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Emeklilik geri alınamaz | Onay penceresi; yalnızca deneme cihazında |
| Yaşam döngüsü gecikir | Ayrı istek ve ayrı hata alanı |

## 10. Sonuç ve sapmalar

- Adım 8'de yazıldı; 8.5'te görünümü, 9'da "Sorun bildir", 10'da zimmet düğmeleri, 12'de bakım bölümü eklendi.
- İnceleme sırasında dokümandaki eksik netleştirildi: çalışanın tek düğmesi "Sorun bildir"dir.
