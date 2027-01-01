# Prompt: Ekran 12 · Talep detayı ve yorumlar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/tickets/:id`, `TicketDetailScreen`; yorumlar, durum geçmişi, yönetim panelleri |
| Roller | `ADMIN`, `IT_STAFF`: bütün talepler ve işlemler · `EMPLOYEE`: kendi talebi, yalnızca yorum |
| Gereksinimler | FR-31 - FR-36 · AC-07, AC-10, AC-11 · NFR-03, NFR-08, NFR-10 · R03, R13, R14 |
| Dokümanlar | [`docs/modules/tickets.md`](../../modules/tickets.md) |
| Dosyalar | `lib/screens/tickets/ticket_detail_screen.dart`, `lib/screens/tickets/widgets/ticket_sections.dart`, `lib/screens/tickets/widgets/ticket_comments.dart`, `lib/screens/tickets/widgets/ticket_action_bar.dart`, `lib/screens/tickets/widgets/ticket_assign_sheet.dart`, `lib/screens/tickets/widgets/ticket_note_sheet.dart`, `lib/screens/tickets/widgets/ticket_errors.dart` |
| Commit'ler | `3caa9cc`, `49c2281`, `34338bc`, `8e15d1f` |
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

<!-- ortak: docs/modules/tickets.md#12. Talep detayı -->
### 12. Talep detayı (`/tickets/:id`)

| Bölüm | İçerik | Kim görür? |
|---|---|---|
| Başlık (`GradientHeader`) | Kategori ikonu, başlık, "#{numara} · {kategori} · {tür}", durum ve öncelik etiketi | Hepsi |
| Açıklama | Metnin tamamı; yoksa "Açıklama yazılmamış" | Hepsi |
| Çözüm | Çözüm ve kapanış notu, "Çözüm süresi: 2 gün 3 saat". Yalnızca Çözüldü ve Kapalı'da | Hepsi |
| Bilgiler | Açan ve birimi, atanan ("Henüz atanmadı"), açılış zamanı, cihaz etiketi | Hepsi. Cihaza dokununca detayı açılır; `EMPLOYEE`'de yalnızca yazıdır (cihaz artık onda olmayabilir) |
| Yorumlar ({n}) | Eskiden yeniye; avatar, ad, rol, zaman, metin. Altında yazma alanı | Hepsi |
| Durum geçmişi (`AppTimeline`) | Aşağıda | Hepsi |

**İşlem çubuğu** (`ActionBar`): solda çerçeveli "İşlemler", sağda dolu birincil düğme. `EMPLOYEE`'de çubuk yoktur, yorum alanı yeterlidir.

| Durum | Birincil düğme | "İşlemler" panelinde |
|---|---|---|
| Açık | `IT_STAFF`: "İşleme al". `ADMIN`: atanan varsa "İşleme al", yoksa "Ata" | Ata / atananı değiştir, atamayı kaldır (atanan varsa), öncelik, kategori, tür, kapat |
| İşlemde | "Çöz" | Beklemeye al, atananı değiştir, öncelik, kategori, tür, kapat |
| Beklemede | "Devam et" | Atananı değiştir, öncelik, kategori, tür, kapat |
| Çözüldü | "Kapat" | Öncelik, kategori, tür |
| Kapalı | Yok; yerinde "Kapalı talep değiştirilemez" | Yok |

**Açıklama panelleri.** "Çöz" ve "Kapat" açıklama yazılan bir panel açar; boşken gönderilmez.

| Panel | Uyarı metni | Düğme |
|---|---|---|
| Çöz | "Çözülen talep yeniden işleme alınamaz, yalnızca kapatılabilir." | "Talebi çöz" |
| Kapat | "Kapatılan talep yeniden açılamaz, yorum da yazılamaz." | "Talebi kapat" (hata renginde) |

Panel, uyarısı ve ayrı düğmesiyle onay yerine geçer; üstüne ikinci bir onay kutusu açılmaz.

**Atama paneli:** `GET /tickets/workload` listesi; ad, "{n} işlemdeki talep", varsa "{n} acil". Sıra backend'indir: en az yüklü üstte ve
"En uygun" etiketiyle. Şimdiki atanan işaretlidir. Yüklenirken iskelet; hata olursa mesaj ve "Tekrar dene"; boşsa "Atanabilecek BT personeli yok".

