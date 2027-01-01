# Prompt: Yönetim modülü

> Yönetim modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Kullanıcı ve rol, kategori, departman, denetim kaydı |
| Gereksinimler | FR-48 - FR-52, FR-55 - FR-61 · AC-02, AC-13, AC-17, AC-18, AC-19 · K1 - K12 |
| İsterler | R03, R05 - R09, R13 - R17, R20, R27 |
| Modül dokümanı | [`docs/modules/user-role-management.md`](../../../modules/user-role-management.md), [`docs/modules/administration.md`](../../../modules/administration.md) |
| Adım ve commit'ler | Adım 13: `1b4860e`, `3baca88`, `fb19ce6`, `dd2b5b8`, `6b25196`, `5113ea4`, `60ca96a` |
| Günlük | [Kayıt 17](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`user-list-screen.md`](../../screens/user-list-screen.md), [`user-detail-screen.md`](../../screens/user-detail-screen.md), [`user-form-screen.md`](../../screens/user-form-screen.md), [`category-list-screen.md`](../../screens/category-list-screen.md), [`category-form-screen.md`](../../screens/category-form-screen.md), [`department-list-screen.md`](../../screens/department-list-screen.md), [`department-form-screen.md`](../../screens/department-form-screen.md), [`audit-list-screen.md`](../../screens/audit-list-screen.md) | Ekranlar | 4 |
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

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-12. 24 ekran, 1024 mobil test (76 golden), 228 backend testi, CI yeşil. Bu, son modül adımıdır.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow`, `InitialsAvatar`, `ModuleBadge`, `StatusChip`, `FilterMenu`, `AppSearchBar`, `ModuleFab`,
  `GradientHeader`, `SectionCard`, `ActionBar`, `showAppSheet`, `showConfirmDialog`, `SearchPicker`, `DateField`, `FormCard`, `SubmitButton`, `FormSubmitProvider`,
  `AsyncView`, `SkeletonList`, `foldForSearch`, `Validators.newPassword`, dört kullanıcı `AppAction`'ı. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/users` `ComingSoonScreen` gösteriyor; kategori, departman ve denetim kaydı rotası yok.
