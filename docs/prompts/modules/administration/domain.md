# Prompt: Yönetim · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Hesap, kategori, departman ve denetim modelleri; kuralları |
| Gereksinimler | FR-48 - FR-61 · R13 - R15 |
| Dokümanlar | [`docs/modules/administration.md`](../../../modules/administration.md), [`docs/modules/user-role-management.md`](../../../modules/user-role-management.md) |
| Dosyalar | `lib/models/asset_category.dart`, `lib/models/department.dart`, `lib/models/audit_entry.dart`, `lib/core/user_rules.dart`, `lib/core/audit_text.dart`, `lib/core/catalog_errors.dart`, `lib/core/text_search.dart` |
| Commit'ler | `55025e7`, `a9d1a46`, `dd2b5b8`, `6b25196`, `5113ea4` |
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

<!-- ortak: modules/administration/module-context.md -->
### Yönetimin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `users` | `user_id`, `employee_id` (tekil), `password_hash`, `role`, `account_status` (`PENDING`, `ACTIVE`, `DISABLED`), `must_change_password`, `failed_login_attempts`, `locked_until`?, `last_login_at`?, `approved_by_id`? ve `approved_at`? (birlikte) |
| `asset_categories` | `category_id`, `name` (100, tekil), `spec_type` (`COMPUTER`, `PRINTER`, `NETWORK`, `MONITOR`, `NONE`), `maintenance_interval_days`? (pozitif) |
| `departments` | `department_id`, `name` (100, tekil), `description`? (255), `is_active`, `created_at` |
| `audit_logs` | `audit_id`, `actor_user_id`?, `action`, `entity_type` (50), `entity_id`?, `old_values`? ve `new_values`? (JSONB), `ip_address`?, `created_at` |

- **Tetikleyiciler:** `trg_users_02_guard` pasif çalışanın hesabının açılmasını ve başka aktif yönetici olmadan onaylamayı engeller; `trg_employees_02_deactivate` çalışan pasife alınınca hesabını kapatır; `trg_audit_logs_immutable` denetim satırının değişmesini ve silinmesini engeller.
- **Silme politikası:** kullanıcı silinmez (`trg_users_no_delete`), hesabı kapatılır; departman pasife alınır; kategorinin ne silme ne pasife alma ucu vardır.

### Yönetimin API örnekleri

Sırayla `GET /asset-categories`, `GET /departments` ve `GET /audit-logs` (`content`) satırı:

```json
[{"categoryId": 1, "name": "Yazıcı", "specType": "PRINTER", "maintenanceIntervalDays": 90, "assetCount": 8},
 {"departmentId": 3, "name": "Muhasebe", "description": "Fatura ve ödemeler", "active": true, "createdAt": "2026-12-01T08:00:00Z"},
 {"auditId": 1, "actorUserId": 1, "actorName": "Ad Soyad", "action": "ROLE_CHANGE", "entityType": "users", "entityId": 110,
  "oldValues": {"role": "EMPLOYEE"}, "newValues": {"role": "IT_STAFF"}, "createdAt": "2026-12-26T06:32:00Z"}]
```

Gövdeler sırayla kategori (`POST`, `PUT`), departman (`POST`, `PUT`), departman durumu, hesap açma, rol ve hesap durumu:

```json
[{"name": "Yazıcı", "specType": "PRINTER", "maintenanceIntervalDays": 90}, {"name": "Muhasebe", "description": null}, {"active": false},
 {"employeeId": 34, "role": "EMPLOYEE", "temporaryPassword": "…"}, {"role": "IT_STAFF"}, {"status": "DISABLED"}]
```

Kullanıcı cevabı `GET /auth/me` ile aynı biçimdedir; `approvedAt` ve `approvedById` de gelir.