**Yorumlar:** kendi yorumunun (veya `ADMIN` ise herkesinkinin) sağında çöp kutusu vardır. Onay: "Yorum silinsin mi?", "Bu işlem geri
alınamaz.", "Vazgeç" / "Sil". Kapalı talepte yazma alanı ve çöp kutuları yoktur; "Kapalı talebe yorum yazılamaz" yazar. Hiç yorum yoksa
"Henüz yorum yok".

**Durum geçmişi** (karar 2026-12-26, FR-31)

| Konu | Kural |
|---|---|
| Kaynak | Detay cevabındaki `history`. Ayrı istek yoktur |
| İlk kayıt | `oldStatus` boştur, "Talep açıldı" yazılır |
| Diğer kayıtlar | "Açık → İşlemde" gibi Türkçe adlar, yapan kişi ve zaman; nokta yeni durumun tonundadır |
| Sıra | Backend en eskiden yeniye döner; ekranda **en yeni üstte** |
| Kapsam | Yalnızca durum değişiklikleri. Atama ve öncelik değişikliği bu tabloya yazılmaz, bölüm bunları gösterdiğini söylemez |

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonDetail`; ikon kutusu listeden Hero ile gelir |
| Error | Mesaj ve "Tekrar dene". 403 ve 404'te "Geri dön" |
| Empty | Kayıt ya vardır ya 404'tür; boş bölümler yukarıdaki metinleri gösterir |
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

`TicketDetailProvider` detayı, yorumu ve işlemleri yürütür. Bu dosya, talebin yaşam döngüsünün göründüğü ekranı ve üç paneli tanımlar.

### Akış

- **Önce:** talep listesi, `TicketDetailProvider`, `nextTicketStatuses`, `canDeleteComment`.
- **Üretir:** `/tickets/:id`.
- **Sonra:** bağlı cihazın detayı, yönetimde "Bakım planla" ile `/maintenance/new?assetId=…&ticketId=…`. Ekran bildirimden, genel aramadan ve yeni talep formundan da açılır.

## 2. Amaç

Talebin bütün hikâyesi tek ekranda okunsun; yetkili kişi bir sonraki adımı tek düğmeyle atsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/tickets.md` | "12. Talep detayı", "Etiketler", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- Detay tek cevapta gelir: `support_tickets`, `ticket_comments`, `ticket_status_history`.
- Durum değişince geçmiş satırını ve bildirimi veritabanı yazar. Yorum silinince satır gerçekten kalkar, metni denetim kaydında kalır.

### API

- `GET /tickets/{id}`; işlemler `PATCH /tickets/{id}`, `…/assign`, `…/status`, `POST …/comments`, `DELETE …/comments/{commentId}`.
- Atama paneli açılınca `GET /tickets/workload`; `EMPLOYEE`'de bu istek hiç gitmez.
- Durum gövdesi `{"status": "RESOLVED", "note": "Ekran kablosu değişti"}`; atamayı kaldırma `{"assigneeId": null}`.

## 4. Kısıtlar

- Talep silme düğmesi yazılmaz; karşılığı kapatmadır.
- Durum değişikliğinde "Geri al" yoktur: geçmiş satırı ve bildirim kalıcıdır.
- Açıklama boşken çözme ve kapatma isteği gitmez.
- Ekranda `role == …` yazılmaz.

### Roller ve yetkiler

| İşlem | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Detayı görme | Bütün talepler | Bütün talepler | Kendi; başkasınınki 403 |
| Yorum yazma | Var | Var | Kendi talebine |
| Yorum silme | Herkesinki | Kendi yorumu | Kendi yorumu |
| İşleme alma | Önce atama ister | Atanmamışsa kendisine atanır | Yok |
| Atama, sınıflandırma, durum | Var | Var | Yok, çubuk hiç çizilmez |
| Cihaz bağlantısı | Dokunulur | Dokunulur | Yalnızca yazı |

### Güvenlik

- Yorumu yazan, kullanıcı numarasıyla değil **çalışan** numarasıyla karşılaştırılır (`authorId` ve `employeeId`).
- Çalışan başkasının talep numarasını adrese yazarsa backend 403 döner; ekran hata görünümü ve "Geri dön" gösterir.
- Atama hatasındaki backend metni ham rol adı içerdiği için mobil kendi cümlesini yazar (`ticket_errors.dart`).

