# Prompt: Zimmet İşlemleri

> Zimmet modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Zimmet listesi, detayı, teslim onayı; zimmetleme, iade ve devir |
| Gereksinimler | FR-22 - FR-27; FR-12 ve FR-74'ün zimmet kısmı · AC-08, AC-09 · K1 - K13 |
| İsterler | R03, R05 - R08, R13, R14, R17, R27 |
| Modül dokümanı | [`docs/modules/assignments.md`](../../../modules/assignments.md) |
| Adım ve commit'ler | Adım 10: `0483dab`, `d70fecf`, `50ddb37`, `5041971`, `2a33b39`, `61eeff3`, `fc7b602`, `a9d1a46`, `239598c`, `d9e12a1` |
| Günlük | [Kayıt 14](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`assignment-list-screen.md`](../../screens/assignment-list-screen.md), [`assignment-detail-screen.md`](../../screens/assignment-detail-screen.md), [`assignment-form-screen.md`](../../screens/assignment-form-screen.md) | Ekranlar | 4 |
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

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-9 ve ana sayfanın kendiliğinden yenilenmesi. 15 ekran, 613 mobil test (32'si golden), CI yeşil.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow`, `StatusChip`, `ActionBar`, `showAppSheet`, `AppTimeline`, `ModuleFab`,
  `GradientHeader`, iskeletler, `FormCard`, `SubmitButton`, `showConfirmDialog`, `can()`, zimmet `AppAction`'ları, `PhysicalCondition`.
  Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/assignments` şu an `ComingSoonScreen` gösteriyor. Ana sayfadaki teslim onayı uyarısı da oraya gidiyor. Cihaz detayında
  "Zimmetle" düğmesi yok. Ana sayfa yenilemesi emülatörde denenmedi.
- **Backend:** Render'da canlı; zimmet uçları hazır ve testli.

### Akış

- **Önce:** cihazlar, talepler, ana sayfanın kendiliğinden yenilenmesi.
- **Üretir:** üç zimmet ekranı; ortak cihaz ve çalışan seçme panelleri, `foldForSearch`.
- **Sonra:** bildirimler (Adım 11).
- **İlişkiler:** zimmet cihazı "Zimmetli", iade "Müsait" yapar; cihazı alana bildirim gider; bakımdaki cihazın zimmeti sürer.

## 2. Amaç

BT ekibi cihazı telefondan zimmetlesin, devretsin, iade alsın; cihazı alan kişi teslim aldığını onaylasın ve kendi zimmetlerini görsün.

- **FR:** FR-22 - FR-27 (zorunlu); FR-12 ve FR-74'ün zimmet kısmı, FR-69'un zimmet soruları. Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** AC-08, AC-09. Modülün kendi kriterleri: K1 - K13 (`docs/modules/assignments.md`)
- **R:** R03, R05, R06, R07, R08, R13, R14, R17, R27

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assignments.md` | Tamamı. Alanlar, ekranlar, 12 iş kuralı, form kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, P4 (hızlı işlem), P7 (işlem çubuğu), golden kuralları |
| `docs/modules/dashboard.md` | Kartlar ve "Kendiliğinden yenileme" |
| `docs/modules/assets.md` | Cihaz detayı, durum değiştirme kuralları |
| `docs/02-functional-requirements.md` | FR-22 - FR-27, NFR'ler, AC-08, AC-09 |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, hataların ele alınması |
| `docs/05-ui-ux-guidelines.md` | Renk tablosu, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Zimmet" yetki tablosu |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/AssignmentController.java`, `controller/EmployeeController.java` | Yollar, metotlar, parametreler |
| `dto/AssignmentDtos.java` | Alan adları, sınırlar, mesajlar |
| `service/AssignmentService.java` | "Kendi" kuralı, `markFaulty`, hasar açıklaması |
| `repository/query/AssignmentQueryRepository.java` | Arama alanları, sıra, filtreler |
| `exception/DatabaseErrorMapper.java` | 400, 404 ve 409 mesajları |
| `database/04_functions.sql`, `database/05_triggers.sql` (repo kökünde) | Durum etkileri |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

Yalnızca `assignments` yazılır. `assets.status` ve fiziksel durum tetikleyiciyle değişir. Zimmet silinmez; kapanan kayıt değiştirilemez.

### API

Sekiz istek: bütün zimmetler, kendi zimmetlerim, detay, cihazın geçmişi, zimmetle, onayla, iade al, devret; seçim için `/employees` ve `/assets`.

## 4. Kısıtlar

- Yalnızca Adım 10. Bildirim, bakım, kullanıcı ekranlarına, çevrimdışı okumaya ve genel aramaya geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- Yeni paket ve yeni ikon eklenmez.
- Zimmet silme veya düzenleme düğmesi yazılmaz. "Geri al" konmaz (iş kuralı 10).
- `EMPLOYEE`'de `GET /assignments`, `GET /assets/{id}/assignments` ve `GET /employees` çağrılmaz.
- Başkasının teslimini onaylama düğmesi hiçbir rolde gösterilmez.
- Ekranda `role == ...`, renk kodu, sabit `fontSize`, `returnedAt == null` ve değişken dışı ölçü yazılmaz.
- Cihaz seçme paneli taşınırken talep testlerinin hiçbir beklentisi değişmez. Cihaz detayının çubuğunda yalnızca modül dokümanındaki
  tablonun değiştirdiği beklentiler değişir; her biri bölüm 10'a yazılır.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır. Testler gerçek sunucuya istek atmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya ekran görüntüsüne girmez.
- Bulutta yalnızca `MOB-TEST-002` cihazının zimmeti değişir.

### Roller ve yetkiler

- `ADMIN` ve `IT_STAFF`: bütün zimmetler, zimmetleme, iade, devir. Aralarında fark yoktur.
- `EMPLOYEE`: yalnızca kendi zimmetleri ve kendi teslim onayı.
- Teslimi **yalnızca cihazı alan kişi** onaylar; yönetici başkasının yerine onaylayamaz.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): `GET /assignments` Y Y N · `/assignments/my` Y Y Y · zimmetle, iade, devir Y Y N. Sahiplik: `AssignmentIntegrationTest.employeeAcknowledgesOnlyOwnAndSeesOnlyOwn`.

