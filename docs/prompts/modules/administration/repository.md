# Prompt: Yönetim · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Kullanıcı, kategori, departman ve denetim uçları |
| Gereksinimler | FR-48 - FR-61 · R09, R11 |
| Dokümanlar | [`docs/modules/administration.md`](../../../modules/administration.md), [`docs/modules/user-role-management.md`](../../../modules/user-role-management.md) |
| Dosyalar | `lib/repositories/user_repository.dart`, `lib/repositories/category_repository.dart`, `lib/repositories/department_repository.dart`, `lib/repositories/audit_repository.dart` |
| Commit'ler | `55025e7`, `dd2b5b8`, `6b25196`, `5113ea4` |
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

<!-- ortak: docs/modules/administration.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/asset-categories` | yok | 200, liste | 401 |
| `POST /api/v1/asset-categories` | `name`, `specType`, `maintenanceIntervalDays` | 201 | 400, 401, 403, 409 |
| `PUT /api/v1/asset-categories/{id}` | aynı | 200 | 400, 401, 403, 404, 409 |
| `GET /api/v1/departments`, `/{id}` | `active` | 200 | 401, 404 |
| `POST /api/v1/departments` | `name`, `description` | 201 | 400, 401, 403, 409 |
| `PUT /api/v1/departments/{id}` | aynı | 200 | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/departments/{id}/status` | `active` | 200 | 400, 401, 403, 404, 409 |
| `GET /api/v1/audit-logs` | `page`, `size`, `action`, `entityType`, `from`, `to` | 200, `PageResponse` | 400, 401, 403 |
| `GET /api/v1/audit-logs/entity-types` | yok | 200, yalnızca kaydı olan türler (canlıda 7) | 401, 403 |

`size` en fazla 100. Kullanılmayan parametreler: `actorUserId`, `entityId`.
<!-- /ortak -->

<!-- ortak: docs/modules/administration.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

| Alan | Mesaj |
|---|---|
| Kategori adı | "Kategori adı zorunludur" · "Ad en fazla 100 karakter" · "Bu isimde bir kategori zaten var" |
| Tür, aralık | "Teknik özellik türü zorunludur" · "Bakım aralığı pozitif olmalı" · "Geçerli bir sayı girin" |
| Departman | "Departman adı zorunludur" · "Departman adı en fazla 100 karakter" · "Açıklama en fazla 255 karakter" · "Bu isimde bir departman zaten var" |
| Tarih aralığı | "Bitiş tarihi başlangıçtan önce olamaz" |

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 409, ad | Başkası aynı adı eklemiş | Mesaj ad alanının altında; girilenler kalır (AC-17) |
| 409, tür | Bu sırada cihaz eklenmiş | "Kategoride cihaz varken teknik özellik türü değiştirilemez"; girilenler kalır |
| 409, departman | Bu sırada çalışan eklenmiş | Backend mesajı; sayı yenilenir |
| 404 | Kayıt yok | Mesaj ve "Geri dön" |
| 401 / 403 | | Giriş ekranı / "Bu işlem için yetkiniz yok" |
| Ağ, 5xx | | Listede hata görünümü; formda yazılanlar kalır, yeni kayıtta "Kayıt oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol edin." eklenir |
<!-- /ortak -->

