# Prompt: Ekran 18 · Kullanıcı listesi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/users`, `UserListScreen`; `?filter=pending` alır |
| Roller | `ADMIN`: yönetir · `IT_STAFF`: salt okunur |
| Gereksinimler | FR-48 · NFR-01, NFR-02 · R05 - R07, R13, R14 |
| Dokümanlar | [`docs/modules/user-role-management.md`](../../modules/user-role-management.md) |
| Dosyalar | `lib/screens/users/user_list_screen.dart`, `lib/screens/users/widgets/user_filter_bar.dart`, `lib/screens/users/widgets/user_errors.dart` |
| Commit'ler | `dd2b5b8`, `0e866ba` |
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

<!-- ortak: docs/modules/user-role-management.md#18. Kullanıcılar -->
### 18. Kullanıcılar (`/users`)

| Konu | Davranış |
|---|---|
| Kaynak | `GET /users`: sayfasız, tek seferde hepsi (canlıda 60), soyadı sırasıyla |
| Arama | "Ad, e-posta veya unvan"; telefonda, `foldForSearch` ile (Türkçe harf farkı yok) |
| Süzgeç | Durum (dört durum) ve rol; telefonda uygulanır |
| Adres | `?filter=pending` onay bekleyenlerle açar |
| Üst yazı | "{n} kullanıcı" |
| Sıra | Onay bekleyenler en üstte, sonra backend sırası |
| Ekleme | `ModuleFab` "Hesap aç", yalnızca `userCreate` |

**Satır** (`AppListRow`): `InitialsAvatar`; ad soyad; "Muhasebe Asistanı · Çalışan" (unvan yoksa yalnızca rol); durum etiketi (`StatusChip.account`). Kendi satırında
adın yanında "(siz)".

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonList` |
| Error | Çizim, mesaj, "Tekrar dene" |
| Empty | Onay bekleyen: "Onay bekleyen başvuru yok". Diğer: "Bu ölçütlere uyan kullanıcı yok" ve "Filtreleri temizle" |
<!-- /ortak -->

<!-- ortak: docs/modules/user-role-management.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Liste, detay | `userView` | ✔ | ✔ | ✖ 403 |
| **C** Hesap aç | `userCreate` | ✔ | ✖ 403 | ✖ 403 |
| **U** Onayla, reddet, kapat, aç | `userChangeStatus` | ✔ | ✖ 403 | ✖ 403 |
| **U** Rol değiştir | `userChangeRole` | ✔ | ✖ 403 | ✖ 403 |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Dört işlem `permissions.dart`'ta hazırdır; `actionForPath`'e `/users/new` ve `/users/:id` eklenir. Beş kullanıcı ucu `PermissionMatrixIntegrationTest`'te zaten deneniyor.

**Adımın backend testi (R15).** Aşağıdaki 13 satır aynı teste eklenir; başka backend dosyası değişmez. Y = izinli, N = 403, K = rol katmanından geçer.

| Uç | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|
| `GET /asset-categories` | Y | Y | Y | FR-55 |
| `POST /asset-categories` | Y | Y | N | FR-56 |
| `PUT /asset-categories/{x}` | Y | Y | N | FR-56 |
| `GET /departments` | Y | Y | Y | FR-57 |
| `GET /departments/{x}` | Y | Y | Y | FR-57 |
| `POST /departments` | Y | N | N | FR-58 |
| `PUT /departments/{x}` | Y | N | N | FR-58 |
| `PATCH /departments/{x}/status` | Y | N | N | FR-59 |
| `GET /audit-logs` | Y | N | N | FR-60 |
| `GET /audit-logs/entity-types` | Y | N | N | FR-60 |
| `GET /assets/{x}/assignments` | Y | Y | N | FR-23 (`assignments.md`'de söz verildi) |
| `GET /employees` | Y | Y | N | FR-24, FR-52 |
| `GET /employees/{x}` | Y | Y | K | FR-48, FR-53 |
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

Uç bütün kullanıcıları tek seferde verir; arama ve süzgeç `UserListProvider` içinde telefonda çalışır.

### Akış

- **Önce:** `UserRepository`, `AccountState`, `foldForSearch`.
- **Üretir:** `/users`.
- **Sonra:** satır `/users/{id}`, düğme `/users/new`.

## 2. Amaç

Yönetici onay bekleyen başvuruyu hemen görsün, aradığı kişiyi kolay bulsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/user-role-management.md` | "18. Kullanıcılar", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `users` ve `employees` okunur. "Reddedildi" kolon değildir: hiç onaylanmamış kapalı hesaptır.

