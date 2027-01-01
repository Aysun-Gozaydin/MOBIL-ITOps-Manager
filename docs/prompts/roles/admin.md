# Prompt: Yönetici rolü (`ADMIN`)

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Yöneticinin menüsü, yapabildikleri, yalnızca onda olan işlemler ve ona da kapalı olanlar |
| Gereksinimler | FR-09, FR-11, FR-13 - FR-40, FR-46 - FR-61, FR-71 · AC-02, AC-05, AC-13, AC-19 · R13 - R17 |
| Dokümanlar | [`docs/06`](../../06-authentication-authorization.md) yetki tabloları, [`docs/05`](../../05-ui-ux-guidelines.md) "Role göre menü" |
| Dosyalar | `lib/core/permissions.dart`, `lib/core/app_menu.dart`, `lib/core/app_router.dart`, `backend/src/main/java/com/itops/manager/config/SecurityConfig.java` |
| Commit'ler | `78890d9` (yetki testi), `2fdfe74` (yetki dosyası), `958b747` (menü), sonra her modülün kendi commit'leri; `3baca88` (59 satır), `139edc0`, `895d736` (uçtan uca) |
| Günlük | Kayıt 4, 9, 11 - 18 |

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

## 1. Rol ve bağlam

Yönetici, kurumun BT sorumlusudur. Hesapları onaylar, rolleri verir, departmanları ve maliyeti yönetir, kimin neyi değiştirdiğini izler. BT personelinin yaptığı bütün işleri de yapabilir, ama iş ona atanmaz.

### Akış

- **Önce hazır olmalı:** giriş ve oturum, `can()`, role göre süzülen menü.
- **Bu dosya tanımlar:** yöneticiye özgü işlemleri ve yöneticinin bile yapamadıklarını.
- **Tipik iş akışı:** başvuruyu onaylar → rol verir → talebi BT personeline atar → maliyet raporunu ve denetim kaydını inceler.
- **Sonraki:** [`it-staff.md`](it-staff.md) ve [`employee.md`](employee.md) aynı işin diğer yanını anlatır.

## 2. Amaç

Yönetici bütün kurumu yönetebilsin; kendi yetkisini yanlışlıkla kaybetmesin ve başkasının kişisel kaydına karışmasın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| Backend `SecurityConfig`, `UserService`, `LastAdminGuard`, `TicketService` | Yalnızca `ADMIN`'e açık uçlar ve istisnalar |

### Veri

| Veri | Yönetici |
|---|---|
| `users` | Okur, hesap açar, durum ve rol değiştirir; kendi hesabında yapamaz |
| `departments`, `asset_categories` | Ekler, günceller; departmanı pasife alır |
| `assets`, `assignments`, `support_tickets`, `maintenance_records` | Hepsini okur, ekler, günceller |
| `asset_location_history` | Konum değiştirince satır eklenir; yalnızca yönetici yapar |
| `ticket_comments` | Herkesin yorumunu silebilir |
| `audit_logs` | Yalnızca okur; değiştiremez ve silemez |
| `notifications` | Yalnızca kendisininkiler |

### API

| Yalnızca `ADMIN`'e açık uç (`/api/v1`) | İşlem |
|---|---|
| `POST /users`, `PATCH /users/{id}/status`, `PATCH /users/{id}/role` | Hesap açma, onaylama ve kapatma, rol |
| `POST /departments`, `PUT /departments/{id}`, `PATCH /departments/{id}/status` | Departman |
| `POST /assets/{id}/locations` | Cihazın konumu |
| `GET /reports/costs` | Maliyet raporu |
| `GET /audit-logs`, `GET /audit-logs/entity-types` | Denetim kaydı |

Rol değiştirme gövdesi:

```json
{"role": "IT_STAFF"}
```

