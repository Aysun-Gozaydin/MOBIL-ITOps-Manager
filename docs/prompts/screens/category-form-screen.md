# Prompt: Ekran 24 · Kategori ekle / düzenle

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/categories/new`, `/categories/:id/edit`; `CategoryFormScreen` |
| Roller | `ADMIN`, `IT_STAFF` |
| Gereksinimler | FR-56 · AC-17 · NFR-03, NFR-04 · R03, R27 |
| Dokümanlar | [`docs/modules/administration.md`](../../modules/administration.md) |
| Dosyalar | `lib/screens/categories/category_form_screen.dart`, `lib/core/catalog_errors.dart`, `lib/core/text_search.dart` |
| Commit'ler | `a9d1a46`, `6b25196` |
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

<!-- ortak: docs/modules/administration.md#24. Kategori formu -->
### 24. Kategori formu (`/categories/new`, `/categories/:id/edit`)

| Alan | Kural |
|---|---|
| Ad | Zorunlu, en fazla 100 karakter; başka kategorinin adıyla büyük-küçük harf farkı olmadan aynı olamaz (iş kuralı 2) |
| Teknik özellik türü | Zorunlu: Bilgisayar, Yazıcı, Ağ cihazı, Monitör, Yok. İçinde cihaz varsa kilitlidir: "{n} cihaz olduğu için değiştirilemez" |
| Bakım aralığı (gün) | İsteğe bağlı, pozitif tam sayı. Boş = periyodik bakım yok |

- Düzenlemede aralığın altında: "Bu kategorideki bütün cihazların bakım ihtiyacı yeniden hesaplanır."
- Yeni kayıtta: "Kategori sonradan silinemez."
- Kayıttan sonra listeye dönülür: "Kategori eklendi", "Kaydedildi". Kaydedilmemiş değişiklikte çıkış onayı sorulur.
<!-- /ortak -->

<!-- ortak: docs/modules/administration.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R, C, U** Kategori yönetimi | `categoryManage` (yeni) | ✔ | ✔ | ✖ |
| **R, C, U** Departman yönetimi, durum | `departmentManage` (yeni) | ✔ | ✖ | ✖ |
| **R** Denetim kaydı | `auditView` (yeni) | ✔ | ✖ | ✖ |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Kategori ve departman **okuma** uçları üç role açıktır, çünkü seçim listesidir; yönetim ekranı ise yazma yetkisi ister. Canlıda `IT_STAFF` ve `EMPLOYEE` denetim kaydında 403 aldı
(2026-12-28). `AppSection`'a üç bölüm, `actionForPath`'e form adresleri eklenir.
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

## 1. Rol ve bağlam

Kategori silinemediği için yanlış kaydı önlemek bu formun asıl işidir.

### Akış

- **Önce:** kategori listesi, `RecordLoader`, `UnsavedChangesScope`.
- **Üretir:** iki rota.
- **Sonra:** listeye dönülür; cihaz formundaki kategori seçimi yeni kaydı görür.

## 2. Amaç

Yeni cihaz türü bir kez ve doğru teknik türle tanımlansın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/administration.md` | "24. Kategori formu", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `asset_categories`; ad tekildir. Bakım aralığı değişince kategorideki cihazların bakım ihtiyacı yeniden hesaplanır.

### API

- `POST /asset-categories`, `PUT /asset-categories/{id}`; üç alan her zaman gider.
- Aynı ad ve içinde cihaz varken tür değişikliği 409.

## 4. Kısıtlar

- Yalnızca harf büyüklüğüyle ayrılan ad gönderilmez (`isSameName`); backend bunu yakalamaz.
- Cihazı olan kategorinin türü kilitlidir.

### Roller ve yetkiler

- `categoryManage`: `ADMIN` ve `IT_STAFF`; `EMPLOYEE` yönlendirilir, istek 403.

### Güvenlik

- Değişiklik `audit_logs`'a yazılır.
- Son denetim veritabanındaki tekil kısıttadır.

## 5. Adımlar ve onay noktaları

