# Modül: Destek Talepleri

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-26 · **Adım:** 9 · **Gereksinimler:** FR-28 - FR-36, FR-12 ve FR-74'ün talep kısmı ·
**İsterler:** R03, R05, R06, R07, R08, R13, R14, R17

API alanları ve kurallar `backend/` kaynak kodundan okundu (`TicketController`, `TicketDtos`, `TicketService`,
`TicketQueryRepository`, `SqlPaging`, `SecurityConfig`, `GlobalExceptionHandler`, `DatabaseErrorMapper`, `database/03_views.sql`,
`05_triggers.sql`), `PermissionMatrixIntegrationTest` ve `TicketIntegrationTest` ile karşılaştırıldı. Filtre sayıları 2026-12-26'da canlı
sunucuda yalnızca okuyarak doğrulandı.

## Amaç ve kapsam

Çalışan sorununu bildirir ve ne durumda olduğunu izler. `IT_STAFF` ve `ADMIN` bütün talepleri bulur, atar, önceliklendirir, çözer ve
kapatır. Ekranın adı `EMPLOYEE`'de "Taleplerim"dir.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-28 | Sayfalı talep listesi; `EMPLOYEE` yalnızca kendi talepleri | Z |
| FR-29 | Arama ve filtre | Z |
| FR-30 | Yeni talep formu | Z |
| FR-31 | Detay: açıklama, çözüm, yorumlar, durum geçmişi | Z |
| FR-32, FR-33 | Yorum yazma ve silme | Z |
| FR-34 | Öncelik, kategori ve tür değiştirme | Z |
| FR-35 | Atama, atananı değiştirme, atamayı kaldırma | Z |
| FR-36 | Durum akışı; çözüm ve kapanış açıklaması | Z |
| FR-12 | Ana sayfadaki beş talep kartı gerçek listeyi kendi filtresiyle açar | Z |
| FR-74 | "Talep aç" hızlı işlemi; `EMPLOYEE`'de şerit böylece görünür olur | F |
| Bağlantı | `EMPLOYEE`'nin cihaz detayında "Sorun bildir" düğmesi (`design-system.md` P7) | F |
| FR-69 | Yardım'a talep soruları | F |

**Talep silme yoktur.** Backend'de ucu yoktur, veritabanı da reddeder. Karşılığı kapatmadır; kapatma **geri alınamaz**, bu yüzden açık
onay ister (NFR-08). Duyurudaki gerçek silme isteri (R03) bu modülde **yorum silmeyle** karşılanır (FR-33).

**Bu adımda yapılmayacaklar**

- Bildirimler ekranı (Adım 11). Bu adımdaki işlemler bildirim üretir ama yalnızca menüdeki sayı görünür.
- Form taslağı ve çevrimdışı liste (FR-63, FR-64: Adım 14a), genel arama (FR-71: Adım 13).
- Taleple ilişkili arıza kaydı açma. Bakım planlama bağlantısı Adım 12'de eklenir (`maintenance.md`).
- Dosya eki, yorum düzenleme, sıralama seçimi, belirli bir personele göre filtre. İlk ikisi backend'de yoktur; diğerleri gereksinimlerde yok.
- Listede kaydırma işlemi: durum değiştirmenin çoğu açıklama ister, tek hareketle yapılmaz.

## Veri modelleri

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

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `support_tickets` | Okuma, ekleme, sınıflandırma, atama, durum |
| `ticket_comments` | Okuma, ekleme, **silme** |
| `ticket_status_history` | Okuma; satırları veritabanı kendisi yazar |
| `employees`, `departments`, `users` | Açan, atanan ve yorum yazanın adı, birimi, rolü; atanabilecek personel |
| `assets`, `assignments` | Bağlanan cihaz; `EMPLOYEE`'nin cihazı kendisinin mi? |
| `maintenance_records` | Personelin iş yükü, yalnızca okuma |
| `notifications`, `audit_logs` | Backend yazar: atanana ve talebi açana bildirim; işlem kaydı ve silinen yorumun metni |

## Ekranlar ve davranışları

Bileşenler `design-system.md`'dendir; modül rengi `AppModule.tickets` (mor).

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

### 11. Talep listesi (`/tickets`)

**Satır** (`AppListRow`): solda kategori ikonlu kutu (Hero), başlık (en çok iki satır), altında "#{numara} · {açan}" ve süre,
sağda durum etiketi. Öncelik yalnızca **Yüksek** ve **Kritik** ise durumun altında görünür; hepsi yazılsa acil olan seçilemez.
`EMPLOYEE`'de açan yazılmaz, yerine atanan ("Atanmadı" veya ad) yazar. Süre: "2 saattir açık", "3 gündür açık", "5 saatte çözüldü".

