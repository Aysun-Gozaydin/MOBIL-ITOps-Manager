# Prompt: Zimmet · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/assignments` ve `/employees` uçları |
| Gereksinimler | FR-22 - FR-27 · R09, R11 |
| Dokümanlar | [`docs/modules/assignments.md`](../../../modules/assignments.md) |
| Dosyalar | `lib/repositories/assignment_repository.dart`, `lib/repositories/employee_repository.dart` |
| Commit'ler | `50ddb37`, `2d7dc26`, `6b25196`, `49a9145` |
| Günlük | Kayıt 14 |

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

<!-- ortak: modules/assignments/module-context.md -->
### Zimmetin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `assignments` | `assignment_id`, `asset_id`, `employee_id`, `assigned_by_id`, `assigned_at`, `delivery_condition` (varsayılan `GOOD`), `acknowledged_at`?, `returned_at`?, `returned_by_id`?, `return_type`? (`RETURN`, `TRANSFER`), `return_condition`?, `damage_description`? (500), `notes`? (255) |

- **Kısıtlar:** cihaz başına tek açık zimmet (`uq_assignments_active_asset`); iade alanları birlikte dolar (`ck_assignments_return_all_or_none`); "Hasarlı" iadede açıklama zorunludur (`ck_assignments_damage_required`).
- **Tetikleyiciler:** `trg_assignments_01_before_insert` cihazın müsait ve kişisel, çalışanın aktif olduğunu denetler; `trg_assignments_02_after_insert` cihazı "Zimmetli" yapar ve bildirim üretir; `trg_assignments_03_guard_update` kapanan kaydı korur;
  `trg_assignments_04_after_return` iadeden sonra cihazı "Müsait" yapar.
- **Silme politikası:** zimmet silinmez (`trg_assignments_no_delete`); karşılığı iadedir.

### Zimmetin API örnekleri

Liste satırı, detay ve bütün işlemler aynı nesneyi döner:

```json
{"assignmentId": 7, "assetId": 1, "assetTag": "A-0001", "categoryName": "Laptop", "brand": "Dell", "model": "Latitude 5440", "assetStatus": "ASSIGNED",
 "serialNumber": "SN-1", "employeeId": 34, "employeeName": "Ad Soyad", "departmentName": "Muhasebe", "employeeTitle": "Uzman", "assignedAt": "2026-12-20T07:00:00Z",
 "assignedByName": "Ad Soyad", "deliveryCondition": "GOOD", "acknowledgedAt": null, "returnedAt": null, "returnedByName": null, "returnType": null,
 "returnCondition": null, "damageDescription": null, "notes": "Çantasıyla verildi"}
```

Gövdeler sırayla zimmetle, iade al ve devret (durum alanının adı üçünde farklıdır):

```json
[{"assetId": 1, "employeeId": 34, "deliveryCondition": "GOOD", "notes": null},
 {"returnCondition": "DAMAGED", "damageDescription": "Ekran kırık", "markFaulty": true},
 {"newEmployeeId": 35, "condition": "GOOD", "damageDescription": null}]
```

`GET /employees?active=true` satırı:

```json
{"employeeId": 34, "departmentId": 3, "departmentName": "Muhasebe", "firstName": "Ad", "lastName": "Soyad", "email": "ad.soyad@itops.local", "phone": null, "jobTitle": "Uzman", "hireDate": "2024-01-01", "active": true}
```

### Zimmet modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/assignment.dart`, `lib/models/assignment_filters.dart`, `lib/models/employee.dart` |
| Repository | `lib/repositories/assignment_repository.dart`, `lib/repositories/employee_repository.dart` |
| Provider | `lib/providers/assignment_list_provider.dart`, `lib/providers/assignment_detail_provider.dart`, `lib/providers/assignment_history_provider.dart` |
| Ekran | `lib/screens/assignments/assignment_list_screen.dart`, `lib/screens/assignments/assignment_detail_screen.dart`, `lib/screens/assignments/assignment_form_screen.dart` ve `widgets/` |
| Backend | `AssignmentController`, `AssignmentService`, `AssignmentDtos`, `AssignmentQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/assignments` | `page`, `size`, `q`, `active`, `employeeId` | 200, `PageResponse` | 401, 403 |
| `GET /api/v1/assignments/my` | yok | 200, liste | 401 |
| `GET /api/v1/assignments/{id}` | yok | 200, zimmet | 401, 403 (başkasının), 404 |
| `POST /api/v1/assignments` | `assetId`, `employeeId`, `deliveryCondition`, `notes` | 201, zimmet | 400, 401, 403, 404, 409 |
| `POST /api/v1/assignments/{id}/acknowledge` | gövde yok | 200, zimmet | 401, 403, 404, 409 |
| `POST /api/v1/assignments/{id}/return` | `returnCondition`, `damageDescription`, `markFaulty` | 200, zimmet | 400, 401, 403, 404, 409 |
| `POST /api/v1/assignments/{id}/transfer` | `newEmployeeId`, `condition`, `damageDescription` | 201, **yeni** zimmet | 400, 401, 403, 404, 409 |
| `GET /api/v1/assets/{id}/assignments` | yok | 200, liste | 401, 403, 404 |
| `GET /api/v1/employees?active=true` | | 200, liste (sayfasız; soyadı, ad sırası) | 401, 403 |
| `GET /api/v1/assets?status=AVAILABLE&q=`, `GET /api/v1/assets/{id}` | Cihaz seçimi | 200 | `assets.md` |