| Yöneticiye de reddedilen | Cevap |
|---|---|
| Son aktif yöneticiyi kapatma veya rolünü düşürme | 409 (`LastAdminGuard`) |
| Kendi hesabını onaylama veya açma | 409 "Kendi hesabınızı onaylayamaz veya aktifleştiremezsiniz" |
| Talebi veya bakımı bir yöneticiye atama | Reddedilir; atanan aktif `IT_STAFF` olmalıdır |
| Başkasının zimmetini "teslim aldım" diye onaylama | 403 |
| Başkasının bildirimini okuma veya silme | 404 |

## 4. Kısıtlar

- Yönetici için ayrı uygulama veya ayrı ekran sınıfı yazılmaz; aynı ekran `can()` ile genişler.
- Kendi hesabında rol ve durum düğmesi gösterilmez; nedeni yazılır.
- Silme düğmesi yalnızca yorumda ve kendi bildiriminde vardır.

### Roller ve yetkiler

Yöneticinin `AppAction` listesi bütün değerleri kapsar. Yalnızca onda olanlar: `assetChangeLocation`, `reportCosts`, `userCreate`, `userChangeStatus`, `userChangeRole`, `departmentManage`, `auditView`.

| Özellik | C | R | U | D |
|---|---|---|---|---|
| Kullanıcı | ✔ | ✔ | Durum, rol | ✖ (hesap kapatılır) |
| Departman, kategori | ✔ | ✔ | ✔ | ✖ (departman pasife alınır) |
| Cihaz | ✔ | ✔ fiyatıyla | ✔ konum dahil | ✖ (emekliye ayrılır) |
| Zimmet | ✔ | ✔ | İade, devir; onay yalnızca kendi zimmetinde | ✖ |
| Talep | ✔ | ✔ | Sınıflandırma, atama, durum | ✖ |
| Yorum | ✔ | ✔ | ✖ | ✔ herkesin |
| Bakım | ✔ | ✔ | ✔ | ✖ (iptal edilir) |
| Bildirim | ✖ | Kendi | Okundu yapma | Kendi |
| Rapor, denetim kaydı | ✖ | ✔ | ✖ | ✖ |

**İş atanmaz:** `canBeAssignedTickets` ve `canBeAssignedMaintenance` yönetici için "hayır" der; bu yüzden "Bana atanan" süzgeci onda görünmez ve atanmamış talebi işleme almadan önce birini atar.

### Güvenlik

- Rol ve durum değişikliği eski ve yeni değeriyle denetim kaydına düşer.
- Kapatılan hesabın açık token'ı hemen 401 alır, çünkü hesap her istekte veritabanından okunur.
- Yönetici kullanıcının parolasını göremez; yalnızca yeni hesaba geçici parola verir, kullanıcı ilk girişte değiştirir.

## 5. Adımlar ve onay noktaları

1. Yetki tablosunun `ADMIN` sütununu backend testiyle doğrula (Adım 4a).
2. `allowedRoles` içinde yalnızca yöneticiye açık işlemleri tanımla (Adım 5, 13).
3. Menü ve rota korumasını role göre süz (Adım 7).
4. Yönetim ekranlarını ve kilit nedenlerini yaz (Adım 13).
5. Uçtan uca senaryo I3 (Adım 14).

Tablo ile `SecurityConfig` farklıysa **DUR** ve sor.

### Ekran ve davranış

**Alt menü:** Ana sayfa · Cihazlar · Talepler · Bildirimler · Diğer. **"Diğer":** Zimmetler · Bakımlar · Raporlar · Kullanıcılar · Kategoriler · Departmanlar · Denetim kaydı · Profil · Ayarlar · Yardım · Hakkında.

| Ekran | Yöneticide farkı |
|---|---|
| Ana sayfa | Kurum özeti; arama çubuğu genel aramayı açar |
| Cihaz detayı | Fiyat, fatura ve yaşam döngüsü; "Konum" düğmesi yalnızca onda |
| Talep detayı | Atama, sınıflandırma, durum; her yorumda silme |
| Talep ve bakım listesi | "Bana atanan" süzgeci yok |
| Raporlar | Dördüncü sekme "Maliyet" |
| Kullanıcılar | Hesap açma, onay, rol ve durum işlemleri |
| Departmanlar, Denetim kaydı | Yalnızca onda görünür |

