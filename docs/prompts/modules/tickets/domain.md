# Prompt: Talep · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Talep, yorum, geçmiş, iş yükü ve filtre modelleri |
| Gereksinimler | FR-28 - FR-36 · R06, R07 |
| Dokümanlar | [`docs/modules/tickets.md`](../../../modules/tickets.md) |
| Dosyalar | `lib/models/ticket.dart`, `lib/models/ticket_filters.dart` |
| Commit'ler | `02bbfb9`, `7187d8a`, `930511a`, `8e15d1f`, `f1ae5b2`, `28d0430` |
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

<!-- ortak: docs/modules/tickets.md#Veri modelleri -->
### Veri modelleri

Zamanlar ISO-8601'dir. Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

**Enum'lar** (`models/enums.dart`; `TicketStatus` hazır, diğerleri yeni)

| Enum | Backend değeri → ekrandaki ad |
|---|---|
| `TicketStatus` | `OPEN` Açık · `IN_PROGRESS` İşlemde · `WAITING` Beklemede · `RESOLVED` Çözüldü · `CLOSED` Kapalı |
| `TicketPriority` | `LOW` Düşük · `MEDIUM` Orta · `HIGH` Yüksek · `CRITICAL` Kritik |
| `TicketCategory` | `HARDWARE` Donanım · `SOFTWARE` Yazılım · `NETWORK` Ağ · `OTHER` Diğer |
| `TicketType` | `INCIDENT` Arıza / sorun · `REQUEST` İstek |

**`TicketItem`** (`models/ticket.dart`): `ticketId`, `title`, `ticketType`, `category`, `priority`, `status`, `requesterId`,
`requesterName`, `requesterDepartment`, `assignedToId`?, `assigneeName`?, `assetId`?, `assetTag`?, `createdAt`, `updatedAt`,
`resolvedAt`?, `ageHours` (açılıştan çözüme, çözülmediyse şimdiye kadar geçen saat).

**`TicketDetail`**: `ticket` (yukarıdaki nesne), `description`?, `resolutionNote`?, `resolutionMinutes`? (çözülmediyse boş),
`comments`, `history`.

| Sınıf | Alanlar |
|---|---|
| `TicketComment` | `commentId`, `authorId` (**çalışan** numarası, kullanıcı numarası değil), `authorName`, `authorRole`?, `body`, `createdAt` |
| `TicketHistoryItem` | `historyId`, `oldStatus`?, `newStatus`, `changedById`, `changedByName`, `changedAt` |
| `StaffWorkload` | `employeeId`, `staffName`, `activeTickets`, `highPriorityTickets`, `openMaintenance` |

`TicketFilters` (mobil): arama metni, durum grubu, öncelik grubu, atama. `PageResult` ve `AssetListItem` hazırdır.
<!-- /ortak -->

<!-- ortak: docs/modules/tickets.md#İş kuralları -->
### İş kuralları

1. **Durum geçişleri** (veritabanı uygular; rol ayrımı yoktur, `ADMIN` ve `IT_STAFF` aynıdır, `EMPLOYEE` hiçbirini yapamaz):

   | Şimdiki | Geçilebilen |
   |---|---|
   | Açık | İşlemde, Kapalı |
   | İşlemde | Beklemede, Çözüldü, Kapalı |
   | Beklemede | İşlemde, Kapalı |
   | Çözüldü | Kapalı |
   | Kapalı | Yok |

   Açık talep doğrudan çözülemez, önce işleme alınır.
2. Çözüldü ve Kapalı için açıklama zorunludur. Çözülmüş talep kapatılırken **yeni** bir kapanış açıklaması istenir.
3. **Not birleşimi:** backend kapanış notunu çözüm notunun sonuna "— Kapanış notu:" ile ekler ve toplamı **1000 karakterde sessizce
   keser**. Mobil bu yüzden kapanış sınırını kalan yere göre koyar: `min(900, 1000 − çözüm notu − 17)`; sayaç bunu gösterir.
4. **İşleme alma:** `IT_STAFF` atanmamış talebi işleme alınca kendisine atanır. `ADMIN`'de bu olmaz ve istek 400 alır; ekran ona önce "Ata" gösterir.
5. **Yarış:** talebi o sırada başkası işleme aldıysa backend hata vermez, 200 ile güncel kaydı döner. Dönen atanan ben değilsem "Bu talep {ad}
   tarafından işleme alınmış" yazar, "Kaydedildi" yazmaz.