- `size` varsayılan 20, en fazla 100. Kullanılmayanlar: `assetId` ve `sort` parametreleri, `GET /employees/{id}/assignments`.
- Durum alanının adı üç uçta farklıdır: `deliveryCondition`, `returnCondition`, `condition`.
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

**Form kuralları** (hata alanın altında, NFR-03)

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Cihaz `assetId` | ✔ | Müsait ve kişisel | "Cihaz zorunludur" |
| Çalışan `employeeId` | ✔ | Aktif | "Çalışan zorunludur" |
| Yeni çalışan `newEmployeeId` | ✔ | Aktif, şimdiki sahibi değil | "Yeni çalışan zorunludur" |
| Teslim durumu `deliveryCondition` | Hazır seçili | Listeden | Yok |
| İade durumu `returnCondition` | ✔ | Listeden | "İade fiziksel durumu zorunludur" |
| Devir durumu `condition` | ✔ (mobil kuralı, iş kuralı 7) | Listeden | "Fiziksel durum zorunludur" |
| Hasar açıklaması `damageDescription` | "Hasarlı" ise ✔ | Boş olamaz, en fazla 500 | "Hasar açıklaması zorunludur" / "Hasar açıklaması en fazla 500 karakter" |
| Not `notes` | | En fazla 255 | "Not en fazla 255 karakter" |

**Sunucudan gelen hatalar**

| Kod | Ne zaman? | Kullanıcının gördüğü mesaj | Gösterim |
|---|---|---|---|
| 400, `fieldErrors` dolu | Alan kuralı | Backend'in alan mesajı | Alanın altında |
| 400, devir | Aynı çalışan | "Cihaz zaten bu çalışanda" | SnackBar |
| 401 | Oturum bitti | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| 403, detay | Başkasının zimmeti | "Bu işlem için yetkiniz yok." | Hata görünümü, "Geri dön" |
| 404 | Zimmet, cihaz veya çalışan yok | "Kayıt bulunamadı veya kaldırılmış." | Detayda hata görünümü; formda SnackBar |
| 409, zimmetle veya devret | Cihaz artık müsait değil (AC-08) | "Bu cihaz artık zimmetlenemez; durumu değişmiş. Listeden yeniden seçin." Mobilin cümlesi; devirde "Bu cihaz şu anda devredilemez; durumu değişmiş." | Diyalog. Zimmetlemede cihaz seçimi temizlenir, diğer alanlar kalır |
| 409, zimmetle | Çifte zimmet, ortak cihaz, pasif çalışan | Backend mesajı ("Bu cihazın zaten aktif bir zimmeti var (çift zimmet engellendi)", "Ortak kullanım (departmana ait) cihaz kişiye zimmetlenemez", "Pasif çalışana zimmet yapılamaz") | Diyalog; girilenler kalır |
| 409, iade | Zaten kapanmış | "Bu zimmet zaten iade edilmiş veya bulunamadı" | Diyalog; form kapanır, detay yenilenir |
| 409, devir | Zaten kapanmış | "Bu zimmet zaten iade edilmiş; devredilemez" | Aynı |
| 409, onay | Bu sırada iade alınmış | "İade edilmiş zimmet onaylanamaz" | Diyalog; detay yenilenir |
| Ağ hatası | | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." | Ekranda "Tekrar dene"; formda SnackBar |
| 5xx | | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." | Aynı |

Ham durum adı içeren mesaj (`AVAILABLE`) metninden tanınır ve mobilin cümlesiyle değiştirilir; tanınmayan 409 mesajı olduğu gibi gösterilir.

**Cevabı gelmeyen istek.** Talepten farklı olarak çift kayıt oluşmaz: ikinci zimmet, iade veya devir isteği 409, ikinci onay 200 döner. Yine de ilk istek
kaydedilmiş olabileceği için formda ağ hatasına "İşlem kaydedilmiş olabilir; yeniden denemeden önce zimmet listesini kontrol edin." eklenir.
<!-- /ortak -->

