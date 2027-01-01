# Prompt: Talep · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/tickets` uçları |
| Gereksinimler | FR-28 - FR-36 · R09, R11 |
| Dokümanlar | [`docs/modules/tickets.md`](../../../modules/tickets.md) |
| Dosyalar | `lib/repositories/ticket_repository.dart` |
| Commit'ler | `02bbfb9`, `49a9145` |
| Günlük | Kayıt 13 |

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

<!-- ortak: modules/tickets/module-context.md -->
### Talebin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `support_tickets` | `ticket_id`, `requester_id` (açan çalışan), `asset_id`?, `assigned_to_id`?, `ticket_type`, `category`, `title` (200), `description`?, `priority` (varsayılan `MEDIUM`), `status` (varsayılan `OPEN`), `resolution_note`? (1000), `created_at`, `resolved_at`?, `updated_at`, `updated_by_id` |
| `ticket_comments` | `comment_id`, `ticket_id`, `author_id` (çalışan), `body` (2000), `created_at` |
| `ticket_status_history` | `history_id`, `ticket_id`, `old_status`?, `new_status`, `changed_by_id`, `changed_at` |

- **Kısıtlar:** çözülen ve kapanan talepte `resolved_at` ve `resolution_note` dolu olmak zorundadır (`ck_tickets_resolved_consistency`, `ck_tickets_resolution_note`); işlemdeki ve bekleyen talepte atanan zorunludur
  (`ck_tickets_assignee_required`).
- **Tetikleyiciler:** `trg_tickets_02_guard` durum geçişini ve atananın BT personeli olmasını denetler; `trg_tickets_03_history` geçmiş satırını yazar; `trg_tickets_04_notify` atanana ve açana bildirim üretir; `trg_tickets_no_delete` silmeyi engeller.
  Geçmiş satırı değiştirilemez (`trg_ticket_history_immutable`).
- **Silme politikası:** talep silinmez, kapatılır. Yalnızca yorum silinir; metni `audit_logs`'ta kalır.

### Talebin API örnekleri

`GET /tickets?page=0&size=20&open=true` cevabındaki `content` satırı:

```json
{"ticketId": 12, "title": "Laptop ekranı titriyor", "ticketType": "INCIDENT", "category": "HARDWARE", "priority": "MEDIUM", "status": "OPEN", "requesterId": 7,
 "requesterName": "Ad Soyad", "requesterDepartment": "Muhasebe", "assignedToId": null, "assigneeName": null, "assetId": 1, "assetTag": "A-0001",
 "createdAt": "2026-12-25T07:00:00Z", "updatedAt": "2026-12-25T08:00:00Z", "resolvedAt": null, "ageHours": 30}
```

`GET /tickets/{id}` ve yorum silme dışındaki bütün işlemler:

```json
{"ticket": {"ticketId": 12, "status": "OPEN"}, "description": "Ekran zaman zaman titriyor.", "resolutionNote": null, "resolutionMinutes": null,
 "comments": [{"commentId": 1, "authorId": 7, "authorName": "Ad Soyad", "authorRole": "EMPLOYEE", "body": "Sabahları daha sık oluyor.", "createdAt": "2026-12-25T07:30:00Z"}],
 "history": [{"historyId": 1, "oldStatus": null, "newStatus": "OPEN", "changedById": 7, "changedByName": "Ad Soyad", "changedAt": "2026-12-25T07:00:00Z"}]}
```

(`ticket` nesnesi liste satırının bütün alanlarını taşır.) Yeni talep gövdesi; `EMPLOYEE`'de `priority` anahtarı hiç bulunmaz:

```json
{"title": "Laptop ekranı titriyor", "description": "Sabahtan beri", "ticketType": "INCIDENT", "category": "HARDWARE", "priority": "HIGH", "assetId": 1}
```

`GET /tickets/workload` satırı:

```json
{"employeeId": 31, "staffName": "Ad Soyad", "activeTickets": 1, "highPriorityTickets": 0, "openMaintenance": 2}
```