6. Yalnızca **aktif `IT_STAFF`** kullanıcısına atanır; `ADMIN` atanamaz, bu yüzden onda "Bana atanan" filtresi her zaman boş olur ve gösterilmez.
7. Atama yalnızca Açık talepte kaldırılabilir; İşlemde ve Beklemede atanan zorunludur.
8. Öncelik, kategori ve tür, Kapalı dışındaki her durumda değişir. Yalnızca değişen alan gönderilir.
9. **Acil filtresi:** backend tek öncelik süzer, ana sayfadaki kart ise yüksek ve kritiği birlikte sayar. Mobil iki listeyi sırayla okur: önce
   `priority=CRITICAL`, bitince `priority=HIGH` (ikisi de öbür filtrelerle). Toplam ikisinin toplamıdır, kartla aynı çıkar. (karar 2026-12-26)
10. Yorumu yazan veya `ADMIN` siler; kapalı talepte kimse silemez. Karşılaştırma `authorId` ile oturumdaki `employeeId` arasındadır.
11. `EMPLOYEE` isteğinde `priority` alanı **hiç gönderilmez**; gönderilse 403 döner.
12. Her işlem güncel detayı döner, ekranda o gösterilir. Yorum silme 204 döner; detay yeniden istenir. İşlemden sonra liste yenilenir.
13. "Geri al" yoktur: her durum değişikliği kalıcı bir geçmiş satırı ve talebi açana bildirim üretir.
14. Ana sayfa kartları listeyi önceki arama ve filtreleri temizleyerek açar:

    | Kart | Filtre |
    |---|---|
    | Açık talep, Açık taleplerim | Çözülmemiş |
    | Acil talep | Çözülmemiş + Acil |
    | Atanmamış talep | Çözülmemiş + Atanmamış |
    | Tüm taleplerim, "Tümünü gör ›" | Yok |

15. Başlık ve yorumun başındaki ve sonundaki boşluk atılır. Yorum gönderilirken alan kilitlenir; hata olursa metin kalır.

**Bilinen kısıtlar**

Backend'de bulunan beş uyumsuzluk (backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | "Acil talep" kartı yüksek ve kritiği birlikte sayar, liste tek öncelik süzer | İki liste sırayla okunur (iş kuralı 9) |
| 2 | Çözüm ve kapanış notunun birleşimi 1000 karakterde sessizce kesilir | Sınır kalan yere göre konur (iş kuralı 3). Notun tamamı denetim kaydında kalır |
| 3 | Talebi başkası işleme almışsa hata yerine 200 döner | Dönen atanan kontrol edilir (iş kuralı 5) |
| 4 | Talepte tekil alan yoktur; cevabı gelmeyen istek yeniden gönderilirse ikinci talep açılır | Kullanıcı uyarılır; tamamen önlenemez ("Zaman aşımı ve çift kayıt") |
| 5 | Bildirim metninde ham durum adı vardır ("OPEN -> IN_PROGRESS") | Adım 11'de ele alınır (`notifications.md`) |

Diğerleri:

- `EMPLOYEE` talebini düzenleyemez, geri çekemez, kapatamaz; çözümü yetersiz bulursa yorum yazar. Kapalı talep için yeni talep açar.
- İş yükü yalnızca İşlemde ve Beklemede olanları sayar; atanmış ama işleme alınmamış talep görünmez. Metin bu yüzden "işlemdeki talep"tir.
- Talep değişince ana sayfadaki sayılar, ana sayfaya dönülünce kendiliğinden yenilenir (2026-12-27, `dashboard.md`).
<!-- /ortak -->

## 1. Rol ve bağlam

Talep modülünün ilk katmanını yazıyorsun. `enums.dart` ve `PageResult` cihaz modülünden hazırdır.

### Akış

- **Önce:** `LabeledEnum`, `PageResult`, `permissions.dart`.
- **Üretir:** talep modelleri, istek gövdesi ve filtreler.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Talebin durumu, önceliği ve sahibi tek biçimde okunsun; filtreler istek parametresine tek yerde çevrilsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/tickets.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `TicketItem` = `support_tickets` ve adları; `TicketComment` = `ticket_comments`; `TicketHistoryItem` = `ticket_status_history`.
- Açanın ve atananın numarası **çalışan** numarasıdır, kullanıcı numarası değildir.

