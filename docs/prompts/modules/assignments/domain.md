# Prompt: Zimmet · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Zimmet, çalışan, filtre ve istek gövdeleri; zimmet kuralları |
| Gereksinimler | FR-22 - FR-27 · R06, R07 |
| Dokümanlar | [`docs/modules/assignments.md`](../../../modules/assignments.md) |
| Dosyalar | `lib/models/assignment.dart`, `lib/models/assignment_filters.dart`, `lib/models/employee.dart` |
| Commit'ler | `50ddb37`, `5041971`, `dd2b5b8`, `49a9145`, `28d0430` |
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

<!-- ortak: docs/modules/assignments.md#Veri modelleri -->
### Veri modelleri

Zamanlar ISO-8601'dir. Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

**`Assignment`** (`models/assignment.dart`, backend `AssignmentItem`). Liste, detay ve bütün işlemler **aynı** nesneyi döner.

| Grup | Alanlar |
|---|---|
| Cihaz | `assignmentId`, `assetId`, `assetTag`, `categoryName`, `brand`, `model`, `assetStatus`, `serialNumber`? |
| Kişi | `employeeId`, `employeeName`, `departmentName`, `employeeTitle`? |
| Teslim | `assignedAt`, `assignedByName`, `deliveryCondition`, `notes`?, `acknowledgedAt`? |
| İade | `returnedAt`?, `returnedByName`?, `returnType`?, `returnCondition`?, `damageDescription`? |

`assetStatus` cihazın **bugünkü** durumudur, zimmetin durumu değildir: eski bir zimmette cihaz artık başkasında olabilir.