**Arama:** başlık, talep numarası (`12` veya `#12` tam eşleşir), açanın adı ve cihaz etiketi. Yazma 400 ms durunca istek gider; geç gelen
eski cevap yok sayılır.

**Filtreler** (alttan açılan panel, `showAppSheet`; etkin filtre çip olarak görünür ve tek tek kaldırılır)

| Filtre | Seçenekler → istek | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| Durum | Çözülmemiş → `open=true` · beş durum → `status` | ✔ | ✔ | ✔ |
| Öncelik | Acil (yüksek ve kritik) → iş kuralı 9 · dört öncelik → `priority` | ✔ | ✔ | ✖ |
| Atama | Bana atanan → `mine=true` | ✖ (iş kuralı 6) | ✔ | ✖ |
| | Atanmamış → `unassigned=true` | ✔ | ✔ | ✖ |

**Sıra** backend'indir: Açık, İşlemde, Beklemede, sonra diğerleri; içinde kritikten düşüğe; içinde yeniden eskiye. 20'şer kayıt, sona
yaklaşınca sonraki sayfa. Üstte "{n} talep". Sağ altta mor "Talep aç" (`ModuleFab`), üç rolde de vardır.

| Durum | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Loading | İlk yüklemede `SkeletonList`; sonraki sayfada listenin altında gösterge | Aynı |
| Error | Çizim, mesaj, "Tekrar dene"; sonraki sayfa hatası listenin altında | Aynı |
| Empty | "Henüz talep yok". Filtreliyken "Aramanızla eşleşen talep yok" ve "Filtreleri temizle" ("Geri al" ile) | "Henüz talebiniz yok", "Bir sorun yaşarsanız buradan bildirin." ve "Talep aç". Filtreliyken aynı |
| Yenileme | Aşağı çekerek; hata olursa eski liste kalır | Aynı |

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

### Yerleşim

| Ekran | 600 dp altı | 600 dp ve üstü |
|---|---|---|
| Liste | Alt menü, tek sütun | Yan ray; tek sütun, en fazla 720 dp |
| Detay | Bölümler alt alta: açıklama, çözüm, bilgiler, yorumlar, geçmiş | İki sütun: solda açıklama, çözüm, yorumlar; sağda bilgiler, geçmiş |
| Form ve paneller | Tam genişlik | En fazla 560 dp, ortada |

360 dp'de, yatayda ve %130 yazıda taşma olmaz. Klavye açılınca yorum alanı görünür kalır.

## İş kuralları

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

## API uç noktaları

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

## Yetkilendirme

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

## Hata yönetimi ve validasyon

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

## Diğer modüllerle ilişkiler

- **Ana sayfa (Adım 7, 8.5):** kartlar ve "Tümünü gör ›" gerçek listeye bağlanır, "Talep aç" şeride girer. `ComingSoonScreen` bu bölümden kalkar.
- **Cihazlar (Adım 8):** cihaz seçimi hazır uçları kullanır; talep, cihazın yaşam döngüsünde "Talep açıldı" olarak zaten görünür. `EMPLOYEE`
  detayına "Sorun bildir" çubuğu eklenir.
- **Tasarım sistemi:** `AppTimeline`, `AppListRow`, `ActionBar`, `showAppSheet`, `ModuleFab`, iskeletler hazırdır. Yeni ortak parça yalnızca `PriorityChip`.
- **Yardım (FR-69):** dört soru eklenir: "Talebimin durumunu nereden izlerim?" (hepsi), "Çözülen veya kapatılan talep yeniden açılır mı?" (hepsi),
  "Önceliği neden seçemiyorum?" (`EMPLOYEE`), "Talebi neden kendime atayamıyorum?" (`ADMIN`).
- **Bildirimler (Adım 11):** bildirimden `/tickets/:id` açılır. Backend'in bildirim metni ham durum adı içerir ("Talep durumu: OPEN -> IN_PROGRESS");
  Türkçeye çevirme o adımda ele alınır.
- **Bakım ve arıza (Adım 12), genel arama (Adım 13), çevrimdışı liste ve form taslağı (Adım 14a)** bu modülün liste, detay ve formunu kullanır.

## Test senaryoları