### API

- `GET /tickets` satırı `TicketItem`, `GET /tickets/{id}` `TicketDetail`, `GET /tickets/workload` satırı `StaffWorkload` olur. `TicketInput` `POST /tickets` gövdesini yazar.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.
- `unresolved` filtresinin karşılığı durum değil `open=true` parametresidir.

### Roller ve yetkiler

- `nextTicketStatuses` ve `canDeleteComment` role bağlıdır (`permissions.dart`); `EMPLOYEE` için durum listesi boştur.
- `TicketInput.priority` çalışanda `null`dır ve gövdeye hiç yazılmaz.

### Güvenlik

- `toCacheJson` açıklama, yorum ve çözüm notu yazmaz.

## 5. Adımlar ve onay noktaları

1. Enum'lar: aşağıdaki tablo.
2. `TicketItem`: liste satırı ve `ageText`.
3. `TicketDetail`, `TicketComment`, `TicketHistoryItem`.
4. `StaffWorkload` ve `TicketInput`.
5. `TicketStatusFilter`, `TicketPriorityFilter`, `TicketAssignmentFilter`, `TicketFilters`.

Alan adı veya boş olabilirlik doküman ile backend'de farklıysa **DUR** ve sor.

| Enum | Değer (API) ve ekrandaki adı |
|---|---|
| `TicketStatus` | `OPEN` Açık · `IN_PROGRESS` İşlemde · `WAITING` Beklemede · `RESOLVED` Çözüldü · `CLOSED` Kapalı |
| `TicketPriority` | `LOW` Düşük · `MEDIUM` Orta · `HIGH` Yüksek · `CRITICAL` Kritik |
| `TicketCategory` | `HARDWARE` Donanım · `SOFTWARE` Yazılım · `NETWORK` Ağ · `OTHER` Diğer |
| `TicketType` | `INCIDENT` Arıza / sorun · `REQUEST` İstek |

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "Az önce açıldı" · "{…} ${isDays ? " · "} açık" · "sonuçlandı" · "1 saatten kısa sürede {…}" · "Talep açıldı" · "açık, işlemde ve beklemede" · "kritik ve yüksek"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `TicketItem` | Liste satırı ve detayın üst bilgisi: `GET /tickets` (FR-28). Üyeler: `TicketItem({id, title, type, category, priority, status, requesterId, requesterName, requesterDepartment, createdAt, updatedAt, ageHours, assigneeId, assigneeName, assetId, assetTag, resolvedAt})`, `id`, `title`, `type`, `category`, `priority`, `status`, `requesterName`, `requesterDepartment`, `assigneeName`, `assetId`, `assetTag`, `createdAt`, `updatedAt`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. <br>`requesterId`: Talebi açan çalışan. <br>`assigneeId`: Talebin atandığı BT personelinin çalışan numarası. <br>`resolvedAt`: Çözülme zamanı; çözülmeden kapatıldıysa kapanma zamanı. <br>`ageHours`: Açılıştan çözüme, çözülmediyse şimdiye kadar geçen saat. <br>`ageText`: "3 gündür açık", "5 saatte çözüldü". Kapalı talep çözülmeden de kapatılmış olabilir. |
| `TicketComment` | Yorum (FR-32). Düzenlenmez, yalnızca eklenir veya silinir. Üyeler: `TicketComment({id, authorId, authorName, body, createdAt, authorRole})`, `id`, `authorName`, `body`, `createdAt`. <br>`authorId`: Yazanın **çalışan** numarası; kullanıcı numarası değildir (iş kuralı 10). <br>`authorRole`: Yazanın hesabı yoksa boştur. |
| `TicketHistoryItem` | Durum geçmişinin bir satırı; veritabanı yazar (FR-31). Üyeler: `TicketHistoryItem({newStatus, changedByName, changedAt, oldStatus})`, `newStatus`, `changedByName`, `changedAt`, `title`. <br>`oldStatus`: İlk kayıtta boştur: talep açıldı. |
| `TicketDetail` | Talep detayı: `GET /tickets/{id}`; bütün işlemler de bunu döner (FR-31). Üyeler: `TicketDetail({ticket, comments, history, description, resolutionNote, resolutionMinutes})`, `ticket`, `description`, `resolutionMinutes`. <br>`resolutionNote`: Çözüm notu; kapanınca backend kapanış notunu sonuna ekler (iş kuralı 3). <br>`comments`: Eskiden yeniye. <br>`history`: Eskiden yeniye. |
| `StaffWorkload` | Atanabilecek BT personeli ve iş yükü, en az yüklü önce (FR-35). Üyeler: `StaffWorkload({employeeId, name, activeTickets, urgentTickets, openMaintenance})`, `employeeId`, `name`, `urgentTickets`. <br>`activeTickets`: Yalnızca işlemde ve beklemede olanlar; atanmış ama başlanmamış talep sayılmaz. <br>`openMaintenance`: Devam eden ve bekleyen bakımlar; planlanmış olan sayılmaz (`v_it_staff_workload`). |
| `TicketInput` | Yeni talep formunun gönderdiği alanlar (FR-30). Üyeler: `TicketInput({title, type, category, description, priority, assetId})`, `title`, `description`, `type`, `category`, `assetId`, `toJson()`. <br>`priority`: EMPLOYEE'de null: alan hiç gönderilmez, yoksa backend 403 döner (iş kuralı 11). |
| `TicketStatusFilter` (enum) | Durum filtresi. İlk seçenek ana sayfadaki "Açık talep" sayısının kapsadığı üç durumdur. Üyeler: `unresolved`, `open`, `inProgress`, `waiting`, `resolved`, `closed`, `TicketStatusFilter(label)`, `label`. <br>`scope`: Birden çok durumu kapsayan seçeneğin açıklaması; yalnızca seçim panelinde yazar. <br>`status`: `unresolved` için null: backend'e `open=true` gider. |
| `TicketPriorityFilter` (enum) | Öncelik filtresi. Backend tek öncelik süzer; "Acil" iki listeyi sırayla okur (iş kuralı 9). Üyeler: `urgent`, `critical`, `high`, `medium`, `low`, `TicketPriorityFilter(label, priorities)`, `label`. <br>`scope`: Birden çok önceliği kapsayan seçeneğin açıklaması; yalnızca seçim panelinde yazar. <br>`priorities`: Okunma sırasıyla. |
| `TicketAssignmentFilter` (enum) | Üyeler: `mine`, `unassigned`, `TicketAssignmentFilter(label)`, `label`. |
| `TicketFilters` | Talep listesinin araması ve filtreleri (FR-29). Üyeler: `TicketFilters({query, status, priority, assignment})`, `query`, `status`, `priority`, `assignment`, `isEmpty`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/ticket_test.dart` | 4 | T01 detayın bütün alanları okunur (FR-31) · T01 boş olabilen alanlar boş gelir (FR-31) · T01 eksik zorunlu alan ve bilinmeyen değer hatadır · T06 süre metinleri (FR-28, FR-31) |
| `test/core/ticket_rules_test.dart` | 5 | T03 durum geçişleri: 5 durum × 3 rol (FR-36, AC-10) · T03 yalnızca BT personeline atanır (FR-35) · T03 yorumu yazan veya ADMIN siler, kapalı talepte kimse (FR-33, AC-11) · T03 kapanış notu sınırı birleşimi 1000 karaktere sığdırır (FR-36, R27) · T05 alt rotaların yetkisi (R13) |
| `test/models/enums_test.dart` | 4 | backend rol değerleri enum'a çevrilir · her rolün Türkçe adı ve backend değeri var · bilinmeyen rol sessizce kabul edilmez · hesap durumları çevrilir, bilinmeyen değer hata verir |

## 8. Öz denetim listesi

- [ ] Yazanın numarası çalışan numarası olarak mı karşılaştırılıyor?
- [ ] Çalışanın gövdesinde `priority` var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| `authorId` kullanıcı numarası sanılır | Testte iki numara farklı seçilir |
| Yeni enum değeri gelir | Okuma hata verir, sessizce yanlış gösterilmez |

## 10. Sonuç ve sapmalar

- Adım 9, Parça 1'de yazıldı. `openMaintenance` Adım 12'de bakım sorumlusu seçimi için eklendi.
