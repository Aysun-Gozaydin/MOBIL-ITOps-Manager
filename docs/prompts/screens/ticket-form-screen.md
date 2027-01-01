# Prompt: Ekran 13 · Yeni talep

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/tickets/new`, `TicketFormScreen`; `?assetId=` ile cihaz seçili açılır |
| Roller | Üç rol; öncelik alanı `EMPLOYEE`'de yoktur |
| Gereksinimler | FR-30, FR-74 · NFR-03, NFR-04, NFR-05 · R03, R07, R13 |
| Dokümanlar | [`docs/modules/tickets.md`](../../modules/tickets.md) |
| Dosyalar | `lib/screens/tickets/ticket_form_screen.dart`, `lib/screens/tickets/widgets/ticket_form_fields.dart`, `lib/widgets/asset_picker_sheet.dart`, `lib/widgets/search_picker.dart`, `lib/widgets/choice_field.dart` |
| Commit'ler | `426cc3b`, `d86c045`, `fc7b602`, `0e866ba` |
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

<!-- ortak: docs/modules/tickets.md#13. Yeni talep -->
### 13. Yeni talep (`/tickets/new`)

| Bölüm | Alanlar |
|---|---|
| Sorun | Tür (iki seçenek, hazır: Arıza / sorun), başlık, açıklama |
| Sınıflandırma | Kategori (dört ikonlu seçenek, hazır: Diğer); öncelik (`ADMIN`, `IT_STAFF`; hazır: Orta). `EMPLOYEE`'de öncelik yerine "Önceliği BT ekibi belirler" yazar |
| Cihaz | İsteğe bağlı; panelden seçilir, çarpıyla kaldırılır |

- **Cihaz paneli:** `EMPLOYEE` için `/assets/my`; hiç cihazı yoksa "Üzerinize zimmetli cihaz yok". `ADMIN` ve `IT_STAFF` için arama kutusu ve
  `/assets?q=` sonuçları.
- **Cihaz detayından gelince** (`EMPLOYEE`, "Sorun bildir", `/tickets/new?assetId=…`) o cihaz seçili gelir. Yüklenemezse alan boş kalır, form
  yine açılır.
- Kaydedince formun yerine yeni talebin detayı açılır, "Talebiniz oluşturuldu: #{numara}" görünür. Geri tuşu geldiği ekrana döner.
- Değişiklik varken geri basılırsa "Değişiklikler kaybolacak" onayı istenir.

| Durum | Görünüm |
|---|---|
| Loading | Form hemen açılır; yalnızca cihaz paneli yüklenir. Gönderirken yalnızca düğme kilitli |
| Error | Alan hatası alanın altında; diğerleri "Hata yönetimi"nde. Girilenler korunur |
| Empty | Yalnızca cihaz panelinde (yukarıda) |
<!-- /ortak -->

<!-- ortak: docs/modules/tickets.md#Etiketler -->
### Etiketler

| Durum | Ton ve ikon | Öncelik | Ton ve ikon |
|---|---|---|---|
| Açık | Indigo, `inbox` | Düşük | Gri, `keyboard_arrow_down` |
| İşlemde | Indigo, `autorenew` | Orta | Indigo, `drag_handle` |
| Beklemede | Turuncu, `hourglass_top` | Yüksek | Turuncu, `keyboard_arrow_up` |
| Çözüldü | Yeşil, `check_circle` | Kritik | Kırmızı, `keyboard_double_arrow_up` |
| Kapalı | Gri, `do_not_disturb_on` | | |

Durum `StatusChip`, öncelik yeni `PriorityChip` ile gösterilir. Aynı tondaki iki etiket ikon ve yazıyla ayrılır (NFR-10); durum geçmişi aynı ikonları kullanır. Kategori ikonları:
Donanım `computer`, Yazılım `terminal`, Ağ `router`, Diğer `help`.
<!-- /ortak -->

<!-- ortak: docs/modules/tickets.md#Yerleşim -->
### Yerleşim

| Ekran | 600 dp altı | 600 dp ve üstü |
|---|---|---|
| Liste | Alt menü, tek sütun | Yan ray; tek sütun, en fazla 720 dp |
| Detay | Bölümler alt alta: açıklama, çözüm, bilgiler, yorumlar, geçmiş | İki sütun: solda açıklama, çözüm, yorumlar; sağda bilgiler, geçmiş |
| Form ve paneller | Tam genişlik | En fazla 560 dp, ortada |

360 dp'de, yatayda ve %130 yazıda taşma olmaz. Klavye açılınca yorum alanı görünür kalır.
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

<!-- ortak: docs/modules/tickets.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Liste | `ticketList` | ✔ | ✔ | Kendi |
| **R** Detay | `ticketView` | ✔ | ✔ | Kendi; başkasınınki 403 |
| **C** Talep açma | `ticketCreate` | ✔ | ✔ | ✔ |
| **C** Öncelik seçerek açma | `ticketChoosePriority` | ✔ | ✔ | ✖ 403 |
| **C** Yorum yazma | `commentCreate` | ✔ | ✔ | Kendi talebine |
| **D** Yorum silme | `commentDelete` | ✔ herkesinki | Kendi yorumu | Kendi yorumu |
| **U** Öncelik, kategori, tür | `ticketUpdate` | ✔ | ✔ | ✖ 403 |
| **U** Atama | `ticketAssign` | ✔ | ✔ | ✖ 403 |
| **U** Durum | `ticketChangeStatus` | ✔ | ✔ | ✖ 403 |
| **D** Talep silme | yok | ✖ | ✖ | ✖ |

İşlemlerin hepsi `permissions.dart`'ta hazırdır. Eklenecek yardımcılar: `canDeleteComment(user, comment, status)`,
`nextTicketStatuses(role, status)`, `canBeAssignedTickets(role)`. Yetki üç yerde uygulanır:

1. **Ekran:** düğme ve filtre `can()` ve bu yardımcılarla gösterilir.
2. **Rota:** `/tickets/new` `ticketCreate`, `/tickets/:id` `ticketView` ister (R13).
3. **Backend:** `SecurityConfig` bütün `PATCH` ve `workload` isteklerini `EMPLOYEE`'ye kapatır; "kendi" kuralını `TicketService` uygular. Sekiz satır
   `PermissionMatrixIntegrationTest`'te üç rolle, `workload` ve "kendi" kuralları `TicketIntegrationTest`'te deneniyor.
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

Sorunun sisteme girdiği ilk yer burasıdır. Form `FormSubmitProvider` ile gönderilir; cihaz seçme paneli bakım ve zimmet formlarıyla ortaktır.

### Akış

- **Önce:** `TicketRepository.createTicket`, `AssetRepository`, `FormSubmitProvider`.
- **Üretir:** `/tickets/new`; rota `/tickets/:id`'den önce tanımlanır.
- **Sonra:** kaydedince formun yerine yeni talebin detayı açılır. Girişleri: talep listesi, ana sayfadaki "Talep aç", çalışanın cihaz detayındaki "Sorun bildir".

## 2. Amaç

Kullanıcı sorununu bir dakikadan kısa sürede, doğru cihaza bağlı olarak bildirsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/tickets.md` | "13. Yeni talep", "Etiketler", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- Yazılan tablo `support_tickets`; ilk `ticket_status_history` satırını tetikleyici ekler.
- `requester_id` formdan değil token'dan gelir. Yeni talebin durumu her zaman `OPEN`'dır.