- **Backend:** Render'da canlı, gereken uçların hepsi hazır. Yetki testinde 46 satır var; kategori, departman ve denetim kaydı satırları eksik.
- **Bulut:** 60 kullanıcı; Fatma Şahin (#110) ve Burak Arslan (#9) "Onay bekliyor". Tek aktif yönetici `ahmet.yilmaz@itops.local`.

### Akış

- **Önce:** bütün modüller; yönetim onların kullandığı hesap, kategori ve departmanı düzenler.
- **Üretir:** sekiz ekran dosyası; ortak `RecordLoader`, `UnsavedChangesScope`, `PasswordField`.
- **Sonra:** aynı adımda genel arama (`../search/README.md`), ardından kapanış (Adım 14).
- **İlişkiler:** onaylanan kişi giriş yapar; kategori cihaz formunu ve bakım aralığını, departman cihaz ve raporları etkiler; bütün önemli işlemler denetim kaydına düşer.

## 2. Amaç

Yönetici başvuruları, rolleri, kategori ve departmanları telefondan yönetsin ve kimin neyi değiştirdiğini görsün.

- **FR:** FR-48 - FR-52, FR-55 - FR-61 (zorunlu); FR-69. Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** AC-02 (ikinci yarısı), AC-17, AC-18, AC-19. Modüllerin kendi kriterleri: K1 - K12
- **R:** R02, R03, R05, R06, R07, R08, R09, R13, R14, R15, R16, R17, R20, R27, R28

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/user-role-management.md`, `docs/modules/administration.md` | Tamamı. Alanlar, metinler, iş kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, golden kuralları |
| `docs/modules/dashboard.md`, `docs/modules/assets.md`, `docs/modules/tickets.md`, `docs/modules/assignments.md`, `docs/modules/maintenance.md` | Menü, listelere giden bağlantılar |
| `docs/02-functional-requirements.md` | Yukarıdaki FR, NFR ve AC'ler |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, Render ve CI |
| `docs/05-ui-ux-guidelines.md` | Ekran listesi, menü, renkler |
| `docs/06-authentication-authorization.md` | "Kategori, departman, denetim kaydı ve arıza", "Kullanıcı, rol ve profil" tabloları |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/UserController.java`, `service/UserService.java`, `service/LastAdminGuard.java` | Uçlar, geçişler, 409 mesajları |
| `controller/AssetCategoryController.java`, `service/CatalogService.java` | Kategori alanları, tür kilidi |
| `controller/DepartmentController.java`, `service/DepartmentService.java` | Departman alanları, pasife alma kuralı |
| `controller/NotificationController.java`, `repository/query/NotificationQueryRepository.java` | Denetim süzgeçleri, sıra, gün sınırı |
| `config/SecurityConfig.java`, `exception/DatabaseErrorMapper.java` | Yetki, hata kodları |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

`users`, `asset_categories`, `departments` yazılır; `audit_logs` yalnızca okunur. Kullanıcı ve kategori silinmez; departman pasife alınır.

### API

`/users` (5 uç), `/asset-categories` (3), `/departments` (4), `/audit-logs` (2) ve seçim için `/employees`.

## 4. Kısıtlar

- Yalnızca Adım 13. Çevrimdışı okuma, form taslağı, `integration_test`, arıza kaydı ve parola değişimi yapılmaz.
- **`backend/` altında yalnızca `src/test/java/com/itops/manager/integration/PermissionMatrixIntegrationTest.java` değişir.** `database/` ve
  `docs/00-hoca-duyurusu.md` değişmez. Yeni satırlardan biri kırmızı çıkarsa backend düzeltilmez: **DUR** ve sor.
- Paket ve ikon eklenmez. `PUT /users/{id}` ve `/employees` yazma uçları çağrılmaz.
- Kendi hesabında rol ve durum işlemi gösterilmez. Denetim kaydı için yazma isteği yazılmaz.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır, testler gerçek sunucuya istek atmaz.
- Beklentisi değişebilecek testler yalnızca şunlardır: `/users` için `ComingSoonScreen` bekleyenler, "Diğer" menüsünün ve yetki tablosunun listeleri, ana sayfa arama
  çubuğunun yazısı ve hedefi, Yardım'ın soru listesi. Her biri bölüm 10'a yazılır.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya dokümana girmez.
- `POST /notifications/generate` çağrılmaz.
- **Bulutta yalnızca Fatma Şahin'in hesabı değişir; 1 kategori ve 1 departman eklenir.** Demo hesaplarının rolü ve parolası değiştirilmez, Burak Arslan'a dokunulmaz.

### Roller ve yetkiler

- `ADMIN`: bütün işlemler; kendi rolünü ve hesabını değiştiremez.
- `IT_STAFF`: kullanıcıları **salt okunur** görür, kategori ekler ve düzenler. Departman ve denetim kaydına erişemez.
- `EMPLOYEE`: hiçbir yönetim ekranını göremez; kategori ve departman adlarını yalnızca backend'in okuma ucundan alabilir.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): kullanıcı okuma Y Y N, yazma Y N N · kategori okuma Y Y Y, yazma Y Y N · departman okuma Y Y Y, yazma Y N N · denetim Y N N.

### Güvenlik

- Rol ve hesap durumu her istekte veritabanından okunur; değişiklik eski token için de hemen geçerlidir.
- Son aktif yönetici kapatılamaz ve rolü düşürülemez (`LastAdminGuard`).
- Denetim satırı veritabanında değiştirilemez ve silinemez.
- Geçici parola yalnızca istekte bulunur.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve CI'ın yeşil olduğu görülür.

1. **Parça 1: Doküman düzeltmeleri ve backend yetki testi (R15)**
   1. Onaylanan düzeltmeleri `docs/03`, `05`, `06`, `07` ve modül dokümanlarına işle; ayrı commit.
   2. `PermissionMatrixIntegrationTest`'e `user-role-management.md` "Yetkilendirme"deki 13 satırı ekle. Backend testlerini yerelde `itops_mobile_test`'te çalıştır.
   3. Bu dosyayı **tek başına** commit'le ve push'la. CI bitene kadar başka push yapma; yeni push süren CI'ı iptal eder.
   4. CI'ın iki işinin bitiş saatini `gh run view` ile al, kullanıcıya yaz.
2. **DUR 1: Render'ın CI'ı beklediğinin doğrulanması.** Push'tan hemen sonra kullanıcıya şu adımları yaz, cevabını bekle:
   1. Render → `mobil-itops-manager` servisi → **Settings** → **Auto-Deploy** değeri **After CI Checks Pass** mi?
   2. **Events** sayfasını aç. GitHub Actions sürerken bu commit için "Deploy started" satırı **olmamalı**.
   3. CI yeşil olunca sayfayı yenile; "Deploy started" satırının saatini bana yaz.
   4. Beklenen: deploy saati, CI'ın son işinin bitişinden sonradır ve deploy "live" olur. Sonra `GET /api/health` 200 döner.

   Deploy CI bitmeden başladıysa ayar çalışmıyordur: sonucu olduğu gibi yaz, `README.md` düzeltmesini öner. Deploy hiç başlamadıysa Root Directory ayarına birlikte bakılır.
   Cevap beklenirken Parça 2'nin kodu yazılabilir, push edilmez.
3. **Parça 2: Kullanıcılar (FR-48 - FR-52)**
   1. Model, `user_rules.dart`, repository, provider'lar, liste, detay, işlemler, hesap açma, "Diğer"deki sayı.
   2. Test: T01 - T03, T05 - T09, T04'ün kullanıcı kısmı. Golden G17.
4. **DUR 2:** Kullanıcı listesinin ve detayının (onay bekleyen, aktif, kendi hesabı) açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız Parça 3'e geçme.
5. **Parça 3: Kategori ve departman (FR-55 - FR-59)**: yeni `AppAction` ve `AppSection`'lar, okumanın `CategoryRepository`'ye taşınması, dört ekran. Test: T10 - T13, T04'ün ilgili kısmı.
6. **Parça 4: Denetim kaydı (FR-60, FR-61)**: metin tablosu, liste, süzgeçler, ayrıntı paneli. Test: T14, T15, T04'ün ilgili kısmı. Golden G18.
7. **DUR 3:** Kategori, departman ve denetim kaydı ekranlarının açık ve koyu görüntüsünü göster. Onaysız emülatöre geçme; canlı veri bundan sonra değişir.
8. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın altındaysa **DUR** ve sor.
   Emülatör, kullanıcı Docker ve diğer Claude oturumu için "kapattım" dedikten sonra `-gpu host -dns-server 8.8.8.8` ile açılır.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`), `ahmet.yilmaz@itops.local` (`ADMIN`).
     Fatma Şahin (`fatma.sahin@itops.local`) da aynı yolla ve aynı `DEMO_PASSWORD` ile girer (kullanıcı teyidi, 2026-12-28).
     Kapalı hesapla beklenen reddedilme, başarısız deneme sayısına katılmaz; bir kez yapılır.
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: `uiautomator dump` → "Giriş yap" düğmesi ve parola alanı var mı bak → parola alanına dokun → listeyi yeniden al, odağın
     **parola alanında** olduğunu gör → ancak o zaman `source ~/.itops-env` ile `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz. Aynı hesapta iki giriş başarısız olursa **DUR** ve sor.
   - **Her kullanıcı işleminden önce** ekrandaki e-postanın `fatma.sahin@itops.local` olduğu ekrandan okunur. Değilse betik durur.
   - **Her kayıttan önce** formdaki ad ekrandan okunur; "MOB-TEST " ile başlamıyorsa kaydedilmez.
   - Rol denemesinin sonunda Fatma'nın rolü API'den okunur; `EMPLOYEE` değilse başka senaryoya geçilmez, önce bu düzeltilir.
   - Fazladan kayıt veya başka hesapta değişiklik görülürse **DUR** ve sor. Bulunan her hata için önce testi yaz, sonra düzelt.
9. **Bitiş kontrolü (E9):** `user-role-management.md` "Kalıcı değişiklikler" tablosu API ile satır satır karşılaştırılır; diğer 59 hesabın rolü ve durumu E0 ile aynıdır.
10. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
11. **DUR 4:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 14'e geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'te sayılanlar dışında).