**Kodda geçen diğer metinler** ({…}: değişken): "Zimmetli cihazın durumu, iade alınınca değişir" · "Durum, bakım kaydı kapatılınca değişir" · "Emekli cihazın durumu değiştirilemez" · "Bakımdaki cihaz devredilemez" · "Arızalı cihaz devredilemez" · "Bu cihaz şu anda devredilemez" · "\n— Kapanış notu: " · "{…}?assetId={…}${ticketId == null ? "

## 6. Beklenen çıktı biçimi

Ayrı dosya üretilmez; yöneticinin sınırı özet kutusundaki ortak dosyalarda ve yönetim modülünde durur.

### Kod

- `_adminOnly` kümesi yöneticiye özgü işlemleri, `userOperations` ve `userLockReason` kendi hesabındaki kilidi belirler.

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AppAction` (enum) | Uygulamadaki bütün işlemler. Her değer docs/06 tablosunda bir satıra karşılık gelir. Üyeler: `assetListAll`, `assetListOwn`, `assetView`, `fiyatsız`, `assetCreate`, `assetUpdate`, `assetChangeStatus`, `assetChangeLocation`, `assetTimeline`, `assignmentListAll`, `assignmentListOwn`, `assignmentView`, `assignmentCreate`, `assignmentAcknowledge`, `assignmentReturn`, `assignmentTransfer`, `ticketList`, `ticketView`, `ticketCreate`, `ticketChoosePriority`, `commentCreate`, `commentDelete`, `diğerleri`, `ticketUpdate`, `ticketAssign`, `ticketChangeStatus`, `maintenanceView`, `maintenanceCreate`, `maintenanceChangeStatus`, `maintenanceUpdate`, `notificationList`, `notificationMarkRead`, `notificationDelete`, `reportOwn`, `reportOverview`, `reportCosts`, `userView`, `userCreate`, `userChangeStatus`, `userChangeRole`, `profileView`, `profileUpdate`, `categoryManage`, `departmentManage`, `auditView`. |
| `allowedRoles(action)` | Bu işlemi hangi roller yapabilir? `switch` bütün değerleri kapsamak zorunda olduğu için yeni bir AppAction eklenip burası unutulursa kod derlenmez. |
| `can(role, action)` | Rol bu işlemi yapabilir mi? Ekranlarda `role == ...` yazılmaz, bu fonksiyon kullanılır. |
| `actionForPath(location)` | Bölümün alt adresinin gerektirdiği işlem (docs/03 "Tek merkezi yetki dosyası"). Genel arama gibi menüde bölümü olmayan adres de buradadır. Null: ayrı bir yetki gerekmez, bölümün kendi yetkisi yeterlidir. |
| `canSeeAssetCosts(role)` | Cihazın fiyat, fatura ve maliyet bilgisini görebilir mi? Backend bu alanları EMPLOYEE'ye boş gönderir; bütün cihazları görebilen roller bunları da görür (FR-16). |
| `selectableStatuses(role, current)` | Elle seçilebilen yeni durumlar (FR-19). "Zimmetli" ve "Bakımda"yı yalnızca sistem atar. |
| `statusLockReason(current)` | Durum elle değiştirilemiyorsa nedeni; değiştirilebiliyorsa null. |
| `canAcknowledge(user, assignment)` | Teslimi yalnızca cihazı alan kişi onaylar; ADMIN başkasının yerine onaylayamaz (FR-25). |
| `canReturn(role, assignment)` | Aktif zimmet her durumda iade alınabilir; cihaz bakımda olsa bile (FR-26). |
| `canTransfer(role, assignment)` | Devir yalnızca cihaz "Zimmetli" iken olur. Bakımdaki cihazın da sahibi olabilir ama backend devrini reddeder (FR-27, iş kuralı 5). |
| `transferLockReason(assignment)` | Aktif zimmetteki cihaz devredilemiyorsa nedeni; devredilebiliyorsa null (iş kuralı 5). |
| `canAssignAsset(role, status, departmentId)` | Yalnızca müsait ve ortak kullanımda olmayan cihaz kişiye zimmetlenir (FR-24, iş kuralı 2). `departmentId` doluysa cihaz departmanın ortak cihazıdır. |
| `nextTicketStatuses(role, current)` | Talebin geçebileceği durumlar (FR-36). Kuralı veritabanı uygular (`fn_tickets_guard`); çözülen talep yeniden işleme alınmaz, kapanan talep hiç değişmez. |
| `canBeAssignedTickets(role)` | Talep yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 4 ve 6). |
| `canDeleteComment(user, comment, status)` | Yorumu yazan veya ADMIN siler; kapalı talepte kimse silemez (FR-33). |
| `maxTicketNote` | Çözüm ve kapanış notunun en fazla uzunluğu (backend `TicketStatusRequest`). |
| `closingNoteLimit(resolutionNote)` | Backend kapanış notunu çözüm notunun sonuna ekler ve birleşimi 1000 karakterde sessizce keser. Sınır kalan yere göre konur ki yazılan kaybolmasın (iş kuralı 3). |
| `AppSection` (enum) | Menüdeki bölümler (docs/modules/dashboard.md "Yetkilendirme"). Adı, ikonu ve rotası `app_menu.dart` içindedir; burada yalnızca yetkisi durur. Üyeler: `home`, `assets`, `tickets`, `notifications`, `more`, `assignments`, `maintenance`, `reports`, `users`, `categories`, `departments`, `audit`, `profile`, `settings`, `help`, `about`. |
| `requiredAction(section)` | Bölümü açmak için gereken işlem. Null: oturum açık olması yeterli. |
| `canOpen(role, section)` | Rol bu bölümü açabilir mi? Menü ve rota koruması aynı fonksiyonu kullanır (FR-09, R13). |
| `tabSections` | Alt menüdeki sekmeler, sırasıyla. |
| `moreSections` | "Diğer" sayfasındaki satırlar, sırasıyla. |
| `bottomMenuFor(role)` | Yardımcı fonksiyon |
| `moreMenuFor(role)` | Yardımcı fonksiyon |
| `AppSectionMenu` (extension) | Bölümlerin görünen adı, ikonu ve rotası (docs/05 "Role göre menü"). Kimin hangi bölümü göreceği burada değil, `permissions.dart` içinde belirlenir. Üyeler: `route`, `icon`. <br>`label(role)`: Yalnızca kendi kayıtlarını gören rolde ad da bunu söyler ("Cihazlarım"). |
| `sectionsWithList` | Listesi yapılmış bölümler; "Tümünü gör ›" yalnızca bunlarda çıkar. Her modül kendini ekler. |
| `sectionOf(location)` | Adresin ait olduğu bölüm; alt adresler de dahildir (`/maintenance/5` → bakım). Hiçbir bölüme ait değilse null (örnek: `/login`). |
| `AppRoutes` | Menü dışındaki rota adresleri (docs/05 "Ekran listesi"). Bölümlerin rotası `app_menu.dart` içindedir. Üyeler: `startup`, `intro`, `login`, `register`, `changePassword`, `assetNew`, `assetScan`, `search`, `ticketNew`, `assignmentNew`, `assignmentsActive`, `assignmentsAll`, `assignment(id)`, `assignmentReturn(id)`, `assignmentTransfer(id)`, `maintenanceUpcoming`, `maintenanceAll`, `maintenanceSearch(query)`, `maintenanceOf(assetId)`, `maintenance(id)`, `maintenanceEdit(id)`, `maintenanceNew`, `userNew`, `user(id)`, `categoryNew`, `categoryEdit(id)`, `departmentNew`, `departmentEdit(id)`. <br>`assetTypeCode`: Okutma ekranı, elle yazma alanı odaklı. <br>`assignmentsPending`: Zimmet listesi, istenen filtreyle (`AssignmentFilters.initial`). <br>`assignmentsSearch(query)`: Bütün zimmetler, genel aramanın metniyle. <br>`assignmentNewFor(assetId)`: Yeni zimmet, `assetId` cihazı seçili. <br>`maintenanceOverdue`: Bakım listesi, istenen süzgeçle (`MaintenanceFilters.initial`). <br>`maintenanceNewFor(assetId, {ticketId})`: Yeni bakım, `assetId` cihazı seçili; `ticketId` verilirse talebe bağlı. <br>`ticketNewFor(assetId)`: Yeni talep, `assetId` cihazı seçili. |
| `redirectFor({status, mustChangePassword, location, role, introSeen})` | Korumalı ekranların tek kontrol noktası (R13; auth.md ve dashboard.md "Yetkilendirme"). Gidilmesi gereken adresi, istenen adres uygunsa null döner. Önce oturuma, sonra role bakar. |
| `createRouter(auth, settings)` | Oturum durumu değişince `redirectFor` yeniden çalışır; ekranlar elle yönlendirme yapmaz.  Tercihler dinlenmez, yalnızca okunur: tanıtım bitince ekran girişi kendisi açar. |

## 7. Kabul kriterleri ve test planı

- **AC-05:** menü tablodakiyle aynıdır. **AC-13:** son aktif yöneticinin rolü düşürülemez. **AC-19:** rol değişikliği denetim kaydında eski ve yeni değeriyle görünür.

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/core/permissions_test.dart` | 2 | tablo bütün AppAction değerlerini bir kez kapsar · …: ADMIN=…, IT_STAFF=…, EMPLOYEE=… |
| `test/core/app_menu_test.dart` | 3 | T03 … menüsü doğru öğe, ad ve sırada (FR-09) · T04 her rol × her bölüm: yetkisiz olan ana sayfaya gider (R13) · T04 benzer adres bölümün parçası sayılmaz (R13) |
| `test/core/user_rules_test.dart` | 4 | T01 dört ekran durumu; onaysız kapalı hesap reddedilmiştir (FR-48) · T03 …, onaylı: … → işlemler (FR-49 - FR-51) · T03 kendi hesabında hiçbir işlem yok, nedeni yazar (FR-50, FR-51) · T04 kullanıcı adresleri üç rolle (FR-48, FR-52, R13) |