## 5. Adımlar ve onay noktaları

1. Başlık (`GradientHeader`) ve bölümler (`ticket_sections.dart`): açıklama, çözüm, bilgiler.
2. Yorumlar: liste, yazma alanı, onaylı silme.
3. Durum geçmişi (`AppTimeline`), en yeni üstte.
4. İşlem çubuğu (`ActionBar`) ve "İşlemler" paneli; birincil düğme duruma ve role göre seçilir.
5. Atama paneli ve açıklama panelleri; kapanış notunun sınırı `min(900, 1000 − çözüm notu − 17)`.
6. 409'da diyalog, ardından detayın yenilenmesi; başkası işleme aldıysa adını yazan mesaj.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "12. Talep detayı" bölümündedir.
- Kapalı talepte yazma alanı, çöp kutuları ve işlem düğmeleri yoktur; nedeni yazar.
- Panel klavyeyle birlikte yukarı kayar; yorum gönderilirken alan kilitlenir, hata olursa metin kalır.
- Tablette bölümler iki sütun olur. Erişilebilirlik: geçmiş satırı durum, kişi ve zamanı birlikte okur.

**Kodda geçen diğer metinler** ({…}: değişken): "Talep #{…}" · "Sonuçlanma süresi" · "Açılış" · "${ticket.assetTag ?? " · "} cihazını aç" · "Yorum silindi" · "Yorumu sil" · "Yorumu gönder" · "Atamayı kaldır" · "Önceliği değiştir" · "Kategoriyi değiştir" · "Türü değiştir" · "Talebi ata" · "Bu kişiye artık atama yapılamıyor. Liste yenilendi." · "{…} işlemdeki talep${person.urgentTickets > 0 ? " · "Şu an atanan" · "Gönderiliyor..."

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `TicketDetailScreen` | Ekran 12: Talep detayı, yorumlar ve durum geçmişi (FR-31 - FR-36). Üyeler: `TicketDetailScreen({ticketId, category})`, `ticketId`. <br>`category`: Listeden gelen kategori: ikon kutusu detay yüklenmeden yerine uçar. |
| `TicketSections` | Talep detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05). Üyeler: `TicketSections({detail, user})`, `detail`, `user`. |
| `TicketComments` | Yorumlar, yazma alanı ve silme (FR-32, FR-33). Kapalı talepte yalnızca okunur. Üyeler: `TicketComments({detail, user})`, `detail`, `user`. |
| `TicketActionBar` | Üyeler: `TicketActionBar({detail, user})`, `detail`, `user`, `Function(repo, value)`. |
| `showTicketAssignSheet(context, {currentId, loadStaff, assign})` | Atanabilecek BT personeli, iş yüküyle; en az yüklü üstte (FR-35). Vazgeçilirse null döner. |
| `TicketNoteTexts` | Panelin metinleri; çözme ve kapatma aynı paneli kullanır. Üyeler: `TicketNoteTexts({title, warning, label, emptyError, button, isDestructive})`, `title`, `label`, `emptyError`, `button`, `isDestructive`. <br>`warning`: Geri alınamayan sonucu söyler; panel onay yerine geçer (NFR-08). |
| `SheetResult` | Kapanan panelin sonucu. `error` doluysa işlem yapılamadı ve talep yenilenmeli. Üyeler: `error`. |
| `showTicketNoteSheet(context, {texts, maxLength, submit})` | Açıklama yazılıp `submit` ile gönderilen panel (FR-36). Vazgeçilirse null döner. Ağ hatasında açık kalır, yazılan kaybolmaz. |
| `showTicketError(context, error)` | Talep işleminin hatası (docs/modules/tickets.md "Sunucudan gelen hatalar"). Talep bu sırada değişmiş ya da istek sunucuya ulaşmış olabilir; bu yüzden hep yenilenir. |