### Talep modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/ticket.dart`, `lib/models/ticket_filters.dart`, `lib/models/enums.dart` |
| Repository | `lib/repositories/ticket_repository.dart` |
| Provider | `lib/providers/ticket_list_provider.dart`, `lib/providers/ticket_list_request.dart`, `lib/providers/ticket_detail_provider.dart` |
| Ekran | `lib/screens/tickets/ticket_list_screen.dart`, `lib/screens/tickets/ticket_detail_screen.dart`, `lib/screens/tickets/ticket_form_screen.dart` ve `widgets/` |
| Backend | `TicketController`, `TicketService`, `TicketDtos`, `TicketQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/tickets.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/tickets` | `page`, `size`, `q`, `status`, `open`, `priority`, `unassigned`, `mine` | 200, `PageResponse` | 401 |
| `GET /api/v1/tickets/{id}` | yok | 200, detay | 401, 403 (başkasının talebi), 404 |
| `POST /api/v1/tickets` | `title`, `description`, `ticketType`, `category`, `priority`, `assetId` | 201, detay | 400, 401, 403 |
| `PATCH /api/v1/tickets/{id}` | `priority`, `category`, `ticketType` (boş olan değişmez) | 200, detay | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/tickets/{id}/assign` | `{ "assigneeId": 12 }`; kaldırmak için `null` | 200, detay | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/tickets/{id}/status` | `{ "status": "RESOLVED", "note": "…" }` | 200, detay | 400, 401, 403, 404, 409 |
| `GET /api/v1/tickets/workload` | yok | 200, liste | 401, 403 |
| `POST /api/v1/tickets/{id}/comments` | `{ "body": "…" }` | 201, detay | 400, 401, 403, 404, 409 |
| `DELETE /api/v1/tickets/{id}/comments/{commentId}` | yok | 204, boş | 401, 403, 404, 409 |
| `GET /api/v1/assets/my`, `GET /api/v1/assets?q=` | Cihaz seçimi | 200 | `assets.md` |

- `size` varsayılan 20, en fazla 100. Kullanılmayan parametreler: `category`, `assigneeId`, `requesterId`, `assetId`, `sort`.
- Bilinmeyen filtre değeri hata vermez, **boş liste** döner. Bu yüzden değerler yalnızca enum'dan üretilir.
- `EMPLOYEE`'de backend talebi açanı zorla kendisi yapar; `mine` ve `unassigned` yok sayılır.
<!-- /ortak -->

<!-- ortak: docs/modules/tickets.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

**Form kuralları** (backend ile aynı kural; hata alanın altında, NFR-03)

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Başlık `title` | ✔ | Boş olamaz, en fazla 200 | "Başlık zorunludur" / "Başlık en fazla 200 karakter" |
| Açıklama `description` | | En fazla 5000 | "Açıklama en fazla 5000 karakter" |
| Tür, kategori, öncelik | Hazır seçili | Listeden | Yok |
| Cihaz `assetId` | | `EMPLOYEE`'de yalnızca kendi cihazı | Listeden seçilir |
| Yorum `body` | ✔ | Boş olamaz, en fazla 2000 | "Yorum boş olamaz" / "Yorum en fazla 2000 karakter" |
| Çözüm notu `note` | ✔ | Boş olamaz, en fazla 900 | "Çözüm açıklaması zorunludur" / "Açıklama en fazla 900 karakter" |
| Kapanış notu `note` | ✔ | Boş olamaz, sınır iş kuralı 3 | "Kapanış açıklaması zorunludur" / "Açıklama en fazla {n} karakter" |

**Sunucudan gelen hatalar**

| Kod | Ne zaman? | Kullanıcının gördüğü mesaj | Gösterim |
|---|---|---|---|
| 400, `fieldErrors` dolu | Alan kuralı | Backend'in alan mesajı | Alanın altında |
| 400, form | Cihaz bulunamadı | Backend mesajı | SnackBar |
| 400, atama | Personel artık aktif değil | "Bu kişiye artık atama yapılamıyor. Listeyi yenileyin." (backend metninde ham rol adı geçtiği için mobil kendi metnini yazar) | Panelde; liste yenilenir |
| 400, durum | Atanan yok | "İşleme alınan veya beklemedeki talebin atanmış bir BT personeli olmalıdır" | SnackBar |
| 401 | Oturum bitti | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| 403, form | Cihaz artık kendisinde değil | "Bu işlem için yetkiniz yok." | SnackBar; girilenler kalır |
| 403, detay | Başkasının talebi | "Bu işlem için yetkiniz yok." | Hata görünümü, "Geri dön" |
| 404 | Talep yok | "Kayıt bulunamadı veya kaldırılmış." | Hata görünümü, "Geri dön" |
| 404, yorum silme | Yorum zaten silinmiş | "Kayıt bulunamadı veya kaldırılmış." | SnackBar; detay yenilenir |
| 409 | Geçiş geçersiz ("Bu durum geçişine izin verilmiyor"), talep kapanmış ("Kapatılmış talep değiştirilemez; talepler yeniden açılmaz", "Kapatılmış talebe yorum eklenemez", "Kapatılmış talepteki yorum silinemez") | Backend mesajı | Diyalog; ardından detay yenilenir |
| Ağ hatası | | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." | Ekranda "Tekrar dene"; formda SnackBar |
| 5xx | | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." | Aynı |