<!-- ortak: docs/modules/user-role-management.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/users` | yok | 200, liste | 401, 403 |
| `GET /api/v1/users/{id}` | yok | 200 | 401, 403, 404 |
| `POST /api/v1/users` | `employeeId`, `role`, `temporaryPassword` | 201 | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/users/{id}/role` | `role` | 200 | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/users/{id}/status` | `status`: `ACTIVE` veya `DISABLED` | 200 | 400, 401, 403, 404, 409 |
| `GET /api/v1/employees?active=true`, `/employees/{id}` | yok | 200 | 401, 403, 404 |

Aynı role veya duruma geçme isteği 200 döner ve kayıt yazmaz. Kullanılmayan: `PUT /users/{id}`, `/employees` yazma uçları.
<!-- /ortak -->

<!-- ortak: docs/modules/user-role-management.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

| Alan | Mesaj |
|---|---|
| Çalışan, rol | "Çalışan zorunludur" · "Rol zorunludur" |
| Geçici parola | `Validators.newPassword` mesajları |

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 400, parola | Kurala uymuyor | Backend mesajı formun üstünde |
| 403 | Yöneticinin rolü bu sırada düşürülmüş | "Bu işlem için yetkiniz yok"; oturum bilgisi yenilenir |
| 404 | Kullanıcı yok | Mesaj ve "Geri dön" |
| 409, son yönetici | İş kuralı 4 | "Sistemde en az bir aktif yönetici kalmalı" (backend mesajında ham "ADMIN" geçer) |
| 409, hesap var | Aynı anda başkası açmış | "Bu çalışanın zaten bir kullanıcı hesabı var"; aday listesi yenilenir |
| 409, çalışan pasif | Aynı anda pasife alınmış | Backend mesajı; detay yenilenir |
| 401 | Oturum bitti | Giriş ekranı |
| Ağ, 5xx | | Listede hata görünümü; işlemde SnackBar, kayıt yeniden okunur; formda yazılanlar kalır |
<!-- /ortak -->

## 1. Rol ve bağlam

Dört küçük repository yazılır. Kategori ve departman Adım 8'de yalnızca okunuyordu, şimdi yazma eklenir.

### Akış

- **Önce:** `domain.md`, `ApiClient`.
- **Üretir:** dört repository.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Her yönetim işlemi doğru uca, eksiksiz gövdeyle gitsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/administration.md` | "API uç noktaları", "Hata yönetimi" |
| `docs/modules/user-role-management.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- `users`, `asset_categories`, `departments` yazılır; `audit_logs` yalnızca okunur.

### API

- Kategori `PUT`'u üç, departman `PUT`'u iki alanı her zaman gönderir.
- Denetim listesi: Sayfa cevabı `PageResult`'tır: `content`, `page` (0'dan başlar), `size`, `totalElements`, `totalPages`. Diğer üç liste sayfasızdır.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.
- Silme metodu yazılmaz; backend'de ucu yoktur.

### Roller ve yetkiler

- Kullanıcı okuma ve kategori yazma: `ADMIN`, `IT_STAFF`. Kullanıcı yazma, departman yazma, denetim: yalnızca `ADMIN`.
- `EMPLOYEE` kategori ve departmanı yalnızca seçim listesi olarak okur.

### Güvenlik

- Geçici parola yalnızca istek gövdesindedir.

## 5. Adımlar ve onay noktaları

1. `UserRepository`.
2. `CategoryRepository`.
3. `DepartmentRepository`.
4. `AuditRepository`.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `UserRepository` | Kullanıcı uçları (`/api/v1/users`). ADMIN ve IT_STAFF okur, yalnızca ADMIN değiştirir. Kullanıcı silinmez, hesabı kapatılır. Üyeler: `UserRepository(_api)`, `fetchUser(id)`, `changeRole(id, role)`. <br>`changes`: Hesap açılınca, rolü veya durumu değişince haber verir. <br>`fetchAll()`: Bütün kullanıcılar, soyadı sırasıyla. Uç sayfasızdır; arama ve süzgeç almaz (FR-48). <br>`create({employeeId, role, temporaryPassword})`: Hesap onay beklemeden açılır; kişi ilk girişte parolasını değiştirir (FR-52). <br>`changeStatus(id, status)`: Onay ve yeniden açma `ACTIVE`, ret ve kapatma `DISABLED` gönderir (FR-49, FR-51). |
| `CategoryRepository` | Kategori uçları (`/api/v1/asset-categories`). Okuma herkese açıktır, ADMIN ve IT_STAFF yazar. Silme, pasife alma ve tek kayıt okuma ucu yoktur. Üyeler: `CategoryRepository(_api)`, `create(input)`, `update(id, input)`. <br>`changes`: Kategori eklenince veya güncellenince haber verir. <br>`fetchAll()`: Bütün kategoriler, ada göre (FR-15, FR-17, FR-55). |
| `DepartmentRepository` | Departman uçları (`/api/v1/departments`). Okuma herkese açıktır, yalnızca ADMIN yazar. Üyeler: `DepartmentRepository(_api)`, `create(name, description)`. <br>`changes`: Departman eklenince, güncellenince veya durumu değişince haber verir. <br>`fetchActive()`: Cihaz formundaki seçim listesi: yalnızca aktif departmanlar (FR-17, FR-18). <br>`fetchAll()`: Aktif ve pasif bütün departmanlar, ada göre (FR-57). <br>`update(id, name, description)`: Gönderilmeyen açıklama silinir; iki alan da her zaman gider (FR-58). <br>`changeStatus(id, {active})`: Aktif çalışanı olan departman pasife alınamaz: 409 (FR-59). |
| `AuditRepository` | Denetim kaydı uçları (`/api/v1/audit-logs`), yalnızca ADMIN. Yazma ucu yoktur. Üyeler: `AuditRepository(_api)`, `pageSize`. <br>`fetchPage({page, action, entityType, from, to})`: En yeni üstte. `from` ve `to` günleri dahildir; gün sunucunun gününe (UTC) göredir. <br>`fetchEntityTypes()`: Yalnızca kaydı olan türler. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/user_repository_test.dart` | 4 | T02 liste ve tek kullanıcı; haber vermez (FR-48) · T02 hesap açma (FR-52) · T02 durum ve rol (FR-49, FR-50, FR-51) · T02 reddedilen istek haber vermez (FR-51) |
| `test/repositories/catalog_repositories_test.dart` | 7 | T10 boş aralık ve boş açıklama (FR-55, FR-57) · T11 kategori listesi (FR-15, FR-17, FR-55) · T11 kategori ekleme ve güncelleme; boş aralık null gider, listeler haber alır (FR-56) · T11 departman listeleri (FR-17, FR-57) · T11 departman ekleme, güncelleme, durum (FR-58, FR-59) · T11 reddedilen istek haber vermez (FR-59) · T11 departman başına aktif çalışan (FR-57) |
| `test/repositories/audit_repository_test.dart` | 4 | T10 boş kişi, boş kayıt numarası, bilinmeyen işlem (FR-60) · T11 süzgeçler backend parametresi olur (FR-60, NFR-09) · T11 süzgeçsiz istek yalnızca sayfayı gönderir (FR-60) · T11 kayıt türleri; okunamayan cevap server hatası (FR-60) |

- Backend: `PermissionMatrixIntegrationTest` (59 satır), `EmployeeDepartmentIntegrationTest`, `UserServiceTest`.

## 8. Öz denetim listesi

- [ ] Gövdeler birebir mi karşılaştırılıyor?
- [ ] Ret ve kapatma aynı `DISABLED` değerini mi gönderiyor?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Açıklama gönderilmezse silinir | İki alan da her zaman gider |

## 10. Sonuç ve sapmalar

- Adım 13'te yazıldı; `IT_STAFF` iki denetim ucunda da 403 aldı (E7).
