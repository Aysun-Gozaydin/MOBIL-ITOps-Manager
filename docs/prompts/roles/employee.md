# Prompt: Çalışan rolü (`EMPLOYEE`)

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Çalışanın menüsü, görebildikleri, yapabildikleri; göremedikleri ve backend'in reddettikleri |
| Gereksinimler | FR-09, FR-10, FR-14, FR-16, FR-23, FR-25, FR-28, FR-30 - FR-33, FR-41 - FR-44, FR-53 · AC-05 - AC-07 · R13 - R17 |
| Dokümanlar | [`docs/06`](../../06-authentication-authorization.md) yetki tablosu, [`docs/05`](../../05-ui-ux-guidelines.md) "Role göre menü" |
| Kod | `lib/core/permissions.dart`, `app_menu.dart`, `app_router.dart`; backend `SecurityConfig`, `AssetService`, `TicketService`, `AssignmentService`, `EmployeeService` |
| Commit'ler | `78890d9` (yetki testi), `2fdfe74` (yetki dosyası), `958b747` (menü), sonra her modülün kendi commit'leri; uçtan uca `139edc0`, `895d736` |
| Günlük | Kayıt 4, 9, 11, 13 - 17, 18 |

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

Çalışan, kurumun BT dışındaki personelidir. Kendi cihazını görür, teslim aldığını onaylar, sorununu bildirir ve sonucunu izler. Yeni kayıt olan herkes bu rolle başlar.

### Akış

- **Önce hazır olmalı:** giriş ve oturum, `can()`, role göre süzülen menü.
- **Bu dosya tanımlar:** çalışanın her modüldeki sınırını. Modüller bu sınıra göre yazılır.
- **Tipik iş akışı:** yönetici hesabı onaylar → BT cihazı zimmetler → çalışan "Teslim aldım" der → sorun olunca cihaz detayından "Sorun bildir" → BT çözer → çalışan bildirim alır, sonucu okur.
- **Sonraki:** `roles/it-staff.md` ve `roles/admin.md` aynı işin diğer yanını anlatır.

## 2. Amaç