### API

- `POST /tickets` → 201 ve detay. Cihaz seçimi: `EMPLOYEE` `GET /assets/my`, diğerleri `GET /assets?q=`.
- `EMPLOYEE` gövdesinde `priority` anahtarı **hiç bulunmaz**; gönderilse 403 döner.

## 4. Kısıtlar

- Öncelik, çalışana kapalı bir alan olarak bile gösterilmez; yerine neden yazılır.
- Taslak saklanmaz (FR-64 kapsam dışı); yarım formdan çıkarken onay istenir.

### Roller ve yetkiler

| Öğe | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Talep açma (`ticketCreate`) | Var | Var |
| Öncelik (`ticketChoosePriority`) | Seçer, hazır: Orta | "Önceliği BT ekibi belirler." |
| Bağlanacak cihaz | Bütün cihazlardan arar | Yalnızca kendi cihazları |

### Güvenlik

- Çalışan başkasının cihazını bağlamaya çalışırsa backend 403 döner: "Talebe yalnızca size zimmetli bir cihazı bağlayabilirsiniz".
- Ağ hatasında talep kaydedilmiş olabilir; kullanıcı listeyi kontrol etmesi için uyarılır.

## 5. Adımlar ve onay noktaları

1. Tür, başlık ve açıklama (`FormCard`).
2. Kategori seçimi ve yetkiye bağlı öncelik (`ChoiceField`).
3. Cihaz paneli (`showAssetPicker`, `SearchPicker`) ve seçimi kaldırma.
4. Doğrulama (`validateForm`): ilk hatalı alana kaydırır.
5. Gönderme, ağ hatası uyarısı, çıkış onayı (`UnsavedChangesScope`).

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "13. Yeni talep" bölümündedir.
- **Doğrulama:** "Başlık zorunludur", "Başlık en fazla 200 karakter", "Açıklama en fazla 5000 karakter"; hata alanın altında çıkar.
- Gönderirken yalnızca düğme kilitlenir; çift dokunma tek istek gönderir. Form tablette en fazla 560 dp'dir.
- Erişilebilirlik: seçili kategori "seçili" diye okunur.