### Yönetim modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model ve kural | `lib/models/user.dart`, `lib/models/asset_category.dart`, `lib/models/department.dart`, `lib/models/audit_entry.dart`, `lib/core/user_rules.dart`, `lib/core/audit_text.dart`, `lib/core/catalog_errors.dart` |
| Repository | `lib/repositories/user_repository.dart`, `lib/repositories/category_repository.dart`, `lib/repositories/department_repository.dart`, `lib/repositories/audit_repository.dart` |
| Provider | `lib/providers/user_list_provider.dart`, `lib/providers/user_detail_provider.dart`, `lib/providers/category_list_provider.dart`, `lib/providers/department_list_provider.dart`, `lib/providers/audit_list_provider.dart` |
| Ekran | `lib/screens/users/`, `lib/screens/categories/`, `lib/screens/departments/`, `lib/screens/audit/` |
| Backend | `UserController`, `AssetCategoryController`, `DepartmentController`, `NotificationController` (denetim uçları da buradadır) |
<!-- /ortak -->

<!-- ortak: docs/modules/administration.md#Veri modelleri -->
### Veri modelleri

(`?` = boş olabilir)

| Model | Alanlar |
|---|---|
| `AssetCategory` (genişler) | `categoryId`, `name`, `specType` + `maintenanceIntervalDays`?, `assetCount` |
| `Department` (genişler) | `departmentId`, `name`, `active` + `description`? |
| `AuditEntry` (yeni) | `auditId`, `actorUserId`?, `actorName`?, `action`, `entityType`, `entityId`?, `oldValues`?, `newValues`?, `createdAt` |

- `AuditAction` 11 değerlidir (`ck_audit_action`). Bilinmeyen işlem veya kayıt türü hata değildir: ham adıyla gösterilir, çünkü burası salt okunur bir günlüktür.
- `oldValues` ve `newValues` anahtarları kayıt türüne göre değişir; `Map` olarak tutulur, ekranda ortak etiket tablosundan geçer.
<!-- /ortak -->

<!-- ortak: docs/modules/administration.md#İş kuralları -->
### İş kuralları

1. **İçinde cihaz olan kategorinin türü değişmez** (409). Emekli cihaz da sayılır. Formda alan kilitlidir.
2. **Benzer ad engellenir.** Backend yalnızca birebir aynı adı reddeder; "yazıcı" ile "Yazıcı" ayrı kayıt olabilir ve silinemez. Mobil, eldeki listeyle harf farkını yok sayarak karşılaştırır.
3. **Aktif çalışanı olan departman pasife alınamaz** (409).
4. Pasif departman çalışan ve cihaz seçiminde çıkmaz (`?active=true`); var olan kayıtlarda adı görünmeye devam eder.
5. Kategori `PUT`'u üç alanı da ister; gönderilmeyen aralık silinir. Form üçünü de gönderir. Departmanda `description` için de aynıdır.
6. Bakım aralığı "Periyodik bakım ihtiyacı" raporunu değiştirir (`reporting.md`, Ç7).
7. Yeni kategori, cihazı olmasa da Raporlar'daki iki kategori grafiğinde 0 ile çıkar.
8. **Denetim kaydı salt okunurdur.** Mobil hiçbir yazma isteği göndermez; değiştirme ve silmeyi veritabanı da engeller.
9. **Tarih süzgeci sunucunun gününe göredir (UTC).** Kural koddan ve sunucunun saat ayarından çıkarıldı; canlıda bu saatlerde kayıt olmadığı için ölçülemedi (2026-12-28).
    Türkiye'de 00.00 - 03.00 arasındaki işlem bir önceki günün süzgecinde çıkar. Satırdaki saat telefonun saatidir.
10. `CategoryRepository.changes` ve `DepartmentRepository.changes` kendi listelerini yeniler. Cihaz formu ve raporlar açılışta zaten yeniden okur.

**Bilinen eksik.** Backend şunları `audit_logs`'a yazmaz: departman ekleme, güncelleme ve pasife alma; çalışan kaydı; kayıt başvurusu; parola değişikliği; kişinin kendi
telefonu (`DepartmentService`, `EmployeeService` ve `AuthService` okundu). Ekran bunu bilgi satırında söyler ve kaydın eksiksiz olduğunu iddia etmez.

**Bilinen kısıtlar**