### Ekran ve davranış

| Ekran | Rota | Rol |
|---|---|---|
| `UserListScreen`, `UserDetailScreen` | `/users`, `/users/:id` | `ADMIN`, `IT_STAFF` (salt okunur) |
| `UserFormScreen` | `/users/new` | `ADMIN` |
| `CategoryListScreen`, `CategoryFormScreen` | `/categories`, `/categories/new`, `/categories/:id/edit` | `ADMIN`, `IT_STAFF` |
| `DepartmentListScreen`, `DepartmentFormScreen` | `/departments`, `/departments/new`, `/departments/:id/edit` | `ADMIN` |
| `AuditListScreen` | `/audit-logs` | `ADMIN` |

Rol, hesap ve pasife alma işlemleri onay ister; yapılamayan işlemin nedeni ekranda yazar.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `PermissionMatrixIntegrationTest.java`; `docs/` düzeltmeleri |
| 2 | `lib/models/user.dart`, `employee.dart`; `lib/core/user_rules.dart`; `lib/repositories/user_repository.dart`; `lib/providers/user_list_provider.dart`, `user_detail_provider.dart`; `lib/screens/users/`; `lib/screens/more/more_screen.dart`; `lib/widgets/status_chip.dart`; `lib/core/app_router.dart`, `permissions.dart`; `lib/main.dart` |
| 3 | `lib/models/asset_category.dart`, `department.dart`; `lib/repositories/category_repository.dart`, `department_repository.dart`, `asset_repository.dart`; `lib/providers/category_list_provider.dart`, `department_list_provider.dart`; `lib/screens/categories/`, `departments/`; `lib/core/app_menu.dart`, `app_colors.dart`, `permissions.dart`, `app_router.dart` |
| 4 | `lib/models/audit_entry.dart`; `lib/core/audit_text.dart`; `lib/repositories/audit_repository.dart`; `lib/providers/audit_list_provider.dart`; `lib/screens/audit/` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/golden/` |
| Görüntü | `docs/screenshots/adim13-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1'de Render adımları ve saat karşılaştırması; DUR 2 ve DUR 3'te görüntüler;
emülatörde senaryo başına sonuç; en sonda öz denetim cevapları ve denenmeyenler.