Çalışan yalnızca kendi cihaz, zimmet, talep ve bildirimlerini görsün; başkasının kaydına ve yönetim işlerine ekrandan, adresten ve doğrudan istekle ulaşamasın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/06` | Yetki tablosunun `EMPLOYEE` sütunu |
| `docs/05` | "Role göre menü" |
| `backend/.../config/SecurityConfig.java` | Rolün çağırabildiği uçlar |
| `AssetService`, `TicketService`, `AssignmentService`, `NotificationService` | "Kendi" kuralları ve mesajları |

### Veri

| Veri | Çalışan hangisini görür? |
|---|---|
| `assets` | Açık zimmeti kendisinde olan; iade edince göremez |
| `assignments` | `employee_id` kendisi olan, geçmiş dahil |
| `support_tickets`, `ticket_comments`, `ticket_status_history` | `requester_id` kendisi olan talepler |
| `notifications` | `recipient_id` kendi hesabı olan |
| `users`, `employees` | Yalnızca kendi kaydı |
| `asset_categories`, `departments` | Seçim listesi, yalnızca okuma |
| `maintenance_records`, `audit_logs`, `purchases`, `suppliers`, `fault_records` | Hiçbiri |

Çalışan şu kayıtları yazar: kendi talebi ve yorumu (ekleme), kendi yorumu ve bildirimi (silme), kendi zimmetinin `acknowledged_at` alanı, bildiriminin okundu bilgisi, kendi telefonu ve parolası.

### API

| İzinli uç (`/api/v1`) | Sınırı |
|---|---|
| `GET /reports/me` | Kendi dört sayısı |
| `GET /assets/my`, `GET /assets/{id}` | Yalnızca kendine zimmetli; fiyat ve fatura alanları `null` |
| `GET /assignments/my`, `GET /assignments/{id}` | Kendi zimmetleri |
| `POST /assignments/{id}/acknowledge` | Kendi zimmeti, bir kez |
| `GET /tickets`, `GET /tickets/{id}` | Backend açanı zorla kendisi yapar |
| `POST /tickets` | Öncelik gönderilmez; yalnızca kendi cihazı bağlanır |
| `POST /tickets/{id}/comments`, `DELETE …/comments/{id}` | Kendi talebi; kendi yorumu, talep kapalı değilken |
| `GET /notifications`, `…/unread-count`, `PATCH …/read`, `POST …/read-all`, `DELETE` | Kendi bildirimleri |
| `GET`, `PUT /auth/me`, `POST /auth/change-password`, `/auth/logout` | Kendi hesabı; yalnızca telefon değişir |
| `GET /employees/{id}` | Yalnızca kendisi (Profil'deki birim bilgisi) |

Talep açma gövdesi (`priority` anahtarı **hiç yoktur**):

```json
{"ticketType": "INCIDENT", "category": "HARDWARE", "title": "Ekran titriyor", "description": "Sabahtan beri", "assetId": 1}
```

| Reddedilen istek | Cevap |
|---|---|
| `GET /assets`, `/assignments`, `/maintenance`, `/users`, `/employees`, `/audit-logs`, `/reports/overview`, `/reports/costs`, `/tickets/workload` | 403 "Bu işlem için yetkiniz yok" |
| Cihaz, zimmet, bakım, kategori, departman ve kullanıcı yazma uçları; talebin önceliği, ataması ve durumu | 403 "Bu işlem için yetkiniz yok" |
| Başkasının cihazı | 403 "Yalnızca size zimmetli cihazları görebilirsiniz" |
| Başkasının talebi | 403 "Yalnızca kendi taleplerinizi görebilirsiniz" |
| Başkasının zimmeti | 403 "Yalnızca kendi zimmetlerinizi görebilirsiniz" |
| Öncelikli talep | 403 "Öncelik yalnızca BT personeli tarafından belirlenir" |
| Başkasının cihazıyla talep | 403 "Talebe yalnızca size zimmetli bir cihazı bağlayabilirsiniz" |
| Başkasının bildirimi | 404 (varlığı gizlenir) |

## 4. Kısıtlar

- Çalışan için ayrı uygulama, ayrı menü listesi veya ayrı ekran sınıfı yazılmaz; aynı ekran `can()` ile süzülür.
- Ekranda `role == UserRole.employee` yazılmaz.
- Gösterilmeyen yetkiler için "yetkiniz yok" düğmesi konmaz; düğme hiç çıkmaz.

### Roller ve yetkiler

Çalışanın `AppAction` değerleri; burada yazmayan her işlem için `can()` "hayır" der:

`assetListOwn`, `assetView`, `assignmentListOwn`, `assignmentView`, `assignmentAcknowledge`, `ticketList`, `ticketView`, `ticketCreate`, `commentCreate`, `commentDelete`, `notificationList`, `notificationMarkRead`, `notificationDelete`, `reportOwn`, `profileView`, `profileUpdate`.

| Özellik | C | R | U | D |
|---|---|---|---|---|
| Cihaz | ✖ | Kendi, fiyatsız | ✖ | ✖ |
| Zimmet | ✖ | Kendi | Yalnızca teslim onayı | ✖ |
| Talep | ✔ | Kendi | ✖ | ✖ |
| Yorum | Kendi talebine | Kendi talebindekiler | ✖ | Kendi yorumu |
| Bildirim | ✖ | Kendi | Okundu yapma | Kendi |
| Profil | ✖ | Kendi | Telefon, parola | ✖ |
| Bakım, rapor, kullanıcı, kategori, departman, denetim kaydı, genel arama | ✖ | ✖ | ✖ | ✖ |

**Rota koruması:** `/search`, `/maintenance`, `/reports`, `/users`, `/categories`, `/departments`, `/audit-logs`, `/assets/new`, `/assets/{id}/edit`, `/assignments/new`, `/assignments/{id}/return` ve `/assignments/{id}/transfer` adresleri `/home`'a döner.

**Kendi kaydını soran yardımcılar:** `canAcknowledge(user, assignment)` zimmetin çalışanını, `canDeleteComment(user, comment, status)` yorumu yazanı denetler.

### Güvenlik

- Fiyat, fatura, tedarikçi ve bakım maliyeti backend'de silinir; telefona hiç gelmez.
- Sahiplik, istekte gönderilen bir numaraya değil token'daki kullanıcıya göre belirlenir.
- İade edilen cihazın eski bildirimine dokununca 403 gelir; ekran "Bu cihaz şu anda size zimmetli değil." ve "Geri dön" gösterir.
- Çevrimdışı kopyada yalnızca kendi cihaz, zimmet, talep ve bildirim listesi bulunur; çıkışta silinir.
- Rolü değişirse eski rolün kopyası açılmaz, çünkü anahtar rolü de içerir.

## 5. Adımlar ve onay noktaları

1. Yetki tablosunun `EMPLOYEE` sütununu backend testiyle doğrula (Adım 4a).
2. `allowedRoles` içinde çalışanın işlemlerini tanımla (Adım 5).
3. Menü ve rota korumasını role göre süz (Adım 7).
4. Her modülde çalışanın görünümünü ve boş durum metnini aynı ekranda yaz (Adım 8 - 11).
5. Üç rolü emülatörde uçtan uca çalıştır (Adım 14).

Tablo ile `SecurityConfig` farklıysa **DUR** ve sor.

### Ekran ve davranış

**Alt menü:** Ana sayfa · Cihazlarım · Taleplerim · Bildirimler · Diğer. **"Diğer":** Zimmetlerim · Profil · Ayarlar · Yardım · Hakkında.

| Ekran | Çalışanda farkı |
|---|---|
| Ana sayfa | Üç kart: Cihazlarım, Açık taleplerim, Tüm taleplerim; onay bekleyen zimmet varsa uyarı kartı. Arama çubuğu "Cihaz etiketi ara…" |
| Cihazlarım | Arama, filtre ve "Cihaz ekle" yok. Boş: "Üzerinize zimmetli cihaz yok" |
| Cihaz detayı | Satın alma, yaşam döngüsü ve yönetim düğmeleri yok; altta "Sorun bildir" |
| QR okutma | Yalnızca kendi cihazlarında arar |
| Zimmetlerim | Durum filtresi: Onay bekleyen, Aktif, Geçmiş; istek göndermez, gelen listeyi süzer. Boş: "Size bir cihaz verildiğinde burada görünür." |
| Zimmet detayı | Kendi bekleyen zimmetinde "Teslim aldım" ve onay sorusu; iade ve devir yok |
| Taleplerim | Yalnızca durum filtresi; satırda açan yerine atanan yazar. Boş: "Henüz talebiniz yok" ve "Talep aç" |
| Talep detayı | İşlem çubuğu yok; yorum yazar, kendi yorumunu siler |
| Yeni talep | Öncelik yerine "Önceliği BT ekibi belirler"; cihaz yalnızca kendi cihazlarından |
| Bildirimler, Profil, Ayarlar, Yardım, Hakkında | Diğer rollerle aynı; yardım soruları role göre süzülür |

Her ekranda yükleniyor, hata, boş ve veri durumu vardır. Telefonda alt menü, tablette yan ray; menü öğeleri aynıdır.

## 6. Beklenen çıktı biçimi

Ayrı dosya üretilmez; çalışanın sınırı aşağıdaki ortak dosyalarda durur.

### Kod

| Dosya | Çalışanla ilgili kısım |
|---|---|
| `core/permissions.dart` | `_everyone` kümesi, `canAcknowledge`, `canDeleteComment`, `bottomMenuFor`, `moreMenuFor` |
| `core/app_menu.dart` | "Cihazlarım", "Taleplerim", "Zimmetlerim" adları |
| `repositories/` | `fetchMySummary`, `fetchMyAssets`, zimmette kendi listesi |
| `models/asset.dart` | Boş gelebilen satın alma alanları |
| Backend | `caller.isEmployee()` denetimleri, `AssetDetail.forEmployee()` |

**Yetki dosyasının üyeleri**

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

**Ayrıntı adları.** `permissions.dart` içindeki kilit nedenleri ("Emekli cihazın durumu değiştirilemez", "Zimmetli cihazın durumu, iade alınınca değişir", "Durum, bakım kaydı kapatılınca değişir", "Bakımdaki cihaz devredilemez", "Arızalı cihaz devredilemez", "Bu cihaz şu anda devredilemez") ve kapanış notunun sınırı (`joined`, `separator`: yeni satırda "— Kapanış notu: ") yönetim düğmelerine aittir; çalışan bunları görmez.

## 7. Kabul kriterleri ve test planı

| Tür | Test | Ne dener? |
|---|---|---|
| Backend yetki | `PermissionMatrixIntegrationTest` | 59 satırın `EMPLOYEE` sütunu |
| Backend sahiplik | `AssetIntegrationTest.employeeSeesOnlyOwnAssignedAssetWithoutPrice`, `TicketIntegrationTest.employeeVisibilityPriorityAndAssetRules`, `AssignmentIntegrationTest.employeeAcknowledgesOnlyOwnAndSeesOnlyOwn`, `NotificationAuditIntegrationTest` | "Kendi" kuralları |
| Birim | `permissions_test`, `app_menu_test`, `app_router_test` | İşlemler, menü, rota |
| Ekran | `navigation_test`, `home_screen_test`, `asset_list_screen_test`, `asset_detail_screen_test`, `assignment_list_screen_test`, `ticket_form_screen_test`, `ticket_detail_screen_test` | Çalışan görünümü |
| Erişilebilirlik | `test/accessibility/` | `EMPLOYEE` ile ana sayfa, talep formu, bildirimler, profil, ayarlar, yardım, hakkında |
| Uçtan uca | `integration_test/roles_test.dart` I1, I4, I5 | 12 adres ana sayfaya döner; 21 istek 403 alır |

- **AC-05:** menü tablodakiyle aynıdır. **AC-06:** `GET /users` 403 döner. **AC-07:** başkasının talebi 403 döner.

## 8. Öz denetim listesi

- [ ] Çalışanın oturumunda yönetim uçlarından biri çağrılıyor mu? (Beklenen: hayır)
- [ ] Cihaz detayında fiyat görünüyor mu? (Beklenen: hayır)
- [ ] Talep isteğinde `priority` anahtarı var mı? (Beklenen: hayır)
- [ ] On iki yetkisiz adresin hepsi ana sayfaya dönüyor mu?
- [ ] Boş durumlar çalışana ne yapacağını söylüyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Rol testinden geçen uçta sahiplik denetlenmemiş olabilir | Her "Kendi" satırının ayrı modül testi vardır |
| Cihaz iade edilince eski bağlantılar 403 verir | Talep ve geçmiş zimmet detayında cihaz bağlantısı gösterilmez; bildirimde açıklama çıkar |
| Çalışan zimmeti reddedemez | Yanlış zimmet için talep açar; Yardım'da yazar |

## 10. Sonuç ve sapmalar

- Emülatörde bulutla her modül adımında çalışan hesabıyla denendi; `integration_test` iki kez geçti (2026-12-29).
- Adım 7'de yetkisiz adrese emülatörde gidilemedi; bu, Adım 14'teki uçtan uca testle denendi.
- **Değişen karar:** cihaz detayında çalışanın düğmesi yoktu; "Sorun bildir" Adım 9'da eklendi.