**Kodda geçen diğer metinler** ({…}: değişken): "Göndermeden çıkarsanız yazdıklarınız silinir." · "Başlık *" · "Ne zaman başladı, ne denediniz?" · "Talebi gönder" · "Cihaz seç (isteğe bağlı)" · "Cihazı kaldır" · "Cihaz ara…" · "Etiket, marka, model, seri no veya sahibi" · "Aramanızla eşleşen cihaz yok" · "Müsait cihaz seç" · "Etiket, marka, model veya seri no" · "Müsait cihaz yok" · "Aramanızla eşleşen müsait cihaz yok" · "Ortak kullanımda, zimmetlenemez"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `TicketFormScreen` | Ekran 13: Yeni talep (FR-30). Üyeler: `TicketFormScreen({assetId})`. <br>`assetId`: Cihaz detayındaki "Sorun bildir" ile gelindiyse o cihaz seçili açılır. |
| `TicketAssetField` | Talebin bağlı olduğu cihaz: seçilmemişse düğme, seçilmişse adı ve kaldırma düğmesi (FR-30). Üyeler: `TicketAssetField({label, onPick, onRemove})`, `onPick`, `onRemove`. <br>`label`: Seçilen cihazın adı ve etiketi. |
| `TicketChoices` | Başlığı olan tek seçimlik seçenekler: kategori ve öncelik. Üyeler: `TicketChoices({title, options, selected, onSelected, iconOf})`, `title`, `options`, `selected`, `onSelected`, `iconOf`. |
| `showAssetPicker(context, {repository, inAllAssets, disabledReasonOf})` | Talebe veya bakıma bağlanacak cihazı seçtirir (FR-30, FR-38). `inAllAssets` false ise yalnızca kullanıcının kendi cihazları listelenir; çalışanda bütün cihazların ucu hiç çağrılmaz. |
| `showAvailableAssetPicker(context, {repository})` | Zimmetlenecek cihazı seçtirir (FR-24): yalnızca müsait cihazlar. Backend ortak kullanımdakileri ayıramadığı için onlar pasif görünür. |
| `SearchPicker` | Panelden kayıt seçme: arama çubuğu, iskelet, hata ve "Tekrar dene", boş mesaj, satırlar. Üyeler: `SearchPicker({load, rowOf, emptyText, searchHint, searchHelper, matches})`, `rowOf`, `emptyText`, `searchHelper`. <br>`load`: `matches` yoksa her aramada yazılan metinle, varsa bir kez boş metinle çağrılır. <br>`searchHint`: Verilmezse arama çubuğu gösterilmez. <br>`matches`: Aramanın telefonda yapıldığı listede satırın aranan metne uyup uymadığı. |
| `ChoiceField` | Zorunlu tek seçim, çiplerle: cihazın fiziksel durumu, bakım türü. Boş gelirse kullanıcı seçer. Üyeler: `ChoiceField({label, options, value, emptyError, onChanged, serverError})`, `label`, `options`, `value`, `emptyError`, `onChanged`, `serverError`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/tickets/ticket_form_screen_test.dart` | 13 | T14 EMPLOYEE: öncelik yok ve istekte de gitmez; açılınca detay gelir (FR-30, K3) · T14 yetkili: tür, öncelik ve aranan cihazla açar (FR-30) · T14 çalışan yalnızca kendi cihazından seçer, kaldırabilir; cihazı yoksa söylenir (FR-30) · T14 cihaz paneli kapanınca klavye geri açılmaz (E1) · T10 detayda panel kapanınca klavye yorum alanına dönmez (E2) · T14 seçili kategoride onay işareti ikonun üstüne binmez (E1) · T14 cihaz listesi gelmezse panelde yeniden denenir (NFR-01) · T14 cihaz bağlantısı bozuksa form yine açılır · T14 alan kuralları alanın altında, istek gitmez (NFR-03) · T14 sunucunun alan hatası alanda görünür; ağ hatasında çift kayıt uyarısı çıkar, girilenler kalır (K11) · T14 çift dokunma tek talep açar · T14 yazılanlar varken çıkış onay ister; boş form sorusuz kapanır (NFR-08) · T16 form …×…, %130 yazı: taşma yok (NFR-05) |
| `test/repositories/ticket_repository_test.dart` | 8 | T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider (FR-28, FR-29) · T02 talep açma: öncelik yalnızca verilirse gövdededir (FR-30) · T02 sınıflandırma yalnızca değişen alanı gönderir (FR-34) · T02 atama; kaldırmada null açıkça gider (FR-35) · T02 durum ve not (FR-36) · T02 detay ve iş yükü (FR-31, FR-35) · T02 yorum yazma ve silme listeyi yenilemez (FR-32, FR-33) · T02 okunamayan cevap server hatası olur, liste yine yenilenir (NFR-04) |

- Uçtan uca: `integration_test/scenario_test.dart` (AC-15) talebi çalışan olarak bu ekrandan açar.
- Emülatör: E1, E3, E4, E7.

## 8. Öz denetim listesi

- [ ] `EMPLOYEE` isteğinde `priority` anahtarı var mı? (Beklenen: hayır)
- [ ] Cihaz yüklenemezse form yine açılıyor mu?
- [ ] Çift dokunmada iki talep açılıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Cevabı gelmeyen istek kaydedilmiş olabilir | Uyarı metni; düğme kilidi |
| "new" talep numarası sanılır | Rota önce tanımlanır, `:id` yalnızca rakam kabul eder |
| Ortak panel değişince form bozulur | Panel taşınırken form testleri değişmeden geçti (`fc7b602`) |

## 10. Sonuç ve sapmalar

- Emülatörde talep #309 ve #310 bu formdan açıldı; internetsiz gönderimde girilenler korundu (E7).
- Seçili kategorinin onay işareti ikonun üstüne biniyordu; emülatörde bulundu, testi yazılıp düzeltildi.
- AC-15 bulutta bir kez geçti: talep #311.