**Zaman aşımı ve çift kayıt.** Cihazın etiketi tekildir, talebin tekil bir alanı yoktur: cevabı gelmeyen istek sunucuda kaydedilmiş olabilir ve
ikinci gönderim **ikinci talebi** açar. Yeni talepte ağ hatası mesajına "Talep oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol
edin." eklenir. Yorumda detay yenilenir ki yazılmışsa görünsün.
<!-- /ortak -->

## 1. Rol ve bağlam

`ApiClient` ve modeller hazırdır. Her metot tek uca karşılık gelir.

### Akış

- **Önce:** `domain.md`, `ApiClient`, `response_parser.dart`.
- **Üretir:** `TicketRepository`.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Talebin bütün istekleri tek sınıfta toplansın, değişiklik açık listelere haber verilsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/tickets.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- Yazma işlemleri `support_tickets`, `ticket_comments` tablolarını değiştirir; geçmiş ve bildirim satırlarını veritabanı yazar.

### API

- İşlemlerin hepsi güncel `TicketDetail` döner; yorum silme 204 döner ve detay yeniden istenir.
- Sayfa cevabı `PageResult`'tır: `content`, `page` (0'dan başlar), `size`, `totalElements`, `totalPages`.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.
- `changes` yalnızca listeyi etkileyen işlemlerde haber verir; yorumda vermez.
- Boş filtre parametresi gönderilmez.

### Roller ve yetkiler

- `EMPLOYEE`: `GET /tickets`, `GET /tickets/{id}`, `POST /tickets`, yorum ekleme ve kendi yorumunu silme.
- Sınıflandırma, atama, durum ve iş yükü uçları `EMPLOYEE`'ye 403'tür.

### Güvenlik

- Açan kişi gövdede gönderilmez. Notlar ve yorumlar baştaki ve sondaki boşluktan arındırılır.

## 5. Adımlar ve onay noktaları

1. `fetchTickets` ve parametreleri.
2. `fetchTicket`, `createTicket`.
3. `classify`, `assign`, `changeStatus` ve `changes` bildirimi.
4. `fetchWorkload`, `addComment`, `deleteComment`.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `TicketRepository` | Destek talebi uçları (`/api/v1/tickets`). Talep silinmez, kapatılır; yalnızca yorum silinir. Üyeler: `TicketRepository(_api)`, `pageSize`, `createTicket(input)`, `fetchWorkload()`. <br>`changes`: Talep eklenince veya değişince haber verir; açık olan liste kendini yeniler (iş kuralı 12). <br>`fetchTickets({page, size, query, open, status, priority, mine, unassigned})`: Backend EMPLOYEE'ye yalnızca kendi taleplerini döner (FR-28, FR-29). Boş filtre gönderilmez. `open`: çözülmemişler (açık, işlemde, beklemede). <br>`fetchTicket(id)`: Talep detayı; EMPLOYEE başkasının talebinde 403 alır (FR-31). <br>`classify(id, {priority, category, type})`: Yalnızca verilen alan değişir (FR-34). <br>`assign(id, employeeId)`: `employeeId` null ise atama kaldırılır; yalnızca açık talepte olur (FR-35). <br>`changeStatus(id, status, {note})`: Çözerken ve kapatırken `note` zorunludur (FR-36). <br>`addComment(id, body)`: Yorum listeyi değiştirmez, `changes` haber vermez. <br>`deleteComment(id, commentId)`: Cevabı boştur (204); detay yeniden istenir (FR-33). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/ticket_repository_test.dart` | 8 | T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider (FR-28, FR-29) · T02 talep açma: öncelik yalnızca verilirse gövdededir (FR-30) · T02 sınıflandırma yalnızca değişen alanı gönderir (FR-34) · T02 atama; kaldırmada null açıkça gider (FR-35) · T02 durum ve not (FR-36) · T02 detay ve iş yükü (FR-31, FR-35) · T02 yorum yazma ve silme listeyi yenilemez (FR-32, FR-33) · T02 okunamayan cevap server hatası olur, liste yine yenilenir (NFR-04) |

- Backend: `TicketIntegrationTest`, `PermissionMatrixIntegrationTest`.

## 8. Öz denetim listesi

- [ ] Atamayı kaldırma `{"assigneeId": null}` gönderiyor mu?
- [ ] Her gövde testte birebir karşılaştırılıyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Başkası işleme aldıysa cevap 200'dür | Detaydaki atanan ekranda karşılaştırılır |

## 10. Sonuç ve sapmalar

- Adım 9, Parça 1'de yazıldı; bulutta üç rolle denendi.