**Kabul kriterleri** (`02`'den AC-07, AC-10 ve AC-11 burada denenir)

| No | Kriter | Gereksinim |
|---|---|---|
| K1 | `ADMIN` ve `IT_STAFF` bütün talepleri sayfa sayfa görür; arama ve filtreler birlikte çalışır | FR-28, FR-29 |
| K2 | `EMPLOYEE` yalnızca kendi taleplerini görür; öncelik ve atama filtresi, işlem çubuğu yoktur | FR-28, R14, AC-07 |
| K3 | Üç rol talep açar; `EMPLOYEE` isteğinde öncelik yoktur ve yalnızca kendi cihazını seçer | FR-30 |
| K4 | Detay açıklamayı, çözümü, yorumları ve en yeni üstte durum geçmişini gösterir | FR-31 |
| K5 | Yorum yazılır; silme yalnızca izinli kişide görünür, onay ister; kapalı talepte ikisi de yoktur | FR-32, FR-33, AC-11, NFR-08 |
| K6 | Öncelik, kategori, tür ve atama değişir; atama listesi iş yükünü gösterir | FR-34, FR-35 |
| K7 | Yalnızca geçerli durumlar sunulur; açıklamasız çözme ve kapatma gönderilmez; kapalı talep değişmez | FR-36, AC-10 |
| K8 | Kapanış notu kesilmeden kaydedilir | FR-36, R27 |
| K9 | Beş ana sayfa kartının sayısı, açtığı listenin toplamıyla aynıdır; "Talep aç" üç rolde görünür | FR-12, FR-74 |
| K10 | Dört ekran durumu; 360, 800 dp, yatay ve %130 yazıda taşma yok; öncelik etiketinin kontrastı en az 4,5 | NFR-01, NFR-05, NFR-10, NFR-11 |
| K11 | Başkası işleme aldıysa doğru kişi yazılır; ağ hatasında metin kaybolmaz ve çift kayıt uyarısı çıkar | NFR-04 |

**Otomatik testler** (sahte HTTP cevabı; yalnızca `test/` altında)

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T01 | Birim | Modeller: tam cevap, boş alanlar, eksik zorunlu alan, bilinmeyen enum, `authorRole` boş | K4 |
| T02 | Birim | Repository: dokuz ucun yolu, metodu, parametresi ve gövdesi; boş filtre gönderilmez; atama kaldırmada `null` gider; `EMPLOYEE` gövdesinde `priority` anahtarı yok | K1, K3 |
| T03 | Birim | Kurallar: 5 durum × 3 rol geçişleri; yorum silme (yazan, başkası, `ADMIN`, kapalı); atanabilen rol; kapanış notu sınırı (çözüm notu 0, 82, 83, 84 ve 900 karakter) | K5, K7, K8 |
| T04 | Birim | Liste: sonraki sayfa, tekrar eden kayıt, geç gelen eski cevap; Acil'de kritikten yükseğe geçiş, toplam, ikinci listenin boş veya hatalı olması | K1, K9 |
| T05 | Birim | Rota: `/tickets`, `/tickets/new`, `/tickets/5` × 3 rol; "new" numara sanılmaz | K2 |
| T06 | Birim | Süre metinleri: 0 saat, 23 saat, 24 saat, çözüm süresi | K4 |
| T07 | Ekran | Liste: dört durum, satır içeriği, öncelik yalnızca yüksek ve kritikte, filtre paneli ve çipler, temizleme ve "Geri al", sonraki sayfa hatası | K1, K10 |
| T08 | Ekran | "Taleplerim": filtrede yalnızca durum; `workload` ve cihaz listesi ucu çağrılmaz | K2 |
| T09 | Ekran | Detay: üç rolün bölümleri; 403, 404; boş açıklama; çözüm bölümü; geçmişin sırası ve ilk kaydı | K4 |
| T10 | Ekran | İşlem çubuğu: 5 durum × `ADMIN` / `IT_STAFF`, atanmış ve atanmamış | K7 |
| T11 | Ekran | Çöz ve kapat: boş açıklama gönderilmez, uyarı görünür, 409'da detay yenilenir; iş kuralı 5'teki yarış | K7, K11 |
| T12 | Ekran | Atama: iş yükü, seçme, kaldırma, 400, boş liste, yükleme hatası; öncelik ve kategori değiştirme | K6 |
| T13 | Ekran | Yorum: yazma, boş, ağ hatasında metnin kalması; silmede "Vazgeç" istek göndermez, 404'te yenileme | K5, K11 |
| T14 | Ekran | Form: alan hataları, rolün gördükleri, cihaz seçme ve kaldırma, `assetId` ile açılış, çift dokunma, ağ hatası uyarısı, kaydetmeden çıkma | K3, K11 |
| T15 | Ekran | Ana sayfa: beş kartın filtresi, aynı karta ikinci dokunuş, "Tümünü gör ›", üç rolde "Talep aç"; cihaz detayında "Sorun bildir" | K9 |
| T16 | Ekran | 360, 640 × 360 ve 800 dp, %130 yazı; klavye açıkken yorum alanı; ekran okuyucu etiketleri | K10 |
| T17 | Ekran | Yardım: yeni soruların rolleri | FR-69 |
| G7, G8 | Golden | Talep listesi ve talep detayı; telefon ve tablet, açık ve koyu (8 görüntü) | K10 |

**Emülatörde, bulut backend'iyle** (profile sürümü; girişleri yapay zekâ yapar, parola `~/.itops-env`'den değişken olarak okunur)