### Kod

Sınıflar: `UserRepository`, `CategoryRepository`, `DepartmentRepository`, `AuditRepository` ve beş provider. Kurallar: `userOperations`, `userLockReason`, `roleSummary`, `auditChanges`, `isSameName`, `nameConflictOf`.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K12; AC-02, AC-17, AC-18, AC-19
- **Otomatik testler:** B01, T01 - T15, G17, G18; aramanın testleri (T16 - T19, G19) `../search/README.md`'dedir. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); backend `mvn test` tamamı geçer; CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-48 | K1 | T01, T02, T05, T06 | E1 |
| FR-49, AC-02 | K2 | T02, T03, T07 | E2 |
| FR-50 | K3 | T02, T03, T07 | E3 |
| FR-51 | K4 | T02, T03, T07 | E4 |
| FR-52 | K5 | T02, T08 | Denenemez (aday çalışan yok) |
| FR-55, FR-56, AC-17, R27 | K7, K8 | T10, T11, T12 | E5 |
| FR-57, FR-58 | K9 | T10, T11, T13 | E6 |
| FR-59, AC-18 | K10 | T11, T13 | E6 |
| FR-60, NFR-09 | K11 | T11, T15 | E7 |
| FR-61, AC-19 | K12 | T10, T14, T15 | E7 |
| FR-69 | K6 | Yardım'ın hazır rol testi; yeni sorular eklenir | E9 |
| R13, R14, R16, R17 | K6 | T03, T04 | E1, E9 |
| R15 | K6 | B01 | E7 (API) |
| NFR-01, NFR-02, NFR-04, NFR-05 | K6 | T05, T12, T13, T15, T17, T19 | E9 |
| NFR-03, NFR-08 | K2 - K5, K8 | T07, T08, T12, T13 | E2 - E6 |
| NFR-10 - NFR-13 | K1, K6, K9 | T05, T19, G17 - G19 | E9 |