| No | Kısıt | Mobildeki karşılığı |
|---|---|---|
| 1 | Tek kategori ucu yok (`GET /{id}` yok) | Form, listeyi yeniden okuyup kaydı bulur; yoksa "Kategori bulunamadı" |
| 2 | Kategori silinemez ve pasife alınamaz | Yeni kayıtta uyarı |
| 3 | Departman cevabında çalışan sayısı yok | Aktif çalışanlar telefonda sayılır |
| 4 | Denetimde tek işlem süzülür, "girişler hariç" denemez (177 kaydın 132'si giriş) | Tür ve tarih süzgeci birlikte kullanılır |
| 5 | Geçersiz `action` hata vermez, boş liste döner | Değer yalnızca enum'dan gönderilir |
| 6 | Kategori adı büyük-küçük harfe duyarlı karşılaştırılır; "yazıcı" ile "Yazıcı" ayrı kayıt olabilir | Telefonda harf farkını yok sayan kontrol (iş kuralı 2) |
| 7 | Departman, çalışan kaydı, kayıt başvurusu, parola ve kendi telefon değişikliği denetim kaydına yazılmaz | Ekranda bilgi satırı ("Bilinen eksik") |
| 8 | Tarih süzgeci UTC gününe göredir | İş kuralı 9 |
<!-- /ortak -->

<!-- ortak: docs/modules/user-role-management.md#Veri modelleri -->
### Veri modelleri

Zorunlu alan eksikse hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

| Model | Alanlar |
|---|---|
| `User` (`models/user.dart`, genişler) | Var olanlar + `approvedAt`?, `approvedById`? |
| `EmployeeOption` (`models/employee.dart`, genişler) | Var olanlar + `active`, `departmentId` |
| `AccountState` (yeni, `core/user_rules.dart`) | Backend'in üç durumundan ekranın dört durumu |

| Ekrandaki durum | Koşul | Ton | İkon |
|---|---|---|---|
| Onay bekliyor | `PENDING` | Turuncu | `hourglass_top` |
| Aktif | `ACTIVE` | Yeşil | `check_circle` |
| Kapalı | `DISABLED` ve `approvedAt` dolu | Gri | `lock` |
| Reddedildi | `DISABLED` ve `approvedAt` boş | Kırmızı | `do_not_disturb_on` |

Backend'de "reddedildi" durumu yoktur. Hiç onaylanmamış kapalı hesap, reddedilmiş başvurudur (`UserService.changeStatus` açıklaması).
<!-- /ortak -->

<!-- ortak: docs/modules/user-role-management.md#İş kuralları -->
### İş kuralları

1. **Durum geçişleri:** Onay bekliyor → Aktif veya Reddedildi · Aktif → Kapalı · Kapalı, Reddedildi → Aktif. "Onay bekliyor"a dönülmez.
2. **Onay geri alınamaz.** Onaylanan hesap kapatılabilir ama yeniden "Onay bekliyor" olmaz.
3. **Kendi hesabı kilitlidir.** Backend, başka aktif yönetici varsa kişinin kendi rolünü düşürmesine ve hesabını kapatmasına izin verir. Mobil bunu hiç sunmaz: yanlış bir
   dokunuş kişiyi uygulamadan çıkarır ve geri dönüşü başkasına bağlıdır (karar 2026-12-28).
4. **Son aktif yönetici korunur** (backend, 409). Canlıda tek yönetici vardır. Kural 3 ile bu hata mobilde yalnızca iki yönetici aynı anda işlem yaparsa görülür.
5. **Çalışan kaydı pasifse hesap açılamaz** (409). Canlıdaki beş kapalı hesabın hepsi böyledir; düğme yerine nedeni yazar.
6. **Hesabı kapatmak çalışanı pasife almaz.** Zimmetler, talepler ve bakımlar olduğu gibi kalır.
7. **Rol yalnızca aktif hesapta değiştirilir.** Backend diğer durumlarda da kabul eder; mobil önce onay ister, böylece kime yetki verildiği bellidir.
8. Değişiklik hemen geçerlidir: backend kullanıcıyı her istekte veritabanından okur. Kapatılan hesabın sonraki isteği 401 alır.
9. Reddedilen kişi yeniden başvuramaz; hesabı zaten vardır ve `register` sessizce geçer. Yönetici "Hesabı aç" ile kabul eder.
10. Geçici parola yalnızca formda durur; kaydedilince silinir, taslağa ve günlüğe yazılmaz.
11. `UserRepository.changes` listeyi, açık detayı ve "Diğer"deki sayıyı yeniler.

**Bilinen kısıtlar**

| No | Kısıt | Mobildeki karşılığı |
|---|---|---|
| 1 | Liste sayfasız ve aramasız gelir | Arama ve süzgeç telefonda yapılır |
| 2 | Cevapta birim ve çalışanın aktifliği yok | Detayda çalışan kaydı ayrıca okunur |
| 3 | Parola sıfırlama ve kilit açma ucu yok | Kilit 15 dakikada kalkar; parolasını unutan için çözüm yoktur, Yardım'da yazar |
| 4 | Rolü düşen veya hesabı kapanan BT personelinin açık işleri üzerinde kalır | Onayda uyarı |
| 5 | Başvurunun kendisi denetim kaydına yazılmaz | `administration.md`, bilinen eksik |
| 6 | Başka aktif yönetici varsa kişi kendi rolünü düşürebilir ve hesabını kapatabilir | Kendi hesabında düğme yok (iş kuralı 3) |
| 7 | Onay geri alınamaz; "reddedildi" durumu yoktur | Onay metninde yazar; hiç onaylanmamış kapalı hesap "Reddedildi" görünür |
| 8 | Reddedilen kişi yeniden başvuramaz, `register` bunu ona söylemez | Yönetici "Hesabı aç" ile kabul eder (iş kuralı 9) |
| 9 | Ad, unvan ve birim uygulamadan düzenlenemez (kapsam dışı) | Yalnızca görünür |
<!-- /ortak -->

## 1. Rol ve bağlam

Yönetim modülü en çok kuralı taşıyan modüldür. Kurallar ekranda değil, denenebilir fonksiyonlardadır.

### Akış

- **Önce:** `User`, `SpecType`, `permissions.dart`.
- **Üretir:** modeller, `user_rules.dart`, `audit_text.dart`, `catalog_errors.dart`.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Kimin hangi hesapta ne yapabileceği ve denetim kaydının nasıl okunacağı tek yerde yazılsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/administration.md` | "Veri modelleri", "İş kuralları" |
| `docs/modules/user-role-management.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `AssetCategory` = `asset_categories`, `Department` = `departments`, `AuditEntry` = `audit_logs`.
- "Reddedildi" durumu `approved_at` boş ve hesap kapalı olmasından çıkarılır.

### API

- Denetim değerleri (`oldValues`, `newValues`) türüne göre değişen nesnelerdir; `Map` olarak okunur.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya rol, hesap durumu gibi enum değeri bilinmiyorsa hata olur. Denetim kaydındaki işlem ve tür bilerek istisnadır: bilinmeyen değer ham adıyla gösterilir, gizlenmez.
- Bilinmeyen işlem ve alan gizlenmez, ham adıyla gösterilir.

### Roller ve yetkiler

- `userOperations` yalnızca `ADMIN`'de ve başkasının hesabında dolu döner.
- `roleSummary` rol seçerken üç rolün yetkisini özetler.

### Güvenlik

- Kendi hesabını kapatma ve rolünü düşürme mobilde hiç sunulmaz; backend yalnızca son yöneticiyi korur.

## 5. Adımlar ve onay noktaları

1. Kategori ve departman modelleri, kategori gövdesi.
2. `AccountState`, `UserOperation`, `userOperations`, `userLockReason`.
3. `AuditAction`, `AuditEntry`, `auditChanges`.
4. `isSameName` ve 409 eşlemesi.

Backend'in geçişi dokümandan farklıysa **DUR** ve sor.

| Enum | Değer (API) ve ekrandaki adı |
|---|---|
| `UserRole` | `ADMIN` Yönetici · `IT_STAFF` BT Personeli · `EMPLOYEE` Çalışan |
| `AccountStatus` | `PENDING` Onay bekliyor · `ACTIVE` Aktif · `DISABLED` Kapalı |
| `SpecType` | `COMPUTER` Bilgisayar · `PRINTER` Yazıcı · `NETWORK` Ağ cihazı · `MONITOR` Monitör · `NONE` Yok |
| `AuditAction` | `CREATE` Eklendi · `UPDATE` Güncellendi · `STATUS_CHANGE` Durum değiştirildi · `ASSIGN` Zimmetlendi · `RETURN` İade alındı · `DELETE` Silindi · `LOGIN_SUCCESS` Giriş yapıldı · `LOGIN_FAILED` Giriş başarısız · `ROLE_CHANGE` Rol değiştirildi · `PASSWORD_RESET` Parola sıfırlandı · `DEACTIVATE` Pasife alındı |

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Kendi rolünüzü ve hesabınızı değiştiremezsiniz" · "Çalışan kaydı pasif olduğu için hesap açılamaz" · "Bütün hesapları, kayıtları ve maliyetleri yönetir" · "Cihaz, zimmet, talep ve bakım işlemlerini yapar" · "Kendi cihazlarını ve taleplerini görür" · "Cihaz konumu" · "Bilgisayar özellikleri" · "Yazıcı özellikleri" · "Ağ cihazı özellikleri" · "Monitör özellikleri" · "Talep yorumu" · "Arıza kaydı" · "Garanti servisi" · "Tedarikçi" · "Satın alma" · "Bilinmeyen kullanıcı" · "Hesap durumu" · "Seri no" · "Garanti başlangıcı" · "Garanti bitişi" · "Fiziksel durum" · "Teknik özellikler" · "Konum kaydı" · "Teknik özellik türü" · "Bakım aralığı (gün)" · "Fatura no" · "Satın alma tarihi" · "Teslim durumu" · "İade durumu" · "Hasar açıklaması" · "İade zamanı" · "İşlem türü" · "Önceki zimmet" · "Teslim onayı zamanı" · "Teslim onayı" · "Başlık" · "Talep türü" · "Öncelik" · "Yorum metni" · "Bakım türü" · "Planlanan tarih" · "Garanti kapsamında" · "Servis sağlayıcı" · "Açıklama" · "Değişen parça" · "Arıza türü" · "Yapılan işlem" · "Çözüm notu" · "Gönderim tarihi" · "Dönüş tarihi" · "Başlatan" · "Oluşan bildirim" · "Kayıtlı olmayan e-posta" · "Yanlış parola" · "Hesap geçici olarak kilitli" · "Hesap onay bekliyor" · "Hesap kapalı" · "Zamanlanmış görev" · "{…} Kayıt oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol edin."

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssetCategory` | Cihaz kategorisi: `GET /asset-categories`. Üyeler: `AssetCategory({id, name, specType, assetCount, maintenanceIntervalDays})`, `id`, `name`, `specType`. <br>`assetCount`: Emekli cihazlar dahil. Sıfır değilse tür değiştirilemez (FR-56). <br>`maintenanceIntervalDays`: Boşsa periyodik bakım yoktur. |
| `Department` | Departman: `GET /departments`. Üyeler: `Department({id, name, active, description})`, `id`, `name`, `description`. <br>`active`: Pasif departman yeni seçimlerde çıkmaz, var olan kayıtlarda adı kalır. |
| `AuditAction` (enum) | Denetim kaydındaki işlemler (`ck_audit_action`). Üyeler: `create`, `update`, `statusChange`, `assign`, `returned`, `delete`, `loginSuccess`, `loginFailed`, `roleChange`, `passwordReset`, `deactivate`, `AuditAction(apiValue, label)`, `apiValue`, `label`. |
| `AuditEntry` | Denetim kaydının bir satırı: `GET /audit-logs`. Salt okunurdur (FR-60, FR-61). Üyeler: `AuditEntry({id, actionName, entityType, createdAt, actorName, entityId, oldValues, newValues})`, `id`, `createdAt`, `entityId`, `newValues`, `action`. <br>`actionName`: Backend'in gönderdiği ad. Bilinmeyen işlem hata değildir, ham adıyla gösterilir. <br>`entityType`: Değişen tablonun adı; bilinmeyen tür de ham adıyla gösterilir. <br>`actorName`: Oturum açmamış kişide ve zamanlanmış işlerde boştur. <br>`oldValues`: Anahtarlar kayıt türüne göre değişir; `core/audit_text.dart` Türkçeye çevirir. |
| `AccountState` (enum) | Hesabın ekrandaki durumu. Backend'de üç durum vardır: hiç onaylanmamış kapalı hesap, reddedilmiş başvurudur (`UserService.changeStatus`). Üyeler: `pending`, `active`, `disabled`, `rejected`, `AccountState(label)`, `label`, `of(user)`. |
| `UserOperation` (enum) | — |
| `userOperations({actor, target, isEmployeeActive})` | `actor`'ün `target` hesabında yapabilecekleri; ilki birincil işlemdir (FR-49, FR-50, FR-51). Boşsa nedeni `userLockReason` söyler. |
| `userLockReason({actor, target, isEmployeeActive})` | Yöneticinin bu hesapta neden işlem yapamadığı; yapabiliyorsa null. |
| `roleSummary(role)` | Rol seçim panelindeki kısa tanım. |
| `auditEntityLabel(entityType)` | Yardımcı fonksiyon |
| `auditActionLabel(entry)` | Yardımcı fonksiyon |
| `auditRecordLabel(entry)` | "Kullanıcı #110"; numarası olmayan kayıtta yalnızca tür. |
| `auditActorLabel(entry)` | Yardımcı fonksiyon |
| `auditChanges({changed, unchanged})` | Kaydın alanları; iç içe değer (`specs`) kendi alanlarına açılır. `unchanged`: iki tarafta da aynı olanlar. |
| `nameConflictOf(error)` | Aynı adı bu sırada başkası eklemişse ad alanının altındaki yazı (AC-17). |
| `catalogFormError(error, {isNew})` | Bir alanın altında gösterilmeyen hata; yoksa null. |
| `isSameName(a, b)` | İki ad yalnızca büyük-küçük harfle mi ayrılıyor? Backend bunu yakalamaz: "yazıcı" ile "Yazıcı" ayrı kayıt olabilir (administration.md iş kuralı 2). |
| `foldForSearch(text)` | Telefonda yapılan aramalar için metni sadeleştirir: büyük-küçük harf ve Türkçe harf farkı kalkar. "OTURUM", "sifre" ve "ŞİFRE" gibi yazımlar aynı sonucu bulur. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/core/user_rules_test.dart` | 4 | T01 dört ekran durumu; onaysız kapalı hesap reddedilmiştir (FR-48) · T03 …, onaylı: … → işlemler (FR-49 - FR-51) · T03 kendi hesabında hiçbir işlem yok, nedeni yazar (FR-50, FR-51) · T04 kullanıcı adresleri üç rolle (FR-48, FR-52, R13) |
| `test/core/audit_text_test.dart` | 9 | T14 11 işlem; bilinmeyen işlem ham adıyla (FR-61) · T14 kayıt türü ve numarası (FR-61) · T14 işlemi yapan: ad, bilinmeyen kullanıcı, sistem (FR-61) · T14 "status" her kayıt türünde kendi enum'uyla (FR-61) · T14 alan ve değer çevirisi (FR-61) · T14 bilinmeyen alan ve değer gizlenmez (FR-61) · T14 null ve "null" metni "Boş" (FR-61) · T14 iç içe teknik özellikler alanlarına açılır, birimiyle (FR-61) · T14 değişen ve değişmeyen alanlar ayrılır (FR-61) |
| `test/core/text_search_test.dart` | 2 | T11 Türkçe harf ve büyük-küçük harf farkı kalkar (FR-24) · T12 benzer ad: yalnızca büyük-küçük harf farkı yok sayılır (FR-56) |
| `test/models/user_test.dart` | 5 | T01 tam cevap modele çevrilir (FR-06) · T01 boş olabilen alanlar null gelebilir (FR-06) · T01 onay alanları dolu veya boş gelebilir (FR-48, FR-49) · T01 bilinmeyen rol hata verir · withMustChangePassword yalnızca o alanı değiştirir (FR-04) |

## 8. Öz denetim listesi

- [ ] Kendi hesabı için işlem listesi boş mu?
- [ ] `"null"` metni "Boş" oluyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Denetim alanları sabit değildir | Ham ada düşme testlidir |
| Türkçe I / İ karşılaştırması | `foldForSearch` ve testi |

## 10. Sonuç ve sapmalar

- Adım 13'te yazıldı; E2 - E7'de bulutta görüldü.
