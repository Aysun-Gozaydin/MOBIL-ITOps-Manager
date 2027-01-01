# Prompt: Ekran 19 · Hesap aç

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/users/new`, `UserFormScreen`. Resmî listede 19 numaranın parçasıdır, ayrı sayılmaz |
| Roller | Yalnızca `ADMIN` |
| Gereksinimler | FR-52 · NFR-03, NFR-04 · R12, R14 |
| Dokümanlar | [`docs/modules/user-role-management.md`](../../modules/user-role-management.md) |
| Dosyalar | `lib/screens/users/user_form_screen.dart`, `lib/widgets/employee_picker_sheet.dart`, `lib/widgets/password_field.dart` |
| Commit'ler | `dd2b5b8` |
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

<!-- ortak: docs/modules/user-role-management.md#19. Hesap aç -->
### 19. Hesap aç (`/users/new`)

| Alan | Kural |
|---|---|
| Çalışan | Zorunlu; panelden aranır. Aktif olup hesabı olmayanlar: `GET /employees?active=true` listesinden `GET /users` içindekiler çıkarılır |
| Rol | Zorunlu; başlangıçta seçili değildir |
| Geçici parola | Zorunlu; en az 8 karakter, en fazla 72 bayt; göster / gizle düğmesi |

Altında: "Bu parolayı kişiye siz iletin. İlk girişte değiştirmesi istenir." Kayıttan sonra yeni kullanıcının detayı açılır. Aday yoksa panelde "Hesabı olmayan aktif
çalışan yok" yazar. Canlıda 2026-12-31'den beri hesabı olmayan iki çalışan vardır (`elcin.tuna` ve `ceren.aktas@itops.local`; kayıt akışı için, README). `/users/new`, `/users/:id` ile birlikte 19 numaralı ekrandır; ayrı ekran sayılmaz.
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

Başvuru beklemeden hesap açmanın yoludur; kişi ilk girişte parolasını değiştirir.

### Akış

- **Önce:** kullanıcı listesi, çalışan paneli, `UserRepository.create`.
- **Üretir:** `/users/new`; `/users/:id`'den önce tanımlanır.
- **Sonra:** yeni kullanıcının detayı açılır; kişi girince zorunlu parola ekranı gelir.

## 2. Amaç

Yönetici işe yeni başlayan kişiye doğru rolle, geçici parolalı hesap açsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/user-role-management.md` | "19. Hesap aç", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `users`'a `ACTIVE` ve `must_change_password = true` satır eklenir; çalışan başına tek hesap olur.

### API

- `POST /users`, gövde `{"employeeId": 34, "role": "EMPLOYEE", "temporaryPassword": "…"}`.
- Adaylar: `GET /employees?active=true` eksi `GET /users`. Aynı çalışana ikinci hesap 409.

## 4. Kısıtlar

- Rol hazır seçili gelmez.
- Geçici parola kayıttan sonra temizlenir, hiçbir yerde gösterilmez.

### Roller ve yetkiler

- `userCreate`: yalnızca `ADMIN`; `IT_STAFF` ve `EMPLOYEE` yönlendirilir ve 403 alır.

### Güvenlik

- Parola yalnızca istekte bulunur, günlüğe ve hataya yazılmaz; kişiye yönetici iletir.

## 5. Adımlar ve onay noktaları

1. Aday çalışanların hesaplanması.
2. Çalışan paneli ve rol seçimi.
3. Geçici parola alanı.
4. Gönderme, 409 ve ağ hatası uyarısı.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "19. Hesap aç" bölümündedir.
- **Doğrulama:** üç alan zorunlu; parola en az 8 karakter, en fazla 72 bayt.
- Aday yoksa panelde nedeni yazar. Form en fazla 560 dp'dir.

**Kodda geçen diğer metinler** ({…}: değişken): "Hesap açıldı" · "Değişiklikler kaybolacak" · "Kaydetmeden çıkarsanız girdiğiniz bilgiler silinir." · "Aktif çalışan yok" · "Çalışan seç" · "Çalışan ara…" · "Ad, birim veya unvan" · "{…} {…} ${person.jobTitle ?? " · "Aramanızla eşleşen çalışan yok" · "Cihaz zaten bu çalışanda" · "Parolayı göster" · "Parolayı gizle"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `UserFormScreen` | Ekran 19: Kayıtlı çalışana geçici parolayla hesap açma (FR-52). |
| `showEmployeePicker(context, {load, holderId, emptyText, module})` | Aktif çalışan seçtirir: zimmette cihazı alacak kişi (FR-24, FR-27), kullanıcılarda hesap açılacak kişi (FR-52). `load` bir kez çağrılır, arama telefonda yapılır. Devirde cihazın şimdiki sahibi (`holderId`) seçilemez. |
| `PasswordField` | Gizli yazılan, göster/gizle düğmeli parola alanı. Üyeler: `PasswordField({controller, label, validator, errorText, onChanged, onSubmitted, autofillHint})`, `controller`, `label`, `validator`, `onChanged`, `autofillHint`. <br>`errorText`: Backend'in bu alan için verdiği hata. <br>`onSubmitted`: Verilirse klavyede "bitti" düğmesi formu gönderir; verilmezse sonraki alana geçilir. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/users/user_form_screen_test.dart` | 8 | T08 zorunlu alanlar ve parola kuralı; istek gitmez (FR-52, NFR-03) · T08 panelde yalnızca hesabı olmayan çalışan var (FR-52) · T08 aday yoksa panel söyler (FR-52) · T08 kayıt: gövde, yeni kullanıcının detayı, geri tuşu forma dönmez (FR-52) · T08 409: mesaj, çalışan yeniden seçilir, parola kalır (FR-52) · T08 backend parola kuralı formun içinde yazar (NFR-03) · T08 kaydedilmemiş form çıkışta sorar (FR-52) · T19 form … dp, %130 yazı: taşma yok (NFR-05) |
| `test/repositories/user_repository_test.dart` | 4 | T02 liste ve tek kullanıcı; haber vermez (FR-48) · T02 hesap açma (FR-52) · T02 durum ve rol (FR-49, FR-50, FR-51) · T02 reddedilen istek haber vermez (FR-51) |

- Emülatör: form ve boş aday paneli görüldü.

## 8. Öz denetim listesi

- [ ] Hesabı olan kişi adaylarda çıkıyor mu? (Beklenen: hayır)
- [ ] Parola kayıttan sonra alanda kalıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Cevabı gelmeyen istek hesabı açmış olabilir | Listeye bakma uyarısı |

## 10. Sonuç ve sapmalar

- **Denenmeyen:** gönderimin kendisi emülatörde denenmedi, o gün hesabı olmayan aktif çalışan yoktu; yalnızca testlidir.