**`AssignmentState`** (mobil; backend'de böyle bir alan yoktur, tarihlerden çıkarılır)

| Durum | Koşul | Etiket |
|---|---|---|
| `pending` | `returnedAt` ve `acknowledgedAt` boş | Teslim bekliyor |
| `received` | `returnedAt` boş, `acknowledgedAt` dolu | Teslim alındı |
| `returned` | `returnedAt` dolu, `returnType = RETURN` | İade edildi |
| `transferred` | `returnedAt` dolu, `returnType = TRANSFER` | Devredildi |

İlk ikisi **aktif** zimmettir.

**`ReturnType`** (`enums.dart`, yeni): `RETURN`, `TRANSFER`. `PhysicalCondition` hazır: Yeni, İyi, Orta, Kötü, Hasarlı.

**`EmployeeOption`** (`models/employee.dart`, backend `EmployeeResponse`): `employeeId`, `firstName`, `lastName`, `departmentName`, `jobTitle`?.
Cevaptaki e-posta ve telefon bu ekranda gerekmez, okunmaz.

**`OrgSummary`**'ye iki sayı eklenir: `activeAssignments`, `pendingAcknowledgements`. Aynı cevapta zaten gelir, yeni istek yoktur.
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#İş kuralları -->
### İş kuralları

1. **Akış** (veritabanı uygular; `ADMIN` ve `IT_STAFF` aynıdır):

   | İşlem | Zimmet | Cihazın durumu | Cihazın fiziksel durumu |
   |---|---|---|---|
   | Zimmetle | Yeni kayıt, "Teslim bekliyor" | Müsait → Zimmetli | Teslim durumu olur |
   | Teslim onayı | "Teslim alındı" | Değişmez | Değişmez |
   | İade al | "İade edildi" | Zimmetli → Müsait; Bakımda ve Arızalı aynen kalır | İade durumu olur |
   | İade al + "Arızalı" yap | "İade edildi" | Zimmetli → Müsait → Arızalı | İade durumu olur |
   | Devret | Eski "Devredildi", yeni "Teslim bekliyor" | Zimmetli kalır | Devir durumu olur |

2. Yalnızca **Müsait** ve **ortak kullanımda olmayan** (`departmentId` boş) cihaz, yalnızca **aktif** çalışana zimmetlenir. Bir cihazın aynı anda
   tek aktif zimmeti olur.
3. **Teslimi yalnızca cihazı alan kişi onaylar.** `ADMIN` başkasının yerine onaylayamaz (403). `ADMIN` ve `IT_STAFF` kendilerine zimmetli
   cihazı onaylar. Karşılaştırma `employeeId` ile yapılır. Onay beklemek iade ve deviri engellemez. İkinci onay isteği hata vermez, aynı kaydı döner.
4. Hasarlı iade cihazı kendiliğinden "Arızalı" yapmaz, cihaz "Müsait" olur. "Arızalı" yapmak yetkilinin ayrı seçimidir.
5. **Devir yalnızca cihaz "Zimmetli" iken olur.** Bakımdaki cihazın da sahibi olabilir (canlıda 65 aktif zimmetin 3'ü); devir istenirse backend
   409 döner. Düğme bu yüzden gösterilmez. İade her durumda alınabilir.
6. "Arızalı yap" yalnızca iadeden sonra cihaz Müsait olduysa uygulanır; bakımdaki cihazda backend bunu **sessizce atlar**. Anahtar bu yüzden
   yalnızca "Zimmetli" cihazda görünür, sonuç mesajı da isteğe göre değil cevaptaki `assetStatus`'a göre yazılır.
7. Fiziksel durum her istekte gönderilir. Gönderilmezse backend "İyi" yazar ve hasar kaydı kaybolur.
8. "Hasarlı" seçiminden vazgeçilirse yazılmış açıklama gönderilmez.
9. **İki sayı aynı değildir:** "Zimmetli" kartı durumu Zimmetli olan cihazları (62), "Aktif zimmet" kartı açık zimmetleri (65) sayar; fark sahibi olan
   bakımdaki cihazlardır. Her kart kendi saydığı listeyi açar, sayı ile listenin toplamı aynı çıkar.
10. "Geri al" yoktur: iade ve onay geri alınamaz, zimmet yeni sahibine bildirim gönderir.
11. Her işlem güncel kaydı döner, ekranda o gösterilir. `AssignmentRepository.changes` zimmet listesini, cihaz listesini, açık cihaz detayını ve
    ana sayfayı yeniler; zimmet, cihazın da durumunu değiştirdiği için cihaz ekranları da bunu dinler.
12. Notun ve açıklamanın başındaki ve sonundaki boşluk atılır; boş not `null` gider.

**Bilinen kısıtlar**

Backend'de bulunan uyumsuzluklar (backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Onay bekleyen sayısı var (`pendingAcknowledgements`) ama listede süzen parametre yok | Yönetim tarafında filtre sunulmaz; sayı kartın açıklamasında, durum satırın etiketinde görünür |
| 2 | Bakımdaki cihaz devredilemez, mesajı da yanıltıcıdır ("yalnızca AVAILABLE...") | "Devret" gösterilmez, nedeni yazılır (iş kuralı 5) |
| 3 | `markFaulty` bakımdaki cihazda sessizce atlanır | Anahtar gizlenir, sonuç cevaptan okunur (iş kuralı 6) |
| 4 | Müsait cihaz listesi ortak kullanımdakileri de içerir, süzen parametre yok | Panelde pasif gösterilir |
| 5 | İki hata mesajında ham durum adı var ("AVAILABLE", "DAMAGED") | Mobil kendi cümlesini yazar ("Sunucudan gelen hatalar") |
| 6 | Zimmet cevabında cihaz türü (`specType`) yok | Satırda zimmet durumunun ikonu |
| 7 | Zimmet bildirimi cihaz numarasını taşır, zimmet numarasını taşımaz | Adım 11: bildirim cihaz detayını açar, oradan zimmet detayına geçilir |
| 8 | Eski sahibine iade veya devir bildirimi gitmez | Kendi listesinde görür; ekran bildirim gittiğini söylemez |

Diğerleri:

- Hesabı olmayan veya kapalı çalışana da zimmet yapılabilir (canlıda 55 aktif çalışanın 2'si); o kişi teslimi onaylayamaz, kayıt "Teslim bekliyor"
  kalır. Çalışan listesi hesabın olup olmadığını söylemez.
- `EMPLOYEE` zimmeti reddedemez; yanlışlık varsa talep açar.
<!-- /ortak -->

## 1. Rol ve bağlam

Zimmetin durumu backend'de alan olarak yoktur; modelin ilk işi onu tarihlerden çıkarmaktır.

### Akış

- **Önce:** `AssetStatus`, `PhysicalCondition`, `PageResult`.
- **Üretir:** zimmet modelleri ve üç istek gövdesi.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

"Teslim bekliyor", "Teslim alındı", "İade edildi", "Devredildi" her ekranda aynı kuralla belirlensin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assignments.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `Assignment` = `assignments` ve cihaz, çalışan, departman adları. `Employee` = `employees`.

### API

- Liste, detay ve işlemler aynı nesneyi döner. Gövdeler: `AssignInput`, `ReturnInput`, `TransferInput`.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.
- `assetStatus` cihazın bugünkü durumudur; zimmetin durumu olarak gösterilmez.
- Fiziksel durum her gövdede zorunludur.

### Roller ve yetkiler

- `canAcknowledge`: yalnızca cihazı alan kişi, rolü ne olursa olsun. `canReturn`, `canTransfer`: `ADMIN`, `IT_STAFF`.
- `EMPLOYEE` seçenekleri: Onay bekleyen, Aktif, Geçmiş.

### Güvenlik

- `toCacheJson` not, seri numarası ve hasar açıklaması yazmaz.

## 5. Adımlar ve onay noktaları

1. `AssignmentState`: `returnedAt` ve `returnType`, yoksa `acknowledgedAt` üzerinden.
2. `Assignment.fromJson`.
3. Üç istek gövdesi.
4. `AssignmentStateFilter` ve `AssignmentFilters.initial`.
5. `Employee`.
6. Kurallar `permissions.dart` içinde.

Backend cevabında beklenmeyen alan varsa **DUR** ve sor.

| Enum | Değer (API) ve ekrandaki adı |
|---|---|
| `PhysicalCondition` | `NEW` Yeni · `GOOD` İyi · `FAIR` Orta · `POOR` Kötü · `DAMAGED` Hasarlı |

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssignmentState` (enum) | Zimmetin durumu. Backend'de böyle bir alan yoktur, tarihlerden çıkarılır. Üyeler: `pending`, `received`, `returned`, `transferred`, `AssignmentState(label)`, `label`. <br>`isActive`: Cihaz hâlâ bu kişide mi? |
| `Assignment` | Bir cihazın bir çalışana verilmesi. Liste, detay ve bütün işlemler aynı nesneyi döner (FR-22 - FR-27). Üyeler: `Assignment({id, assetId, assetTag, categoryName, brand, model, assetStatus, employeeId, employeeName, departmentName, assignedAt, assignedByName, deliveryCondition, state, serialNumber, employeeTitle, notes, acknowledgedAt, returnedAt, returnedByName, returnCondition, damageDescription})`, `id`, `assetId`, `assetTag`, `categoryName`, `brand`, `model`, `serialNumber`, `employeeId`, `employeeName`, `departmentName`, `employeeTitle`, `assignedAt`, `assignedByName`, `deliveryCondition`, `notes`, `acknowledgedAt`, `returnedAt`, `returnedByName`, `returnCondition`, `damageDescription`, `state`, `assetName`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. Not ve hasar açıklaması yazılmaz. <br>`assetStatus`: Cihazın bugünkü durumu; zimmetin durumu değildir. Eski zimmette cihaz artık başkasında olabilir. |
| `AssignInput` | Zimmetleme isteği (FR-24). Üyeler: `AssignInput({assetId, employeeId, condition, notes})`, `assetId`, `employeeId`, `condition`, `notes`, `toJson()`. |
| `ReturnInput` | İade isteği (FR-26). Üyeler: `ReturnInput({condition, damageDescription, markFaulty})`, `condition`, `damageDescription`, `toJson()`. <br>`markFaulty`: İadeden sonra cihaz "Arızalı" yapılsın mı? |
| `TransferInput` | Devir isteği (FR-27). Üyeler: `TransferInput({newEmployeeId, condition, damageDescription})`, `newEmployeeId`, `condition`, `damageDescription`, `toJson()`. |
| `AssignmentStateFilter` (enum) | Zimmet listesinin durum filtresi. Üyeler: `active`, `past`, `AssignmentStateFilter(label)`, `label`, `matches(assignment)`. <br>`pending`: Yalnızca kendi zimmetlerini görende: backend'in listede böyle bir parametresi yoktur. |
| `AssignmentFilters` | Zimmet listesinin araması ve filtreleri (FR-22, FR-23). Üyeler: `AssignmentFilters({query, state, mine})`, `query`, `state`, `isEmpty`. <br>`AssignmentFilters.initial({showsAll, name, query})`: Listenin ilk hali. `name` adresteki `?filter=` değeridir: `pending`, `active`, `past` veya `all`. Verilmezse bütün zimmetleri gören rolde "Aktif", kendi zimmetlerini görende hepsi. <br>`optionsFor(showsAll)`: Rolün seçebileceği durumlar. <br>`mine`: Yönetici ve BT personelinin kendi zimmetleri. |
| `EmployeeOption` | Çalışan kaydı: `GET /employees` (FR-24, FR-27, FR-48, FR-52, FR-53). E-posta ve telefon kullanıcı cevabında da vardır, burada okunmaz. Üyeler: `EmployeeOption({id, firstName, lastName, departmentName, departmentId, isActive, jobTitle})`, `id`, `firstName`, `lastName`, `departmentName`, `departmentId`, `jobTitle`, `fullName`. <br>`isActive`: Pasif çalışanın hesabı açılamaz (FR-51). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/assignment_test.dart` | 5 | T01 aktif zimmetin alanları okunur (FR-22, FR-23) · T01 iade alanları okunur (FR-26) · T01 durum tarihlerden çıkarılır (FR-22, FR-25) · T01 zorunlu alan eksikse veya değer bilinmiyorsa hata olur · T01 çalışan seçeneği okunur, unvan boş olabilir (FR-24) |
| `test/core/assignment_rules_test.dart` | 5 | T03 teslimi yalnızca cihazı alan kişi, bir kez onaylar (FR-25) · T03 aktif zimmet, cihazın durumu ne olursa olsun iade alınır (FR-26) · T03 devir yalnızca cihaz "Zimmetli" iken olur (FR-27) · T03 yalnızca müsait ve kişisel cihaz zimmetlenir (FR-24) · T03 alt adreslerin gerektirdiği işlem (FR-23 - FR-27, R13) |

## 8. Öz denetim listesi

- [ ] Üç gövdedeki durum alanının adı backend ile aynı mı?
- [ ] `userId` ile `employeeId` karışıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Durum alanının üç adı vardır | Test gövdeyi birebir karşılaştırır |

## 10. Sonuç ve sapmalar

- Adım 10, Parça 1'de yazıldı.