**Emülatörde kalıcı değişiklik:** Fatma Şahin aktif olur (geri alınamaz); 1 kategori ("MOB-TEST Kategori", silinemez); 1 departman ("MOB-TEST Departman", pasif bırakılır);
7 denetim satırı ve giriş kayıtları.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [ ] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [ ] Alan adları, mesajlar ve geçişler backend dosyalarıyla karşılaştırıldı mı?
- [ ] `git diff --stat` içinde `backend/` altından yalnızca `PermissionMatrixIntegrationTest.java` mı var? `database/` var mı? (Beklenen: hayır)
- [ ] Yetki testi 59 satır mı ve üç rolle geçiyor mu?
- [ ] Render deploy'u CI bittikten sonra mı başladı? İki saat kaç?
- [ ] Kendi hesabında rol veya durum düğmesi var mı? (Beklenen: hayır) Hangi test bunu deniyor?
- [ ] `IT_STAFF` kullanıcı ekranlarında işlem düğmesi görüyor mu? (Beklenen: hayır)
- [ ] `EMPLOYEE` `/users`, `/categories`, `/departments`, `/audit-logs` ve `/search` adreslerinden ana sayfaya yönleniyor mu?
- [ ] Kategori `PUT`'u üç alanın hepsini gönderiyor mu? Hangi test bunu deniyor?
- [ ] Denetim kaydında tabloda olmayan alan veya işlem gizleniyor mu? (Beklenen: hayır, ham adıyla görünür)
- [ ] Denetim ekranı, yazılmayan işlemleri söylüyor mu?
- [ ] Geçici parola kayıttan sonra bellekte, günlükte veya çıktıda kalıyor mu? (Beklenen: hayır)
- [ ] `lib/` altında `ComingSoonScreen` kaldı mı? (Beklenen: hayır)
- [ ] Bölüm 4'te sayılanlar dışında beklentisi değişen test var mı? (Beklenen: hayır)
- [ ] Diğer 59 hesabın rolü ve durumu E0 ile aynı mı? Fatma `EMPLOYEE` ve `ACTIVE` mi?
- [ ] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [ ] İki modül dokümanı ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [ ] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Yönetici kendi rolünü düşürür | Uygulamadan çıkar, geri dönüşü başkasına bağlıdır | Kendi hesabında çubuk yok; T03, T06 |
| Emülatörde yanlış hesap değişir | Gerçek kullanıcı erişimini kaybeder | E-posta her işlemden önce okunur (bölüm 5, madde 9) |
| Deneme Fatma `IT_STAFF` iken kesilir | Fazla yetkili hesap kalır, atama listesinde görünür | Rol iki işlemi art arda yapılır, API'den doğrulanır |
| Test kategorisi silinemez | Seçim listesinde ve grafikte 0 ile kalır | Tek kayıt, tür "Yok", aralık sonda 365; cihazı olmadığı için bakım hesabına girmez |
| Benzer adlı kategori | Kalıcı çift kayıt | Telefonda harf farkı yok sayılarak karşılaştırılır; T12 |
| Denetim değerlerinin alanları sabit değil | Ekran çöker veya bilgi gizlenir | `Map`, ham ada düşme, `"null"` ve iç içe değer; T14 |
| Denetim tarihi UTC | Gece işlemleri önceki günde çıkar | Dokümanda yazılı; T11 |
| Backend commit'i Render'ı tetikler | Deploy sırasında servis kısa süre yanıt vermeyebilir | Emülatör denemesiyle aynı anda yapılmaz (Parça 1); sonunda `/api/health` 200 beklenir |
| Takvim: Adım 13'ün günü 29 Aralık | Adım 14 kayar | Kayarsa genel arama ertelenir (Parça 5, bu yüzden sonda); A katmanı ertelenmez |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-28. `1b4860e` (dokümanlar), `3baca88` (backend yetki testi), `fb19ce6` (Render doğrulaması), `dd2b5b8` (kullanıcılar),
  `6b25196` (kategori, departman), `5113ea4` (denetim kaydı), `49a9145` (genel arama, Yardım), `a8beae5` (çubuğun yazısı) ve kapanış commit'leri.