### Güvenlik

- Veren ve alan kişi token'dan yazılır.
- Aynı cihaza ikinci açık zimmeti veritabanının tekil dizini engeller; uygulama denetimi atlatılsa da kayıt oluşmaz.
- Çalışan oturumunda yönetim uçları hiç çağrılmaz.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve
CI'ın yeşil olduğu görülür.

1. **Parça 1: Modeller, repository, kurallar (FR-22 - FR-27)**
   1. Bölüm 3'teki backend dosyalarını `docs/modules/assignments.md` ile karşılaştır.
   2. `assignment.dart`, `employee.dart`, `ReturnType`, `OrgSummary`'nin iki sayısı, iki repository.
   3. `permissions.dart`: alt rotalar ve dört yardımcı.
   4. Test: T01, T02, T03.
2. **Parça 2: Liste ve ana sayfa kartları (FR-12, FR-22, FR-23)**
   1. `StatusChip.assignment`, `assignment_list_provider.dart`, liste ekranı, filtre paneli, `/assignments` rotası.
   2. Ana sayfada uyarı, "Aktif zimmet" kartı, "Müsait" kartının açıklaması; `AssignmentRepository.changes` bağlanır.
   3. Test: T04, T06, T07; T05'in liste, T15'in kart, T17'nin liste kısmı.
3. **Parça 3: Detay ve teslim onayı (FR-23, FR-25)**
   1. `/assignments/:id`, `assignment_detail_provider.dart`, bölümler, akış, cihazın zimmet geçmişi, onay.
   2. Test: T08, T09, T10; T05'in detay, T15'in "onaydan sonra uyarı kalkar", T17'nin detay kısmı.
   3. İade ve devir düğmeleri rotaları Parça 4'te geldiği için o parçada eklenir; ara commit'te boş düğme bırakılmaz.
4. **DUR 1:** Liste ve detayın açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız Parça 4'e geçme.
5. **Parça 4: Zimmetle, iade, devir (FR-24, FR-26, FR-27)**
   1. `asset_picker_sheet.dart` `lib/widgets/` altına taşınır (ayrı commit, talep testleri değişmeden geçer); sonra "müsait" kipi eklenir.
   2. `text_search.dart`, çalışan paneli, üç kipli form. `/assignments/new`, `/assignments/:id`'den önce tanımlanır.
   3. Test: T11, T12, T13, T14; T05, T09 ve T17'nin kalanı.