## 1. Rol ve bağlam

İki repository yazılır: zimmet işlemleri ve çalışan seçimi.

### Akış

- **Önce:** `domain.md`, `ApiClient`.
- **Üretir:** `AssignmentRepository`, `EmployeeRepository`.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Zimmetin her hareketi doğru uca, eksiksiz gövdeyle gitsin; cihaz ekranları değişikliği öğrensin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assignments.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- Zimmetleme, iade ve devir `assignments`'ı ve tetikleyiciyle `assets.status`'u değiştirir.

### API

- `POST /assignments/{id}/transfer` **yeni** zimmeti döner.
- `GET /employees?active=true` seçim listesidir; sayfasızdır.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.
- Zimmet silme metodu yazılmaz.
- `changes` bildirimi cihaz listesini, detayını ve ana sayfayı da yeniler.

### Roller ve yetkiler

- `EMPLOYEE`: `GET /assignments/my`, kendi `GET /assignments/{id}` kaydı ve kendi teslim onayı.
- Diğer zimmet uçları ve çalışan listesi ona 403'tür; `GET /employees/{id}` yalnızca kendi kaydıdır.

### Güvenlik

- Çalışan cevabındaki e-posta ve telefon okunmaz.

## 5. Adımlar ve onay noktaları

1. Liste, kendi zimmetlerim, detay ve cihaz geçmişi.
2. Zimmetle, onayla, iade al, devret.
3. Çalışan listesi, tek çalışan, departman başına sayım.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssignmentRepository` | Zimmet uçları (`/api/v1/assignments`). Zimmet silinmez; karşılığı iadedir. Üyeler: `AssignmentRepository(_api)`, `pageSize`, `assign(input)`, `returnAsset(id, input)`. <br>`changes`: Zimmet eklenince veya değişince haber verir. Zimmet cihazın durumunu da değiştirdiği için cihaz ekranları da bunu dinler (iş kuralı 11). <br>`fetchAssignments({page, size, query, active, employeeId})`: Bütün zimmetler; yalnızca ADMIN ve IT_STAFF (FR-22). Boş filtre gönderilmez. `active`: true aktif, false geçmiş, null hepsi. <br>`fetchMine()`: Oturumdaki kullanıcının zimmetleri, sayfasız; aktifler önce (FR-23). <br>`fetchAssignment(id)`: EMPLOYEE başkasının zimmetinde 403 alır (FR-23). <br>`fetchAssetHistory(assetId)`: Cihazı bugüne kadar kullananlar; yalnızca ADMIN ve IT_STAFF (FR-23). <br>`acknowledge(id)`: Teslimi yalnızca cihazı alan kişi onaylar (FR-25). <br>`transfer(id, input)`: Eski zimmeti kapatır ve yeni sahibinin **yeni** zimmetini döner (FR-27). |
| `EmployeeRepository` | Çalışan uçları (`/api/v1/employees`). EMPLOYEE yalnızca kendi kaydını okuyabilir. Üyeler: `EmployeeRepository(_api)`. <br>`fetchActive()`: Zimmet formundaki seçim listesi: yalnızca aktif çalışanlar, soyadı sırasıyla (FR-24, FR-27). <br>`countActiveByDepartment()`: Departman numarası → aktif çalışan sayısı. Departman cevabında sayı yoktur (FR-57, FR-59). <br>`fetchById(id)`: Tek çalışan; Profil'de birim adı için (FR-53). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/assignment_repository_test.dart` | 8 | T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider (FR-22) · T02 kendi zimmetleri, detay ve cihaz geçmişi (FR-23) · T02 zimmetleme: durum her zaman gider, boş not null olur (FR-24) · T02 teslim onayı gövdesizdir (FR-25) · T02 iade: açıklama yalnızca "Hasarlı" ise gider (FR-26) · T02 devir tek istektir ve yeni zimmeti döner (FR-27) · T02 reddedilen istek değişiklik bildirmez; okunamayan cevap bildirir (FR-24, NFR-04) · T02 çalışan listesi yalnızca aktifleri ister (FR-24, FR-27) |
| `test/repositories/employee_repository_test.dart` | 1 | T14 tek çalışan: birim adı okunur (FR-53) |

- Backend: `AssignmentIntegrationTest`.

## 8. Öz denetim listesi

- [ ] Çalışan oturumunda `GET /assignments` çağrılıyor mu? (Beklenen: hayır)
- [ ] Fiziksel durum her üç istekte var mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Fiziksel durum gönderilmezse backend "İyi" yazar | Alan zorunlu parametredir |

## 10. Sonuç ve sapmalar

- Adım 10'da yazıldı. `fetchById` Adım 11'de, `countActiveByDepartment` Adım 13'te eklendi.