- **Test sonucu:** 1229 mobil test geçti (106 golden), analiz 0 sorun. Backend 241 test (yerelde 2026-12-28; sonra backend değişmedi). `a8beae5` CI'da iki işte de yeşildi.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol ve Fatma; 2026-12-28)

| No | Sonuç |
|---|---|
| E0 | 60 kullanıcı (1 yönetici, 5 BT, 47 aktif çalışan, 5 kapalı, 2 bekleyen), 7 kategori, 10 departman, 186 denetim satırı |
| E1 | Geçti; BT personelinde 60 kullanıcı ve detay salt okunur, hiçbir işlem düğmesi yok; menüde Kategoriler var, Departmanlar ve Denetim kaydı yok |
| E2 | Geçti; "2 onay bekliyor" onaydan sonra 1 oldu, Fatma giriş yaptı (AC-02'nin ikinci yarısı) |
| E3 | Geçti; Çalışan → BT Personeli → Çalışan. BT rolünden çıkarmada açık iş uyarısı göründü; API'de sonuç `EMPLOYEE` |
| E4 | Geçti; hesap kapanınca Fatma'nın açık token'ı 200'den 401'e döndü, girişi reddedildi (tek deneme), hesap yeniden açıldı. Yöneticinin kendi hesabında ve pasif çalışanda düğme yok, nedeni yazıyor |
| E5 | Geçti; kategori #21 eklendi, aralığı 365 oldu; benzer ad reddedildi; "Yazıcı"nın türü kilitli ("12 cihaz olduğu için değiştirilemez"), kaydedilmeden çıkıldı |
| E6 | Geçti; departman #26 eklendi, açıklaması değişti, pasife alındı, yeniden açılıp yine pasife alındı; "Muhasebe"de düğme kapalı ("7 aktif çalışanı var") |
| E7 | Geçti; rol süzgeci 2, bugünün tarihi 88, kategori türü 2: üçü de API ile aynı. Ayrıntıda "BT Personeli → Çalışan" ve "Boş → 365". `IT_STAFF` token'ı iki denetim ucunda da 403 aldı |
| E9 | Geçti; çalışanda yönetim bölümü ve genel arama yok; internetsiz listede hata ve "Tekrar dene"; koyu tema, 800 dp, yatay. **Bir görünüm hatası bulundu** (aşağıda). Bitiş kontrolü temiz |

**Bitiş kontrolü (API):** diğer 59 hesabın rolü ve durumu E0 ile aynı; Burak Arslan "Onay bekliyor". Yeni kayıt yalnızca kategori #21 ve departman #26 (pasif).
Fatma'nın 5, kategorinin 2 denetim satırı var; kalan yeni satırlar giriş kayıtlarıdır. Cihaz 151, talep 159, zimmet 204, bakım 103 değişmedi; `MOB-TEST-002` Müsait ve İyi.

**Bulunan ve düzeltilen hata (E9)**

| Hata | Neden | Düzeltme |
|---|---|---|
| Yatayda arama kutusu, süzgeçler ve toplam, satırlara göre sola kayık duruyordu (bütün sayfalı listeler ve genel arama) | Kamera çentiğinin payı yalnızca satırlara veriliyordu | Pay üst kısma da verildi (`PagedListView`, `SearchScreen`). Önce iki kırmızı test yazıldı; düzeltme emülatörde görüldü |

**Kod sapmaları** (DUR 2 ve DUR 3'te onaylandı)

| Konu | Prompt'ta veya dokümanda | Yapılan | Neden |
|---|---|---|---|
| Detayın istekleri | İkisi birlikte | Art arda | Çalışan numarası ilk cevapta geliyor |
| Pasif çalışanın aktif hesabı | Çubuk yok | Rol ve kapatma düğmeleri kaldı | Hesap kapatılabilsin; normalde bu durum oluşmaz |
| Ortak parçalar | Belirtilmedi | Çalışan seçme paneli ve parola alanı `lib/widgets/`'a taşındı; `RecordLoader` ve `UnsavedChangesScope` eklendi | Birden fazla ekran kullanıyor |
| Departman durumu | Belirtilmedi | İşlemden sonra sayfa açık kalır | Yeni durum hemen görünür |
| `role == ...` yasağı | Ekranda yazılmaz | `user_action_bar.dart` hedef kullanıcının rolünü uyarı metni için karşılaştırır | Yetki kararı değildir; yetki `can()` ve `user_rules.dart`'ta |

Beklentisi değişen testler: "Diğer" menüsü, yetki tablosu, ana sayfa çubuğu ve Yardım soruları (bölüm 4'te sayılanlar). Kategori okumanın testi `asset_repository_test`'ten
`catalog_repositories_test`'e taşındı.

**Emülatör sapmaları**

| Konu | Prompt'ta | Yapılan | Neden |
|---|---|---|---|
| Benzer ad (E5) | Küçük harfle aynı ad | Klavye "MOB-TEST kategori" yaptı; düğmeye internet kapalıyken basıldı | Kontrol başarısız olsaydı silinemeyen ikinci kategori kalırdı |
| Departman (E6) | Pasife alma | Ayrıca yeniden açıldı ve yine pasife alındı | K10'un "açılır" kısmı da görülsün; yeni kayıt oluşturmaz |
| Kapalı hesapla giriş (E4) | Bir deneme | Betik boşalan parola alanıyla düğmeye ikinci kez bastı | Telefon isteği göndermedi; denetimde tek `LOGIN_FAILED` var |

- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (B01, T01 - T19, G17 - G19).
  - Alanlar, mesajlar ve geçişler backend ile karşılaştırıldı mı? Evet; E2 - E7'de canlıda da görüldü.
  - `backend/` altında yalnızca yetki testi mi değişti? Evet (`git diff --stat 90b1c72`). `database/` değişmedi, paket ve ikon eklenmedi.
  - Yetki testi 59 satır mı? Evet, üç rolle geçiyor.
  - Render CI'dan sonra mı başladı? CI'ın son işi 13.44.32'de bitti, deploy 13.44'te başladı; Render saniye göstermediği için sıra dakika hassasiyetiyle bilinir.
  - Kendi hesabında düğme var mı? Hayır (`user_detail_screen_test` T06, `user_rules_test`; E4).
  - `IT_STAFF` işlem düğmesi görüyor mu? Hayır (T06; E1).
  - `EMPLOYEE` beş adresten yönleniyor mu? Testlerde evet (T04); emülatörde menü gizlediği için adrese elle gidilemedi.
  - Kategori `PUT`'u üç alanı gönderiyor mu? Evet (`catalog_repositories_test`, T11); E5'te ad ve tür korundu.
  - Bilinmeyen denetim alanı gizleniyor mu? Hayır (`audit_text_test`, T14). Ekran yazılmayan işlemleri söylüyor mu? Evet (E7).
  - Geçici parola kalıyor mu? Hayır; başarılı kayıtta alan temizlenir, `lib/` içinde günlük yazan satır yok.
  - `ComingSoonScreen` kaldı mı? Hayır, silindi.
  - Beklentisi değişen başka test var mı? Yukarıda yazılanlar dışında hayır.
  - Diğer 59 hesap aynı mı, Fatma `EMPLOYEE` ve `ACTIVE` mi? Evet.
  - Parola doğrulanmadan gönderildi mi? Hayır.
  - Modül dokümanları ile kod aynı mı? Farklar dokümanlara işlendi ve yukarıda.
- **Denenmeyenler** (yalnızca testli): reddetme, hesap açmanın gönderimi (aday çalışan yok; form ve boş panel emülatörde görüldü), son yönetici ve eş zamanlı 409'lar,
  "Sistem" satırı, bilinmeyen işlem veya tür, %130 yazı, denetim kaydının ikinci sayfası. Hiç denenmeyenler: gece 00.00 - 03.00 arasındaki kaydın tarih süzgeci, gerçek telefon, ekran okuyucu.
- **Kalıcı kayıtlar:** kategori #21, departman #26 (pasif), Fatma Şahin'in onayı (aktif, Çalışan), denetim satırları.
- **Güncellenen dokümanlar:** `07`, `modules/user-role-management.md`, `administration.md`, `search.md`, `auth.md`, `design-system.md`, `PROMPT_LOG.md`, `CLAUDE.md`.
