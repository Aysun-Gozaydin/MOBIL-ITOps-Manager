# Prompt: Yönetim · Durum yönetimi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Kullanıcı, kategori, departman ve denetim listeleri; kullanıcı detayı |
| Gereksinimler | FR-48 - FR-60 · NFR-01, NFR-02, NFR-09 |
| Dokümanlar | [`docs/modules/administration.md`](../../../modules/administration.md), [`docs/modules/user-role-management.md`](../../../modules/user-role-management.md) |
| Dosyalar | `lib/providers/user_list_provider.dart`, `lib/providers/user_detail_provider.dart`, `lib/providers/category_list_provider.dart`, `lib/providers/department_list_provider.dart`, `lib/providers/audit_list_provider.dart` |
| Commit'ler | `dd2b5b8`, `6b25196`, `5113ea4` |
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

Dört liste de `PagedListProvider`'dan türer; üçü sayfasız uçla çalışır ve tek parça döner.

### Akış

- **Önce:** `repository.md`, `PagedListProvider`.
- **Üretir:** beş provider.
- **Sonra:** ekranlar bu durumu dinler (`screens/`).

## 2. Amaç

Sayfalı ve sayfasız listeler ekranda aynı davransın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/administration.md` | "İş kuralları" |
| `docs/modules/user-role-management.md` | "İş kuralları" |

### Veri

- Kullanıcı ve departman süzgeci bellekte, denetim süzgeci sunucuda çalışır.

### API

- Kullanıcı detayı iki isteği art arda atar: önce kullanıcı, sonra çalışan.

## 4. Kısıtlar

- Provider ekran (`BuildContext`) ve HTTP bilmez; rol kararını `permissions.dart` verir.
- Kapandıktan sonra gelen cevap hata vermez, geç gelen eski cevap yok sayılır.

### Roller ve yetkiler

- Provider yetkiyi bilmez; rota ve `userOperations` belirler.

### Güvenlik

- Bu listelerin çevrimdışı kopyası tutulmaz.

## 5. Adımlar ve onay noktaları

1. `UserListProvider`: onay bekleyenler üstte.
2. `UserDetailProvider`: `isChanging`, `isEmployeeActive`.
3. Kategori ve departman listeleri; çalışan sayısı.
4. `AuditListProvider`: ters tarih aralığında istek atmama.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- `status` (`ViewStatus`) ekranın dört durumunu belirler: `loading` iskelet, `error` mesaj ve "Tekrar dene", `empty` açıklama, `data` içerik.
- Yazma sürerken yalnızca ilgili düğme kilitlenir; yenileme hatasında eski veri kalır.

**Kodda geçen diğer metinler** ({…}: değişken): "{…} {…} ${user.jobTitle ?? "

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `UserListProvider` | Kullanıcı listesinin durumu (FR-48). Uç bütün kullanıcıları tek seferde verir; arama ve süzgeç telefonda uygulanır, yeni istek gitmez. Üyeler: `UserListProvider({repository, initialState})`, `noFilters`, `filters`, `isFiltered`, `setState(value)`, `setRole(value)`, `setQuery(text)`, `idOf(item)`, `fetchSlice(cursor)`. <br>`applyFilters(filters)`: Bütün süzgeçlerin yerine geçer: "Filtreleri temizle" ve "Geri al". |
| `UserDetailProvider` | Kullanıcı detayının durumu (FR-48) ve hesap işlemleri (FR-49, FR-50, FR-51). Ekranda her zaman sunucunun döndürdüğü kayıt gösterilir. Üyeler: `UserDetailProvider({_users, _employees, userId})`, `userId`, `status`, `error`, `user`, `load()`, `changeStatus(status)`, `changeRole(role)`. <br>`employee`: Birim ve çalışanın aktifliği kullanıcı cevabında yoktur. Alınamadıysa null; sayfa yine açılır. <br>`isEmployeeActive`: Bilinmiyorsa aktif sayılır, son kararı backend verir. <br>`isChanging`: İstek sürüyor: düğmeler kilitlidir, ikinci istek gitmez. <br>`refresh()`: Aşağı çekerek yenileme. Hata olursa eski bilgi kalır ve hata döner. |
| `CategoryListProvider` | Kategori listesinin durumu (FR-55). Uç sayfasızdır; az kayıt olduğu için arama yoktur. Üyeler: `CategoryListProvider(_repo)`, `isFiltered`, `idOf(item)`, `fetchSlice(cursor)`. |
| `DepartmentListProvider` | Departman listesinin durumu (FR-57). Uç sayfasızdır; süzgeç telefonda uygulanır. Üyeler: `DepartmentListProvider({_departments, _employees})`, `isFiltered`, `setActiveFilter(value)`, `idOf(item)`, `fetchSlice(cursor)`. <br>`activeFilter`: Seçilen durum; null ise hepsi. <br>`employeeCountOf(department)`: Departmandaki aktif çalışan sayısı; çalışanlar alınamadıysa null. |
| `AuditListProvider` | Denetim kaydı listesinin durumu (FR-60). Bütün süzgeçler sunucuda uygulanır. Üyeler: `AuditListProvider(_repo)`, `noFilters`, `filters`, `isFiltered`, `hasInvalidDates`, `idOf(item)`, `fetchSlice(cursor)`, `onReload()`. <br>`entityTypes`: Kaydı olan türler; yüklenemediyse boştur ve süzgeç gösterilmez. <br>`applyFilters(filters)`: Tarih aralığı tersse istek gitmez; ekran nedenini yazar. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/users/user_list_screen_test.dart` | 9 | T05 onay bekleyen üstte, kalanı backend sırasıyla; "(siz)" ve dört durum (FR-48, NFR-10) · T05 arama harf farkını ve Türkçe harfi yok sayar; yeni istek gitmez (FR-48) · T05 durum ve rol süzgeci birlikte (FR-48) · T05 ?filter=pending; bekleyen yoksa kendi mesajı (FR-48) · T05 "Hesap aç" yalnızca yöneticide (FR-48, FR-52, R14) · T05 …: "Hesap aç" kaydırmadan da hiçbir satırı örtmez (FR-48, NFR-05) · T05 yükleniyor, hata, tekrar dene (NFR-01) · T05 ilk istek hata verirse "Tekrar dene" (NFR-01) · T19 liste … dp, %130 yazı: taşma yok (NFR-05) |
| `test/screens/users/user_detail_screen_test.dart` | 15 | T06 bölümler (FR-48) · T06 boş alanlar ve geçici parola; çalışan kaydı gelmese de sayfa açılır (FR-48, FR-52) · T06 BT personeli işlem çubuğunu görmez (FR-48, R14) · T06 kendi hesabında düğme yok, nedeni yazar (FR-50, FR-51) · T06 çalışanı pasif kapalı hesapta nedeni yazar (FR-51) · T07 …: "Vazgeç" istek göndermez, onay … gönderir (FR-49, FR-51, NFR-08) · T07 onay metni e-postayı, rolü ve geri dönülmediğini söyler (FR-49) · T07 rol değiştirme: aynı rol istek göndermez, yeni rol onayla gider (FR-50) · T07 BT personelinde açık iş, yöneticilikte yetki uyarısı (FR-50, FR-51) · T07 409 pencerede yazar, kayıt yeniden okunur: … (FR-51) · T07 ağ hatasında mesaj, kayıt yeniden okunur (NFR-04) · T07 rolü bu sırada düşen yönetici 403 alınca ana sayfaya döner (R13) · T06 olmayan kullanıcıda "Geri dön" (NFR-01) · T07 listeden açılıp onaylanan kişi listede de değişir (FR-49) · T19 detay … dp, %130 yazı: taşma yok (NFR-05) |
| `test/screens/departments/department_screens_test.dart` | 11 | T13 liste: çalışan sayısı, pasif en altta ve etiketli (FR-57, NFR-10) · T13 durum süzgeci istek göndermez (FR-57) · T13 çalışanlar gelmezse liste sayısız açılır (NFR-01) · T13 liste gelmezse hata ve "Tekrar dene" (NFR-01) · T13 ekleme: kurallar ve gövde; yeni kayıtta "Durum" yok (FR-58, NFR-03) · T13 güncelleme iki alanı da gönderir (FR-58) · T13 çalışanı olan departmanda düğme kapalı, nedeni yazar (FR-59, AC-18) · T13 pasife alma sorar, yeniden açma sormaz; yazılan ad kalır (FR-59, NFR-08) · T13 sayı alınamazsa düğme açık; 409 mesajı yazar, sayı yeniden okunur (FR-59, AC-18) · T13 olmayan departman (NFR-01) · T19 … … dp, %130 yazı: taşma yok (NFR-05) |
| `test/screens/audit/audit_list_screen_test.dart` | 12 | T15 satırlar, gün başlıkları ve eksik işlemler notu (FR-60, FR-61) · T15 süzgeçler istekte gider; temizlenir ve geri alınır (FR-60) · T15 takvimden seçilen gün gider, temizlenince kalkar (FR-60) · T15 ters tarih aralığında istek gitmez, nedeni yazar (FR-60, NFR-03) · T15 aynı gün geçerli aralıktır (FR-60) · T15 sonraki sayfa kaydırınca gelir (NFR-09) · T15 ayrıntı: eski → yeni; istek gitmez, yalnızca GET atılır (FR-61, AC-19) · T15 değişmeyen alanlar istenince açılır (FR-61) · T15 değersiz kayıt ve başarısız giriş (FR-61) · T15 yükleniyor, hata, tekrar dene (NFR-01) · T15 türler gelmezse yalnızca o süzgeç görünmez (NFR-01) · T19 denetim … dp, %130 yazı: taşma yok (NFR-05) |

## 8. Öz denetim listesi

- [ ] Çalışan sayısı alınamayınca 0 mı yazıyor? (Beklenen: hayır)
- [ ] Ters tarih aralığında istek gidiyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Çalışan isteği hata verir | Detay yine açılır, birim "Alınamadı" |

## 10. Sonuç ve sapmalar

- Adım 13'te yazıldı; ayrı provider testi yoktur, ekran testlerinden denenir.