### API

- `GET /users`; sayfasız, soyadı sırasıyla. Süzgeç yeni istek göndermez.

## 4. Kısıtlar

- Onay bekleyenler her zaman üsttedir.
- Kullanıcı silme yoktur.

### Roller ve yetkiler

- `userView`: `ADMIN`, `IT_STAFF`. "Hesap aç" (`userCreate`): yalnızca `ADMIN`.
- `EMPLOYEE` menüde görmez, adresten yönlendirilir, istekte 403 alır.

### Güvenlik

- Parola özeti ve deneme sayısı cevapta yoktur.

## 5. Adımlar ve onay noktaları

1. Liste ve satır; kendi satırında "(siz)".
2. Arama, durum ve rol süzgeci.
3. Adresle onay bekleyenleri açma.
4. Boş durum metinleri.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "18. Kullanıcılar" bölümündedir. Form yoktur.
- Arama Türkçe harf farkı gözetmez.
- Erişilebilirlik: satır tek düğme olarak okunur, dokunma alanı en az 48 dp'dir, durum renkle birlikte yazıyla da anlatılır.

**Kodda geçen diğer metinler** ({…}: değişken): "Filtreler temizlendi" · "Uygulamadan kayıt olanlar burada görünür." · "Aramayı kısaltın veya filtreleri kaldırın." · "Kullanıcı ara…" · "son aktif ADMIN"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `UserListScreen` | Ekran 18: Kullanıcı listesi (FR-48). BT personeli yalnızca görür. Üyeler: `UserListScreen({initialFilter})`. <br>`initialFilter`: Adresteki `?filter=`: "pending" onay bekleyenlerle açar. |
| `UserFilterBar` | Arama ve süzgeçler (FR-48). Üyeler: `UserFilterBar({searchController})`, `searchController`. |
| `userConflictMessage(error)` | 409 penceresinin metni. Son yönetici mesajında backend ham rol adı yazar ("ADMIN"); mobil kendi cümlesini kullanır (docs/modules/user-role-management.md "Hata yönetimi ve validasyon"). |

**Ayrıntı adları.** Satır, oturumdaki kişinin kendisiyse (`isMe`) adının yanına "(siz)" yazılır; `onTap` detayı açar.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/users/user_list_screen_test.dart` | 9 | T05 onay bekleyen üstte, kalanı backend sırasıyla; "(siz)" ve dört durum (FR-48, NFR-10) · T05 arama harf farkını ve Türkçe harfi yok sayar; yeni istek gitmez (FR-48) · T05 durum ve rol süzgeci birlikte (FR-48) · T05 ?filter=pending; bekleyen yoksa kendi mesajı (FR-48) · T05 "Hesap aç" yalnızca yöneticide (FR-48, FR-52, R14) · T05 …: "Hesap aç" kaydırmadan da hiçbir satırı örtmez (FR-48, NFR-05) · T05 yükleniyor, hata, tekrar dene (NFR-01) · T05 ilk istek hata verirse "Tekrar dene" (NFR-01) · T19 liste … dp, %130 yazı: taşma yok (NFR-05) |
| `test/core/user_rules_test.dart` | 4 | T01 dört ekran durumu; onaysız kapalı hesap reddedilmiştir (FR-48) · T03 …, onaylı: … → işlemler (FR-49 - FR-51) · T03 kendi hesabında hiçbir işlem yok, nedeni yazar (FR-50, FR-51) · T04 kullanıcı adresleri üç rolle (FR-48, FR-52, R13) |

- Golden: `kullanici-listesi-*.png`. Emülatör: E1, E2.

## 8. Öz denetim listesi

- [ ] `IT_STAFF`'ta "Hesap aç" var mı? (Beklenen: hayır)
- [ ] Süzgeç istek gönderiyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Kullanıcı sayısı çok artarsa tek istek ağırlaşır | Bugünkü veride 61 hesap; bilinen sınır |

## 10. Sonuç ve sapmalar

- Emülatörde iki rolle 60 kullanıcı görüldü (2026-12-28); BT personelinde işlem düğmesi yoktu.