| No | Senaryo | Kriter |
|---|---|---|
| E1 | `EMPLOYEE`: ana sayfadan "Talep aç" → **`MOB-TEST Talep 1`**; listede ve detayda görme, yorum yazma, kendi yorumunu silme | K2, K3, K5 |
| E2 | `IT_STAFF`: `MOB-TEST` araması, işleme alma (kendisine atanır), beklemeye alma, devam, yorum, çözme | K1, K7 |
| E3 | `EMPLOYEE`: çözümü ve durum geçmişini görme; işlem çubuğu olmadığını görme | K2, K4 |
| E4 | `ADMIN`: **`MOB-TEST Talep 2`** (`MOB-TEST-002` cihazına bağlı) açma, atama, öncelik değiştirme, başkasının yorumunu silme | K3, K5, K6 |
| E5 | `ADMIN`: iki talebi kapatma; kapalı talepte hiçbir işlem kalmadığını görme | K7, K8 |
| E6 | Beş kartın sayısını açılan listenin toplamıyla karşılaştırma | K9 |
| E7 | İnternet kapalıyken liste, form gönderme ve yorum; sonra "Tekrar dene" | K10, K11 |
| E8 | Koyu tema, 800 dp, yatay; "animasyonları kaldır" açıkken bir tur | K10 |

**Kalıcı kayıtlar.** Talep silinemez. Denemede açılan bütün taleplerin başlığı **`MOB-TEST`** ile başlar, iki talep açılır ve sonunda ikisi de
**Kapalı** bırakılır; başka talebin durumu, atanması veya önceliği değiştirilmez. Yan etkileri de kalıcıdır: ana sayfadaki "Son 6 ayda açılan"
grafiği 2 artar, talebi açana ve atanana bildirim gider, `MOB-TEST-002`'nin yaşam döngüsünde "Talep açıldı" satırı oluşur. Cihazın durumu
değişmez, "Müsait" kalır.

**Gerçek ortamda denenemeyecekler:** iki kişinin aynı anda işlem yapması, hiç talep olmaması, başkasının talebini isteme (ekran götürmez),
gerçek telefon. İlk üçü otomatik testle denenir.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/ticket.dart`, `models/enums.dart` | Yukarıdaki modeller ve üç yeni enum |
| `core/permissions.dart` | Alt rotaların yetkisi, üç yardımcı, kapanış notu sınırı |
| `core/app_router.dart`, `core/app_menu.dart` | `/tickets/new`, `/tickets/:id`; listesi yapılmış bölüm |
| `core/formatters.dart` | "2 saat", "3 gün" ve çözüm süresi |
| `repositories/ticket_repository.dart` | Dokuz uç; değişince listeye haber verir (`changes`, cihazdaki gibi) |
| `providers/ticket_list_provider.dart`, `ticket_list_request.dart`, `ticket_detail_provider.dart` | Ekranların durumu; ana sayfadan gelen filtre |
| `screens/tickets/` | Üç ekran ve `widgets/` altında parçaları |
| `widgets/priority_chip.dart` | Öncelik etiketi |
| `tool/icon_names.txt` | Yeni ikonlar: `delete`, `drag_handle`, `keyboard_arrow_down`, `keyboard_arrow_up`, `keyboard_double_arrow_up`, `person_add`, `send`, `terminal` (kaynak fontta oldukları doğrulandı) |

- Yeni paket eklenmez.
- Sayfalama ve eski cevabı atma davranışı `AssetListProvider` ile aynıdır. İkinci kez yazılmaması için ortak kısım `PagedListProvider`'a
  çıkarılır; cihaz testleri değişmeden geçmelidir. Zimmet, bakım ve bildirim listeleri de bunu kullanır.