**Ayrıntı adları.** İşlem çubuğunun değerleri: `start` "İşleme al", `resume` "Devam et", `hold` "Beklemeye al", `resolve` "Çöz", `assign` "Ata", `reassign` "Atananı değiştir", `unassign` "Atamayı kaldır", `priority`, `category`, `type`, `close` "Kapat"; her birinin `label` ve `icon` alanı vardır. Yorumda silme `canDelete` ise görünür ve `onDelete` çağırır.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/tickets/ticket_detail_screen_test.dart` | 15 | …: bütün bölümler; cihaz bağlantısı yalnızca yetkiliye · "Cihaz" satırı diğerleriyle aynı aralıkta, dokunma alanı 48 dp (NFR-10) · çözüm, süresi ve en yeni üstte durum geçmişi (K4) · yükleniyor, ağ hatası ve "Tekrar dene" (NFR-01) · başkasının talebi 403, olmayan talep 404: "Geri dön" listeye götürür (AC-07, R14) · listeden açılır: ikon kutusu yükleme sırasında da hedefte, geri listeye döner (R06, K15) · boş gönderilmez; yazılan görünür ve alan temizlenir · ağ hatasında metin kalır, talep yenilenir (K11) · gönderirken ikinci dokunuş istek göndermez · talep bu sırada kapanmışsa diyalog çıkar, alan kalkar · çalışan ve BT yalnızca kendi yorumunda, ADMIN hepsinde çöp kutusu görür · "Vazgeç" istek göndermez, onay siler ve talebi yeniler (NFR-08) · başkası silmişse 404: mesaj ve güncel yorumlar · T16 detay …×…, %130 yazı: … sütun, taşma yok (NFR-05) · T16 klavye açılınca yorum alanı görünür kalır (NFR-05) |
| `test/screens/tickets/ticket_actions_test.dart` | 15 | …, …, … · kapalı talepte işlem yok, nedeni yazar; EMPLOYEE çubuğu hiç görmez (R14) · işleme alma ve beklemeye alma açıklama istemez · başkası işleme almışsa "Kaydedildi" değil kişi yazar (K11) · başkasına atanmış talebi işleme almak yarış sayılmaz · çözme: uyarı görünür, açıklamasız gönderilmez (AC-10, NFR-08) · kapatma: sınır çözüm notundan kalan yere göre (K8) · ağ hatasında panel açık kalır, yazılan kaybolmaz (K11) · 409: panel kapanır, mesaj diyalogda, talep yenilenir · iş yükü görünür, en az yüklü önerilir, seçilen atanır · şimdiki atanan işaretlidir, yeniden seçilince istek gitmez; atama kaldırılır · kişi artık aktif değilse ham rol adı değil Türkçe açıklama çıkar, liste yenilenir · personel yoksa ve liste gelmezse (NFR-01) · öncelik, kategori ve tür: yalnızca değişen alan gider · T16 paneller …×…, %130 yazı, klavye açık: taşma yok (NFR-05) |
| `test/core/ticket_rules_test.dart` | 5 | T03 durum geçişleri: 5 durum × 3 rol (FR-36, AC-10) · T03 yalnızca BT personeline atanır (FR-35) · T03 yorumu yazan veya ADMIN siler, kapalı talepte kimse (FR-33, AC-11) · T03 kapanış notu sınırı birleşimi 1000 karaktere sığdırır (FR-36, R27) · T05 alt rotaların yetkisi (R13) |

- Golden: `talep-detayi-*.png`. Backend: `TicketIntegrationTest`.
- Emülatör: E1 - E5; talep #309 ve #310 baştan sona yürütüldü.

## 8. Öz denetim listesi

- [ ] Çözme ve kapatma, açıklama boşken istek gönderiyor mu? (Beklenen: hayır)
- [ ] Yorum silme onaysız istek gönderiyor mu? (Beklenen: hayır)
- [ ] `EMPLOYEE`'de `workload` çağrılıyor mu? (Beklenen: hayır)
- [ ] Uzun çözüm notundan sonra kapanış notu kesiliyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Başkası işleme almışsa backend 200 döner | Dönen atanan kontrol edilir |
| Birleşik not 1000 karakterde kesilir | Sınır kalan yere göre konur |
| Panel kapanınca klavye açılır | Ortak `showAppSheet` içinde düzeltildi |

## 10. Sonuç ve sapmalar

- Emülatörde üç rolle denendi; talep #310'da yönetici BT personelinin yorumunu sildi (E4).
- Bir panel kapanınca klavyenin kendiliğinden açılması burada bulundu, önce testi yazıldı.
- Adım 12'de yönetim için "Bakım" bölümü eklendi; "İşlemler" panelinin testi değişmeden kaldı.
- **Denenmeyen:** internetsiz yorum ve iki kişinin aynı anda işlemi yalnızca testlidir.