1. Kaydın yüklenmesi (`RecordLoader`).
2. Ad, tür ve aralık alanları.
3. Benzer ad denetimi.
4. 409'un doğru alana bağlanması.
5. Çıkış onayı.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "24. Kategori formu" bölümündedir.
- **Doğrulama:** ad zorunlu ve en fazla 100 karakter, tür zorunlu, aralık pozitif tam sayı.
- Form en fazla 560 dp'dir; kilitli alanın nedeni altında yazar.

**Kodda geçen diğer metinler** ({…}: değişken): "Kategoriyi düzenle" · "Boş bırakılırsa periyodik bakım yok"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `CategoryFormScreen` | Ekran 24: Kategori ekleme ve düzenleme (FR-56). Üyeler: `CategoryFormScreen({id})`. <br>`id`: Eklemede null. |
| `nameConflictOf(error)` | Aynı adı bu sırada başkası eklemişse ad alanının altındaki yazı (AC-17). |
| `catalogFormError(error, {isNew})` | Bir alanın altında gösterilmeyen hata; yoksa null. |
| `isSameName(a, b)` | İki ad yalnızca büyük-küçük harfle mi ayrılıyor? Backend bunu yakalamaz: "yazıcı" ile "Yazıcı" ayrı kayıt olabilir (administration.md iş kuralı 2). |
| `foldForSearch(text)` | Telefonda yapılan aramalar için metni sadeleştirir: büyük-küçük harf ve Türkçe harf farkı kalkar. "OTURUM", "sifre" ve "ŞİFRE" gibi yazımlar aynı sonucu bulur. |

**Ayrıntı adları.** Başlık (`title`) kipe göre değişir. Benzer ad denetimi iki adı küçük harfe indirip karşılaştırır (`fold`); aramada Türkçe harfler düz karşılığına (`plain`) çevrilir.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/categories/category_screens_test.dart` | 14 | T12 liste: cihaz sayısı, bakım aralığı, toplam (FR-55) · T12 boş liste ve hata (NFR-01) · T12 ekleme: zorunlu alanlar, gövde, liste yenilenir (FR-56, NFR-03) · T12 benzer ad telefonda reddedilir; kendi adı serbest (FR-56, AC-17) · T12 cihazı olan kategoride tür kilitli, olmayanda değil (FR-56) · T12 boş kategoride tür değişir, silinen aralık null gider (FR-56) · T12 bakım aralığı pozitif tam sayıdır (FR-56, NFR-03) · T12 409 formda yazar, girilenler kalır: … (FR-56, AC-17) · T12 yeni kayıtta ağ hatası "oluşmuş olabilir" der (NFR-04) · T12 düzenlemede ağ hatası yalnızca hatayı yazar (NFR-04) · T12 olmayan kategori: "Kategori bulunamadı", "Geri dön" (NFR-01) · T12 form yüklenemezse "Tekrar dene" (NFR-01) · T12 kaydedilmemiş değişiklik çıkışta sorar (FR-56) · T19 … … dp, %130 yazı: taşma yok (NFR-05) |
| `test/repositories/catalog_repositories_test.dart` | 7 | T10 boş aralık ve boş açıklama (FR-55, FR-57) · T11 kategori listesi (FR-15, FR-17, FR-55) · T11 kategori ekleme ve güncelleme; boş aralık null gider, listeler haber alır (FR-56) · T11 departman listeleri (FR-17, FR-57) · T11 departman ekleme, güncelleme, durum (FR-58, FR-59) · T11 reddedilen istek haber vermez (FR-59) · T11 departman başına aktif çalışan (FR-57) |
| `test/core/text_search_test.dart` | 2 | T11 Türkçe harf ve büyük-küçük harf farkı kalkar (FR-24) · T12 benzer ad: yalnızca büyük-küçük harf farkı yok sayılır (FR-56) |

- Golden: `kategori-formu-*.png`. Emülatör: E5.

## 8. Öz denetim listesi

- [ ] "yazıcı" ile "Yazıcı" ayrı kaydedilebiliyor mu? (Beklenen: hayır)
- [ ] `PUT` üç alanı da gönderiyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Yanlış kategori silinemez | Uyarı metni; ret denemesi internetsiz yapılır |

## 10. Sonuç ve sapmalar

- Emülatörde kategori #21 eklendi (bugünkü adı "Tablet"), aralığı 365 oldu; benzer ad reddedildi, "Yazıcı"nın türü kilitliydi (E5).