- Backend yetki: `PermissionMatrixIntegrationTest`, 59 satırın `ADMIN` sütunu.
- Backend kural: `AuthIntegrationTest.lastActiveAdminCannotDisableOrDemoteHimself`, `TicketIntegrationTest.onlyItStaffCanBeAssignedAdminCannot`, `TicketIntegrationTest.adminDeletesAnyonesCommentAndActorIsAdmin`, `MaintenanceIntegrationTest.adminCannotBeMaintenanceAssignee`, `NotificationAuditIntegrationTest.othersCannotDeleteNotificationEvenAdmin`.
- Uçtan uca: `integration_test/roles_test.dart` I3: kullanıcılar, denetim kaydı ve maliyet görünür.

## 8. Öz denetim listesi

- [ ] Yönetici kendi hesabında işlem düğmesi görüyor mu? (Beklenen: hayır)
- [ ] Başkasının zimmetinde "Teslim aldım" görünüyor mu? (Beklenen: hayır)
- [ ] "Bana atanan" süzgeci yöneticide var mı? (Beklenen: hayır)
- [ ] `_adminOnly` listesi `docs/06` ile aynı mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Yönetici kendini dışarıda bırakır | Kendi hesabı kilitli; son yönetici kuralı backend'de |
| Yönetici her şeyi yapar sanılır | Kişisel kayıtlar (bildirim, teslim onayı) ona da kapalıdır |

## 10. Sonuç ve sapmalar

- Her modül adımında yönetici hesabıyla bulutta denendi; uçtan uca I3 senaryosu iki kez geçti (2026-12-29).
- Son yönetici kuralı (AC-13) bulutta denenmedi; hesabı riske atmamak için yalnızca backend testiyle doğrulandı.
- **Değişen karar:** yorumu ilk öneride yalnızca yazan silebiliyordu; Adım 2'de `ADMIN` de eklendi.