6. **Parça 5: Bağlantılar ve golden (FR-12, FR-69, FR-74)**
   1. "Zimmetle" hızlı işlemi; cihaz detayının çubuğu ve "Zimmet detayını aç"; cihaz ekranlarının zimmet değişikliğini dinlemesi.
   2. Yardım'a dört soru. Golden G9, G10; sekiz görüntünün her birine bak.
   3. Test: T15'in kalanı, T16, T18.
7. **DUR 2:** Üç form kipinin, iki panelin ve müsait cihaz detayının görüntüsünü göster. Onaysız emülatöre geçme; canlı veri bundan sonra değişir.
8. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın
   altındaysa **DUR** ve sor. Ana sayfa yenilemesi E1 ve E2'de denenir.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`),
     `ahmet.yilmaz@itops.local` (`ADMIN`).
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: ekranın öğe listesini al (`uiautomator dump`) → "Giriş yap" düğmesi ve parola alanı
     var mı bak → parola alanına dokun → listeyi yeniden al, odağın **parola alanında** olduğunu gör → ancak o zaman
     `source ~/.itops-env` ile `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
     Çıkıştan sonra da aynı kontrol yapılır.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz.
   - Aynı hesapta iki giriş başarısız olursa **DUR** ve sor.
   - Bulunan her hata için önce testi yaz, sonra düzelt.
9. **Bitiş kontrolü (E9):** `MOB-TEST-002` Müsait, fiziksel durumu "İyi", aktif zimmeti yok. Değilse önce bu düzeltilir.
10. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
11. **DUR 3:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 11'e geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'teki cihaz çubuğu dışında).

### Ekran ve davranış

| Ekran | Rota | Görevi |
|---|---|---|
| `AssignmentListScreen` | `/assignments` | Yetkiliye bütün zimmetler, çalışana kendi listesi |
| `AssignmentDetailScreen` | `/assignments/:id` | Cihaz, kişi, teslim, iade, akış, cihazın geçmişi; teslim onayı |
| `AssignmentFormScreen` | `/assignments/new`, `/assignments/:id/return`, `/assignments/:id/transfer` | Üç kipli tek form |

Teslim onayı onay ister. İade ve devirde fiziksel durum seçilmeden istek gitmez.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/assignment.dart`, `employee.dart`, `enums.dart`, `dashboard_summary.dart`; `lib/repositories/assignment_repository.dart`, `employee_repository.dart`; `lib/core/permissions.dart`; `lib/main.dart` |
| 2 | `lib/providers/assignment_list_provider.dart`; `lib/screens/assignments/assignment_list_screen.dart`; `lib/widgets/status_chip.dart`; `lib/screens/home/`; `lib/core/app_router.dart`, `app_menu.dart` |
| 3 | `lib/providers/assignment_detail_provider.dart`; `lib/screens/assignments/assignment_detail_screen.dart`, `lib/screens/assignments/widgets/` |
| 4 | `lib/screens/assignments/assignment_form_screen.dart`, `widgets/employee_picker_sheet.dart`; `lib/widgets/asset_picker_sheet.dart`; `lib/core/text_search.dart` |
| 5 | `lib/screens/home/widgets/`, `lib/screens/assets/asset_detail_screen.dart`, `lib/providers/asset_*.dart`, `lib/screens/help/help_topics.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/fakes/sample_assignments.dart`; `test/golden/` |
| Görüntü | `docs/screenshots/adim10-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1 ve DUR 2'de görüntüler; emülatörde
senaryo başına sonuç; en sonda öz denetim cevapları ve denenmeyenler.

### Kod

Sınıflar: `AssignmentRepository`, `EmployeeRepository`, `AssignmentListProvider`, `AssignmentDetailProvider`, `AssignmentHistoryProvider`, `AssignInput`, `ReturnInput`, `TransferInput`, `AssignmentFormMode`. Yetki soran fonksiyonlar: `can`, `canAcknowledge`, `canReturn`, `canTransfer`.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K13; AC-08, AC-09
- **Otomatik testler:** T01 - T18, G9, G10. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-22 | K1 | T02, T04, T06 | E1, E6 |
| FR-23 | K2, K3 | T01, T04, T07, T08 | E2, E3 |
| FR-24 | K4, K5, AC-08 | T02, T03, T11, T12 | E1, E5 |
| FR-25 | K6 | T03, T09, T10 | E2, E4 |
| FR-26 | K7, K8, AC-09 | T02, T13 | E4, E5 |
| FR-27 | K9 | T02, T03, T14 | E3 |
| FR-12, FR-74 | K10, K11 | T15, T16 | E1, E2, E6 |
| FR-69 | — | T18 | — |
| R13, R14, R17 | K2, K11 | T03, T05, T07, T09 | E2 |
| R27 | K5, K9 | T12, T14 | E3, E5 |
| NFR-01, NFR-02, NFR-05, NFR-09 - NFR-13 | K12 | T04, T06, T08, T17, G9, G10 | E7, E8 |
| NFR-03, NFR-04 | K7, K13 | T11, T12, T13, T17 | E4, E7 |
| NFR-08 | K6 | T10 | E2 |

FR-69 için emülatör senaryosu yoktur: Yardım ekranı Adım 8.5'te üç rolle denendi, bu adımda yalnızca metin eklenir.

**Emülatörde kalıcı kayıt:** zimmet silinemez. `MOB-TEST-002` üzerinde üç zimmet kaydı kalır, hepsi kapalı; başka cihaza ve üç demo hesabı
dışında kişiye dokunulmaz. E5'te ikinci zimmet, "başka biri önce davrandı" durumunu kurmak için betikle API'den yapılır; bu, üç kayıttan
biridir. Uygulamadan giden ikinci istek reddedilir ve kayıt bırakmaz: geçmiş önce ve sonra sayılır, fazla kayıt varsa **DUR** ve sor.
Deneme yarıda kesilirse ilk iş açık zimmeti iade almaktır.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, sınırlar, mesajlar ve durum etkileri backend dosyalarıyla karşılaştırıldı mı?
- [x] `EMPLOYEE`'de bütün zimmetler, cihaz geçmişi veya çalışan ucu çağrılıyor mu? (Beklenen: hayır)
- [x] `ADMIN` başkasının zimmetinde "Teslim aldım" görüyor mu? (Beklenen: hayır)
- [x] Onay sorusunda "Vazgeç" istek gönderiyor mu? (Beklenen: hayır)
- [x] İade veya devirde fiziksel durum seçilmeden istek gidiyor mu? (Beklenen: hayır)
- [x] Bakımdaki cihazda "Devret" veya "Arızalı yap" görünüyor mu? (Beklenen: hayır)
- [x] `AVAILABLE` veya `DAMAGED` metni herhangi bir ekranda görünüyor mu? (Beklenen: hayır)
- [x] "Aktif zimmet", "Zimmetli" ve "Müsait" kartlarının sayısı açtığı listenin toplamıyla aynı mı? Emülatördeki sayılar kaç?
- [x] Zimmet değişince ana sayfa, cihaz detayı ve cihaz listesi elle yenilenmeden değişti mi?
- [x] Panel taşınınca talep testleri beklentisi değişmeden geçti mi?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] `docs/modules/assignments.md` ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] `MOB-TEST-002` Müsait, "İyi" ve zimmetsiz mi? Bulutta başka cihazın zimmeti değişti mi? (Beklenen: evet; hayır)
- [x] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [x] Gizli bilgi veya sahte veri `lib/`, `test/` ve görüntülere girdi mi? (Beklenen: hayır)
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Bakımdaki cihazın da aktif zimmeti olabilir | Devir 409 alır, kullanıcı nedenini anlamaz | Düğme gizlenir, neden yazılır (iş kuralı 5); T03, T09 |
| `markFaulty` bakımdaki cihazda sessizce atlanır | "Arızalı yapıldı" yanlış mesajı | Mesaj cevaptaki `assetStatus`'tan; T13 |
| Fiziksel durum gönderilmezse "İyi" yazılır | Hasar kaydı kaybolur | Her istekte gönderilir; T02 |
| Durum alanının üç ayrı adı var | Alan sessizce yok sayılır | T02 gövdeyi birebir karşılaştırır |
| Devir **yeni** kaydı döner | Ekranda kapanmış zimmet kalır | Eski detayın yerine yenisi açılır; T14, E3 |
| "Zimmetli" ile "Aktif zimmet" farklı sayıdır | Hata sanılır | İş kuralı 9, kart açıklaması; T15, E6 |
| Onay düğmesi yanlış kişide görünür | 403 | `employeeId` ile karşılaştırma; T03'te `userId` farklı seçilir |
| İade edilmiş cihaz `EMPLOYEE`'ye 403 döner | Bağlantı hata ekranına götürür | Bağlantı yalnızca aktif zimmette; T08 |
| Cihaz panelinin taşınması talep formunu bozar | Adım 9 geriler | Ayrı commit, testler değişmeden geçer |
| Cihaz detayının çubuğu değişir | Durum değiştirme bulunamaz | "İşlemler" altında kalır; T16 |
| `/assignments/new`, `:id` ile eşleşir | "new" numara sanılır | Önce tanımlanır, `:id` yalnızca rakam; T05 |
| Türkçe "I / ı / İ / i" araması | "ışık" yazınca "Işık" bulunmaz | Ortak `text_search.dart`; T11 |
| Testte ağ isteği doğrudan `await` edilir | Test takılır (2026-12-27'de oldu) | Önce başlat, `pumpAndSettle`, sonra `await`; `--timeout 60s` |
| Render uykuda | İlk istek 75 sn sürebilir | Denemeden önce sunucu uyandırılır |
| Parola yanlış alana gider (Adım 9'da oldu) | Gizli bilgi sızar | Giriş ekranı ve odak kontrolü; bölüm 5, madde 8 |
| Deneme yarıda kesilir | `MOB-TEST-002` zimmetli kalır, Adım 12 tıkanır | E9; önce iade |
| Bir günden uzun sürer | Adım 11 kayar | Parça 1-4 önce biter; cihaz detayının yeni çubuğu ve Yardım soruları ertelenebilir, ertelenirse yazılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-27. `0483dab`, `d70fecf` (dokümanlar), `50ddb37` (model, repository, kurallar), `5041971` (liste, kart),
  `2a33b39` (detay, onay), `61eeff3` (DUR 1 düzeltmeleri), `fc7b602` (cihaz panelinin taşınması), `a9d1a46` (üç form), `239598c`
  (bağlantılar) ve kapanış commit'i.
- **Test sonucu:** 727 test geçti, analiz 0 sorun, CI yeşil. Emülatör denemesinden sonra kod değişmedi.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol)

| No | Sonuç |
|---|---|
| E0 | Geçti; cihaz Müsait, "İyi", geçmişi boş |
| E1 | Geçti; #394. Ana sayfaya dönünce Müsait 60 → 59, Zimmetli 62 → 63, Aktif zimmet 65 → 66, elle yenilemeden |
| E2 | Geçti; "Vazgeç" sonrası sunucuda onay yok, "Teslim aldım" sonrası var. Uyarı kartı kalktı, iade ve devir düğmesi yok |
| E3 | Geçti; #394 "Devredildi" olarak kapandı, #395 açıldı, geçmişte iki kayıt |
| E4 | Geçti; yönetici kendi teslimini onayladı, açıklamasız "Hasarlı" iade gönderilmedi, "İyi" ile iade edildi |
| E5 | Geçti; betiğin kaydı #396, formdaki ikinci istek "Bu cihaz artık zimmetlenemez" ile reddedildi. Kayıt sayısı 2 → 3, dördüncü kayıt yok |
| E6 | Geçti; Müsait 60, Zimmetli 62, Aktif zimmet 65: hepsi açılan listenin toplamıyla aynı |
| E7 | Geçti; internetsiz form ve onay mesaj verdi, kayıt değişmedi; liste "Tekrar dene" ile geldi |
| E8 | Geçti; koyu tema, 800 dp, yatay, animasyonsuz. Açık temada tablet ve yatay ayrıca denenmedi |
| E9 | Geçti; cihaz Müsait, "İyi", aktif zimmeti yok |

- **Sapmalar:**
  - Liste ve detay golden'ları DUR 1'de göstermek için Parça 5'ten öne alındı.
  - İki yeni ortak bileşen yazıldı: `CardAction` ve `SearchPicker`. Doküman yeni bileşen beklemiyordu.
  - Müsait cihaz paneli 20 yerine 100 kayıt ister: seçilemeyen ortak cihazlar ilk sayfayı dolduruyor (emülatörde de görüldü).
  - Onaylı çubuk tablosu nedeniyle cihaz detayının bazı beklentileri değişti ("Durumu değiştir" artık "İşlemler" altında). Hızlı işlem ve
    Yardım listelerinin beklentileri yeni maddelerle güncellendi; tanıtım testi düğmeye önce kaydırıyor.
  - Arızalı cihazda devir yerine "Arızalı cihaz devredilemez" yazılır; `EMPLOYEE`'nin filtreli boş listesine ayrı mesaj eklendi.
  - `assignment_form.dart` 308 satır (sınır 300); Adım 14b'de bölünecek.
- **Bulunan ve düzeltilen hatalar:** görüntü incelemesinde bulundu: kart altındaki fazla boşluk, devir formunun yanlış bölüm başlığı,
  "Arızalı yap" satırının boşluğu. Emülatör denemesinde düzeltme gerektiren hata çıkmadı.
- **Emülatörle ilgili sorunlar (uygulama değil):** emülatörün DNS'i çalışmadı, sabit DNS ile açıldı. Mac'te bellek azalınca emülatör ekranı
  yazılımla çizdi, yazılan metin bozuldu ("MOB-TEST" yerine "MM"); `-gpu host` ile beş denemenin beşinde metin doğru yazıldı.
- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (T01 - T18).
  - Alanlar, sınırlar, mesajlar ve durum etkileri backend ile karşılaştırıldı mı? Evet; bulutta üç rolle doğrulandı.
  - `EMPLOYEE` bütün zimmetleri, cihaz geçmişini veya çalışan ucunu çağırıyor mu? Hayır (T07).
  - `ADMIN` başkasının zimmetinde "Teslim aldım" görüyor mu? Hayır (T09). Emülatörde yalnızca kendi zimmetinde görüldü.
  - "Vazgeç" istek gönderiyor mu? Hayır (T10, E2). Fiziksel durum seçilmeden istek gidiyor mu? Hayır (T13, T14).
  - Bakımdaki cihazda "Devret" veya "Arızalı yap" var mı? Hayır (T09, T13); emülatörde denenmedi.
  - Ham durum adı ekranda görünüyor mu? Hayır (T12, T13, E5).
  - Üç kart listeyle aynı mı? Evet (E6).
  - Zimmet değişince ekranlar elle yenilenmeden değişti mi? Evet: ana sayfa E1 ve E2'de, cihaz detayı ve listesi testte (T16).
  - Panel taşınınca talep testleri değişmeden geçti mi? Evet. `backend/` veya `database/` değişti mi? Hayır.
  - Modül dokümanı ile kod aynı mı? Evet, farklar yukarıda.
  - Bulutta başka cihazın zimmeti değişti mi? Bizden giden yazma isteklerinin hepsi `MOB-TEST-002` içindi; sayılar başlangıçtaki hâline döndü.
  - Parola doğrulanmadan gönderildi mi? Hayır. Gizli bilgi sızdı mı? Hayır.
- **Denenmeyenler:** bakımdaki ve arızalı cihazın zimmeti, "Arızalı yap" (yalnızca testli), iki telefonun aynı anda göndermesi (E5'te ilk
  istek betikten geldi), gerçek telefon, ekran okuyucu.
- **Kalıcı kayıtlar:** #394, #395 ve #396, üçü de kapalı. `MOB-TEST-002` "Müsait" ve "İyi". Demo hesaplarına bildirim gitti.
- **Bilinen küçük işler (Adım 14b):** seçilemeyen cihazın ikonu soluk değil; alt menüdeki bir sekmede Android geri tuşu ana sayfaya dönmek
  yerine uygulamadan çıkıyordu (aynı gün ayrı işte düzeltildi). Başkasının yaptığı değişiklik ana sayfada kendiliğinden görünmez, aşağı çekmek gerekir (`dashboard.md` kuralı).
- **Güncellenen dokümanlar:** `07`, `modules/assignments.md`, `modules/dashboard.md`, `modules/assets.md`, `modules/design-system.md`,
  `PROMPT_LOG.md`, `CLAUDE.md`.
