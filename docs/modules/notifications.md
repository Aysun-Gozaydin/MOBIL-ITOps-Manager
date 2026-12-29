# Modül: Bildirimler

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-27 · **Adım:** 11 · **Gereksinimler:** FR-41 - FR-45 · **İsterler:** R03, R05, R06, R07, R08, R13, R14, R17

Aynı adımın profil ve ayarlar kısmı: `profile-settings.md`.

API alanları ve kurallar `backend/` kaynak kodundan okundu (`NotificationController`, `NotificationDtos`, `NotificationService`,
`NotificationQueryRepository`, `SqlPaging`, `SecurityConfig`, `database/01_schema.sql`, `04_functions.sql`, `05_triggers.sql`),
`PermissionMatrixIntegrationTest` ve `NotificationAuditIntegrationTest` ile karşılaştırıldı. Metinler ve sayılar 2026-12-27'de canlı sunucudan üç
demo hesabıyla, yalnızca okunarak alındı.

## Amaç ve kapsam

Kullanıcı kendisini ilgilendiren olayları (atanan talep, değişen talep durumu, zimmetlenen cihaz, yaklaşan bakım, biten garanti) tek listede
görür, ilgili kayda gider, işi biten bildirimi okundu yapar veya siler. Üç rolde ekran aynıdır; gelen bildirimler farklıdır.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-41 | Sayfalı bildirim listesi; "Okunmamış" filtresi | Z |
| FR-42 | Rozetin okundu yapma ve silmeden sonra güncellenmesi (rozet Adım 7'de yapıldı) | Z |
| FR-43 | Tek bildirimi ve hepsini okundu yapma | Z |
| FR-44 | Bildirimi silme: kaydırarak veya satır menüsünden, "Geri al" ile | Z |
| FR-45 | Bildirime dokununca ilgili talep veya cihaz; bakım detayı Adım 12'de eklendi | Z |

**İlerleyen isterler** (adımın tamamı, `profile-settings.md` dahil)

| İster | Bu adımın katkısı |
|---|---|
| R03 | Bildirimde okuma, güncelleme (okundu) ve **gerçek silme**; profilde güncelleme |
| R05 | Üç yeni ekran (16, 20, 21): toplam 21 |
| R06 | Bildirim → talep veya cihaz detayı → geri; "Diğer" → Profil ve Ayarlar |
| R07, R08 | Dört ekran durumu; 360 dp, 800 dp, yatay, %130 yazı; seçilebilen koyu tema |
| R13, R14, R17 | Rota ve işlemler merkezi yetki dosyasından; her kullanıcı yalnızca kendi kaydı üzerinde |

R02, R09, R20 - R24 ve R29 - R33 her modülde olduğu gibi ilerler.

**Bu adımda yapılmayacaklar**

- Telefonun bildirim çubuğuna düşen bildirim (push) ve sürekli sorgulama: backend yalnızca uygulama içi bildirim üretir.
- "Okunmadı yap", toplu silme, tür ve önem filtresi. İlk ikisinin backend'de ucu yoktur.
- Elle bildirim üretme (`POST /notifications/generate`, yalnızca `ADMIN`): bir FR'si yoktur ("Bilinen kısıtlar" 1).
- Çevrimdışı liste (FR-63): Adım 14, Parça 7'de eklendi (`03` "Telefonda saklanan veriler"). İnternet yokken silme, okundu yapma ve satır menüsü kapalıdır.

## Veri modelleri

Zorunlu alan eksikse hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

**`AppNotification`** (`models/app_notification.dart`, backend `NotificationItem`). Flutter'ın kendi `Notification` sınıfıyla karışmasın diye bu ad seçildi.

| Grup | Alanlar |
|---|---|
| Kimlik | `notificationId`, `notificationType`, `severity`, `createdAt` |
| Metin | `title`, `message`? |
| Bağlantı | `assetId`?, `ticketId`?, `maintenanceId`? |
| Okunma | `read` |

Cevaptaki `assetTag` ve `readAt` ekranda kullanılmadığı için modele alınmaz (2026-12-27; ilk tasarımda modeldeydiler, kod yazılırken çıkarıldı).

**`NotificationType`** (`enums.dart`, yeni). Bilinmeyen değer listeyi bozmaz, `GENERAL` gibi gösterilir: bildirim yardımcı bilgidir ve türe göre
işlem yapılmaz. Bu, diğer enum'lardan bilinçli bir farktır.

**`NotificationSeverity`** (yeni): `INFO`, `WARNING`, `CRITICAL`. Bilinmeyen değer `INFO` sayılır.

**Okunmamış sayısı:** `{ "unread": n }`, tek sayı olduğu için model yazılmaz (`dashboard.md`).

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `notifications` | Okuma, okundu yapma, **satırı gerçekten silme** |
| `assets` | Backend sorgusu cihaz etiketini buradan ekler; ekranda kullanılmaz (etiket zaten başlıkta yazar) |
| `support_tickets`, `assignments`, `maintenance_records` | Bildirimi üreten kayıtlar; bu modül okumaz |

## Ekranlar ve davranışları

### 16. Bildirimler (`/notifications`)

Sekmenin kök sayfasıdır. Bildirimin ayrı bir detay ekranı yoktur: metnin tamamı satırdadır, ayrıntı ilgili kayıttadır.

**Türler** (rengi modülden gelir, ekranda renk yazılmaz)

| Tür | Modül rengi | İkon | Kime gider? | Dokununca |
|---|---|---|---|---|
| `TICKET_ASSIGNED` | Talepler | `confirmation_number` | Talebin atandığı kişi | Talep detayı |
| `TICKET_STATUS_CHANGED` | Talepler | `autorenew` | Talebi açan (durumu kendisi değiştirmediyse) | Talep detayı |
| `ASSET_ASSIGNED` | Zimmet | `assignment_ind` | Cihazı alan | Cihaz detayı; oradan "Zimmet detayını aç" |
| `MAINTENANCE_UPCOMING` | Bakım | `event` | Bütün aktif `ADMIN` ve `IT_STAFF` | Bakım detayı (Adım 12; önce cihaz detayıydı) |
| `MAINTENANCE_OVERDUE` | Bakım | `event_busy` | Aynı | Aynı |
| `WARRANTY_EXPIRING` | Cihazlar | `verified_user` | Aynı | Cihaz detayı |
| `GENERAL`, bilinmeyen | Genel | `notifications` | Bugün üreten yok | Bağlantısı varsa o kayıt, yoksa yalnızca okundu olur |

İkonların hepsi `AppIcons`'ta vardır; yeni ikon gerekmez.

**Satır** (`AppListRow`)

| Parça | Okunmamış | Okunmuş |
|---|---|---|
| Sol | `ModuleBadge`, türün ikonu | Aynı |
| Başlık | Kalın, önünde ana renkte nokta | Normal kalınlık, nokta yok |
| Zemin | Hafif ana renk tonu | Normal |
| Ayrıntı | Metin (en çok iki satır) ve göreli zaman (aşağıda) | Aynı |
| Önem | `CRITICAL`: kırmızı "Acil" (`error`) · `WARNING`: turuncu "Önemli" (`priority_high`) · `INFO`: etiket yok | Aynı |
| Sağ | "⋮" menüsü (48 dp): "Okundu yap", "Sil" | Yalnızca "Sil" |

- Okunmamışlık yalnızca renkle anlatılmaz: nokta ve kalın yazı vardır, ekran okuyucu "Okunmamış" der (NFR-10).
- "⋮" menüsü `showAppSheet` ile açılır. Kaydırma tek yol olursa kullanıcı silmeyi bulamayabilir; ayrıca kaydı açmadan okundu yapmanın yolu budur.
- Hero kullanılmaz: hedef ekranın rozeti başka bir ikondur.
- Aynı bölümdeki satırlar ince çizgiyle ayrılır; art arda gelen okunmamış satırlar tek blok gibi görünmez.

**Bölümler ve zaman** (2026-12-27'de DUR 1'den sonra eklendi). Liste, `SectionHeader` ile tarihe göre bölünür; boş bölümün başlığı yazılmaz.

| Bölüm | Hangi bildirimler? | Satırdaki zaman |
|---|---|---|
| "Bugün" | Bugünün tarihi | "2 saat önce" |
| "Dün" | Dünün tarihi | "Dün 14:05" |
| "Bu hafta" | Bu haftanın pazartesisinden dünden öncesine kadar | "Perşembe 14:05" |
| "Daha eski" | Kalanlar | "18.12.2026 14:05" |

- Son bir saatteki bildirimde bölüm ne olursa olsun "20 dakika önce", bir dakikadan yenide "Az önce" yazar. Gece yarısından hemen sonra "Dün"
  bölümünde "20 dakika önce" görülebilir; ikisi de doğrudur.
- Gün ve saat **telefonun yerel saatine** göredir; backend UTC gönderir. Telefonun saati geriyse gelecekteki zaman "Az önce" sayılır.
- Ekran açık kaldıkça zamanlar dakikada bir yeniden yazılır; sunucuya istek gitmez.

| Konu | Davranış |
|---|---|
| Kaynak | `GET /notifications`, 20'şer kayıt; en yeni üstte |
| Filtre | İki çip: "Tümü" (seçili gelir), "Okunmamış" → `unread=true` |
| Üst yazı | "{n} bildirim" / "{n} okunmamış bildirim" |
| Başlık çubuğu | "Tümünü okundu yap" (`mark_email_read`): adı uzun basınca ipucu olarak çıkar, ekran okuyucu da okur; okunmamış yoksa pasif ve soluk |
| Yenileme | Aşağı çekerek; sekmeye yeniden girilince; uygulama arka plandan dönünce. Hata olursa eski liste kalır |

**Okundu yapma**

- **Dokunma:** ilgili kayıt hemen açılır, okundu isteği arkada gider. İstek başarısız olursa mesaj gösterilmez, satır okunmamış kalır.
- **"Okundu yap"** (satır menüsü): kayıt açılmaz. Hata olursa mesaj gösterilir.
- **"Tümünü okundu yap":** `showConfirmDialog`: "Bütün bildirimler okundu yapılsın mı?", "{n} okunmamış bildirim okundu olarak işaretlenir. Bu işlem
  geri alınamaz.", "Vazgeç" / "Okundu yap". Sonuç: "Bütün bildirimler okundu".
- "Okunmamış" filtresi açıkken okunan satır yerinde, okunmuş görünümde kalır; bir sonraki yenilemede listeden çıkar. Satır parmağın altından kaymaz.

**Silme ve "Geri al"**

1. Satır sola kaydırılır (kırmızı zemin, "Sil") veya menüden "Sil" seçilir.
2. Satır hemen kalkar: "Bildirim silindi" ve "Geri al". Bakım ve garanti bildiriminde: "Bildirim silindi. İş tamamlanmadıysa yeniden gelebilir."
3. **Sunucuya istek 6 saniye sonra gider** (`AppMotion.undoWindow`, mesajın ekranda kaldığı süre).
4. "Geri al"a basılırsa istek hiç gitmez, satır aynı yerine ve aynı okunma durumuyla döner.

| Bekleme sırasında | Sonuç |
|---|---|
| İkinci bir bildirim silinir | İlkinin isteği hemen gider; "Geri al" sonuncusu içindir |
| Uygulama arka plana geçer veya kapanır | Bekleyen istek **hemen** gider, 6 saniye beklenmez; "Geri al" mesajı kapanır (iş kuralı 10) |
| Liste yenilenir | Silinen satır gelen listede gösterilmez, toplamdan düşülür |
| Başka sekme veya ekran açılır | Süre işler, istek zamanında gider |
| Çıkış yapılır veya oturum biter | İstek gitmez, bildirim durur |

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonList`; sonraki sayfada listenin altında gösterge |
| Error | Çizim, mesaj, "Tekrar dene"; sonraki sayfa hatası listenin altında |
| Empty | "Bildiriminiz yok", "Size bir talep atandığında veya cihaz verildiğinde burada görünür." (`EMPLOYEE`: "Talebiniz güncellendiğinde veya size cihaz verildiğinde burada görünür."). Çizim: `AppIllustration`, `notifications` ikonlu. "Okunmamış" filtresinde: "Okunmamış bildiriminiz yok" ve "Tümünü göster" |

### Metinlerin Türkçeleştirilmesi

Backend değişmez. Metin, **bildirim türüne göre** `core/notification_text.dart` içinde bir kez düzenlenir. Başlıkların hepsi zaten Türkçedir ve aynen
gösterilir.

| Tür | Sunucudan gelen (canlıdan) | Ekranda |
|---|---|---|
| `TICKET_STATUS_CHANGED` | "Talep durumu: OPEN -> IN_PROGRESS" | "Talep durumu: Açık → İşlemde" |
| `WARRANTY_EXPIRING` | "Dell Latitude 5440 garantisi 2027-01-07 tarihinde bitiyor (20 gün kaldı)." | "Dell Latitude 5440 garantisi 07.01.2027 tarihinde bitiyor." |
| `MAINTENANCE_UPCOMING` | "A-0010 için bakım 2026-12-23 tarihinde planlı." | "A-0010 için bakım 23.12.2026 tarihinde planlı." |
| `MAINTENANCE_OVERDUE` | "A-0009 için bakım 2026-12-13 tarihinde yapılmalıydı (5 gün gecikme)." | "A-0009 için bakım 13.12.2026 tarihinde yapılmalıydı." |
| `TICKET_ASSIGNED` | Talebin başlığı | **Aynen**: kullanıcının yazdığı metindir |
| `ASSET_ASSIGNED`, `GENERAL` | "MOB-TEST-002 etiketli cihaz adınıza zimmetlendi." | Aynen |

1. Durum adları `TicketStatus` etiketlerinden gelir; ikinci bir çeviri tablosu yazılmaz.
2. Biçim tutar ama durum adı tanınmazsa "Talebinizin durumu değişti." yazılır; ham ad gösterilmez.
3. Parantez içindeki gün sayısı **atılır**: bildirimin üretildiği güne aittir ve sonra yanlış kalır. Canlıda 18 Aralık'ta yazılmış "20 gün kaldı"
   bugün 11 gündür. Tarih doğru kalır.
4. Beklenen biçim tutmazsa metin olduğu gibi gösterilir.

### Hedef kayıt açılamazsa

`EMPLOYEE` iade ettiği cihazın eski bildirimine dokunursa backend 403 döner. Canlıda örnek çalışanın 4 zimmet bildiriminden 3'ü böyledir, yani sık
karşılaşılır. Cihaz detayı bugün "Bu işlem için yetkiniz yok." ve işe yaramayan bir "Tekrar dene" gösterir. Bu adımda 403'te
**"Bu cihaz şu anda size zimmetli değil."** ve "Geri dön" gösterilir (`EMPLOYEE`'de cihaz detayının tek 403 nedeni budur). 404'ün görünümü değişmez.

### Yerleşim

360 dp'de tek sütun; 600 dp ve üstünde en fazla 720 dp, ortada. Yatayda ve %130 yazıda taşma olmaz; yazı büyüyünce önem etiketi ayrıntının altına iner.

## İş kuralları

1. Kullanıcı yalnızca kendi bildirimini görür ve değiştirir; `ADMIN` de başkasınınkine ulaşamaz. Kural backend'dedir.
2. Zaten okunmuş bildirimi okundu yapma isteği hata vermez. Mobil, okunmuş satırda bu isteği göndermez.
3. Silme kalıcıdır ve geri alma ucu yoktur. "Geri al" bu yüzden isteği **geciktirerek** sağlanır; silinmiş kaydı geri getirmez.
4. Silmede 404 başarı sayılır: kayıt zaten yoktur.
5. Silme isteği başarısız olursa satır yerine döner ve "Bildirim silinemedi" ile hata mesajı gösterilir. Kullanıcı silindiğini sanmaz.
6. **Rozet:** tekli okunduda cevaptaki sayı, tümünde 0 yazılır; ek istek yoktur. Silme cevabında sayı olmadığı için istek bittikten sonra
   okunmamış sayısı yeniden alınır. "Geri al" süresince rozet değişmez.
7. **Sonraki sayfa.** Silinen kayıt sunucudaki sırayı kaydırır; sabit sayfa numarası istenirse arada bir bildirim **atlanır**. Bu yüzden sonraki
   sayfa, eldeki ve sunucuda hâlâ listede olan kayıt sayısından bulunur (`sayı ~/ 20`), tekrar gelenler elenir. "Okunmamış" filtresinde okunan
   satır da listeden çıkmış sayılır.
8. Kendi işlemimiz listeyi baştan yüklemez: kullanıcı kaydırdığı yeri kaybetmez.
9. Bildirimler ekranı başka modülün verisini değiştirmez; ana sayfa sayıları yenilenmez.
10. **Bekleyen silme uygulama kapanınca kaybolmaz.** Uygulama görünmez olunca (`AppLifecycleListener`: `onHide`, ayrıca `onDetach`) bekleyen istek
    hemen ve bir kez gönderilir; süre sonradan dolunca ikinci istek gitmez. Android uygulamayı kapatırken önce arka plana aldığı için son
    uygulamalardan kaydırarak kapatma da bu yoldan geçer. **Sınır:** istek yoldayken Android süreci öldürürse veya internet yoksa silme
    ulaşmayabilir; bildirim o zaman bir sonraki açılışta yeniden görünür.

**Bilinen kısıtlar**

Backend'de bulunan uyumsuzluklar (1 numara dışında backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | **Çözüldü (2026-12-28, `5aaca16`).** Günlük iş 07.00'ye kuruluydu ve bulutta hiç çalışmamıştı (denetim kaydında sistem satırı yoktu); olası neden, ücretsiz sunucunun o saatte uyuması. Artık sunucu açılınca da denenir, sistem günde bir kez üretir | İlk açılışta 135 bildirim oluştu, beklenen sayının aynısı. Gün UTC'ye göredir: Türkiye'de 03.00'te değişir. Sunucu o gün hiç açılmazsa üretim de olmaz |
| 2 | Durum bildiriminde ham durum adı | Türkçeleştirilir |
| 3 | Bakım ve garanti metninde ISO tarih ve eskiyen gün sayısı | Tarih çevrilir, gün sayısı atılır |
| 4 | Zimmet bildirimi zimmet numarası taşımaz | Cihaz detayı açılır, oradan zimmete geçilir |
| 5 | İade edilen cihazın bildirimi durur, `EMPLOYEE`'ye 403 verir | Anlaşılır mesaj |
| 6 | Silmenin geri alma ucu yok | İstek geciktirilir (iş kuralı 3) |
| 7 | Silme cevabı okunmamış sayısını dönmez | Rozet yeniden istenir |
| 8 | Bildirim cevabında cihazın adı yok, yalnızca etiketi var; zimmet metni başlıktaki etiketi tekrarlar | Metin olduğu gibi kalır; ad için ek istek atılmaz |

Diğerleri:

- İade ve devirde cihazın eski sahibine, talebe yorum yazılınca kimseye bildirim gitmez.
- Silinen bakım veya garanti hatırlatması, iş hâlâ açıksa ertesi günkü üretimde yeniden oluşur; aynı gün geri gelmez.
- Yeni bildirim uygulama açıkken kendiliğinden belirmez; yenileme anlarında gelir (`dashboard.md` iş kuralı 3).

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/notifications` | `page`, `size`, `unread` | 200, `PageResponse` | 401 |
| `GET /api/v1/notifications/unread-count` | yok | 200 `{ "unread": n }` | 401 |
| `PATCH /api/v1/notifications/{id}/read` | gövde yok | 200 `{ "unread": n }` | 401, 404 |
| `POST /api/v1/notifications/read-all` | gövde yok | 200 `{ "unread": 0 }` | 401 |
| `DELETE /api/v1/notifications/{id}` | yok | 204 | 401, 404 |

- `size` varsayılan 20, en fazla 100. Sıra: `createdAt`, sonra `notificationId`, ikisi de azalan.
- Kullanılmayanlar: `severity`, `type` ve `sort` parametreleri, `POST /notifications/generate`. Bilinmeyen `type` hata vermez (canlıda 200).
- Parola değişimi zorunluyken hepsi 403 döner.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Listele, okunmamış sayısı | `notificationList` | Kendi | Kendi | Kendi |
| **U** Okundu yap (tek, tümü) | `notificationMarkRead` | Kendi | Kendi | Kendi |
| **D** Sil | `notificationDelete` | Kendi | Kendi | Kendi |
| **C** Bildirim oluşturma | yok | ✖ | ✖ | ✖ |

İşlemler `permissions.dart`'ta hazırdır. Hedef ekranın yetkisi o modülündür: bağlantı rotası `can()` ile açılamıyorsa satır yalnızca okundu yapılır.

**Backend testleri:** beş uç `PermissionMatrixIntegrationTest`'te üç rolle "yalnızca kendi" olarak; başkasının bildirimini okuma ve silme
(`ADMIN` dahil 404), ikinci silme ve hatırlatmanın yeniden oluşması `NotificationAuditIntegrationTest`'te deneniyor.

## Hata yönetimi ve validasyon

Giriş alanı yoktur; doğrulama gerekmez.

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 401 | Oturum bitti | Giriş ekranı, "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." |
| 404, okundu | Bildirim bu sırada silinmiş | Satır listeden kalkar, mesaj yok |
| 404, silme | Aynı | Başarı sayılır |
| Ağ hatası veya 5xx, liste | | Hata görünümü ve "Tekrar dene"; yenilemede SnackBar |
| Ağ hatası veya 5xx, silme | | Satır döner: "Bildirim silinemedi. {hata mesajı}" |
| Ağ hatası veya 5xx, "Okundu yap" ve tümü | | Satırlar değişmez, SnackBar |
| Ağ hatası, dokunma | Okundu isteği | Sessiz; hedef ekran kendi hatasını gösterir |

## Diğer modüllerle ilişkiler

- **Ana sayfa ve menü (Adım 7):** rozet aynı `NotificationBadgeProvider`'dır; `ComingSoonScreen` bu bölümden kalkar.
- **Talepler (Adım 9), zimmet (Adım 10):** bildirim bu modüllerin işlemlerinden doğar, detay ekranlarını açar.
- **Cihazlar (Adım 8):** cihaz detayının 403 görünümü değişir.
- **Bakım (Adım 12):** bakım bildirimleri cihaz yerine bakım detayını açar; hedefi seçen tek fonksiyon değişir.
- **Tasarım sistemi:** `AppListRow`'a okunmamış görünümü, satır menüsü ve silen kaydırma eklenir. Diğer listelerin görünümü değişmez.
- **Yardım (FR-69):** "Bildirimdeki cihaz neden açılmıyor?" (`EMPLOYEE`), "Sildiğim hatırlatma neden yeniden geldi?" (`ADMIN`, `IT_STAFF`).
- **Çevrimdışı okuma (Adım 14a):** listenin filtresiz ilk sayfası saklanır.

## Test senaryoları

**Kabul kriterleri**

| No | Kriter | Gereksinim |
|---|---|---|
| K1 | Üç rol kendi bildirimlerini sayfa sayfa, en yenisi üstte görür; "Okunmamış" filtresi çalışır | FR-41, NFR-09 |
| K2 | Yedi türün ikonu ve modül rengi tabloyla aynıdır; okunmamış satır renk olmadan da ayırt edilir | FR-41, NFR-10 |
| K3 | Hiçbir satırda ham durum adı, ISO tarih veya eskiyen gün sayısı yoktur; talep başlığı değiştirilmez | FR-41, NFR-04 |
| K4 | Dokununca doğru kayıt açılır ve bildirim okundu olur; geri dönünce liste aynı yerdedir | FR-43, FR-45 |
| K5 | Tek ve toplu okundu sonrası rozet ek istek olmadan doğru sayıyı gösterir; toplu işlem onay ister | FR-42, FR-43 |
| K6 | "Geri al"a basılırsa silme isteği hiç gitmez; basılmazsa bir kez gider ve bildirim sunucudan silinir | FR-44, NFR-08, R03 |
| K18 | 6 saniye dolmadan uygulama arka plana geçer veya kapanırsa silme isteği hemen ve yalnızca bir kez gider | FR-44 |
| K7 | Silme başarısızsa satır geri gelir ve kullanıcı bunu görür | FR-44 |
| K8 | Silmeden sonra kaydırınca hiçbir bildirim atlanmaz | FR-44, NFR-09 |
| K9 | İade edilmiş cihazın bildirimi `EMPLOYEE`'ye anlaşılır mesaj ve "Geri dön" gösterir | FR-45 |
| K19 | Bildirimler tarihe göre bölünür, zaman yerel saatle ve göreli yazılır; satırlar birbirinden ayrılır | FR-41, NFR-04 |
| K10 | Dört ekran durumu; 360, 800 dp, yatay ve %130 yazıda taşma yok | NFR-01, NFR-05, NFR-10 |

**Otomatik testler** (sahte HTTP cevabı; yalnızca `test/` altında)

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T01 | Birim | Model: dolu ve boş bağlantılar, eksik zorunlu alan, bilinmeyen tür ve önem | K1 |
| T02 | Birim | Metin: tablodaki altı satır, beş durumun hepsi, tanınmayan durum, tutmayan biçim, boş metin; başlığı "Talep durumu: OPEN -> CLOSED" olan `TICKET_ASSIGNED` aynen kalır | K3 |
| T03 | Birim | Hedef: yedi tür × bağlantı var / yok × 3 rol | K4 |
| T04 | Birim | Repository: beş ucun yolu, metodu, parametresi; silmede 404 başarı | K1, K5, K6 |
| T05 | Birim | Silme: süre dolunca tek istek; geri alınca istek yok; ikinci silme; bekleme sırasında yenileme; çıkış; hatada yerine dönme | K6, K7 |
| T23 | Ekran | Uygulama yaşam döngüsü (`handleAppLifecycleStateChanged`): 6 saniye dolmadan `hidden` ve `detached`: istek hemen gider; ardından süre dolunca ikinci istek yok; "Geri al"dan sonra arka plana geçince istek yok; bekleyen silme yokken istek yok; geri dönünce satır listede yok | K18 |
| T06 | Birim | Sonraki sayfa: 45 kayıtta 1 ve 3 silmeden sonra hepsi bir kez gelir; "Okunmamış" filtresinde okunandan sonra da | K8 |
| T07 | Birim | Rozet: tekli cevaptaki sayı, tümünde 0, silmeden sonra istek; geç gelen eski cevap yeni sayıyı ezmez | K5 |
| T08 | Ekran | Dört durum, filtre, iki boş mesaj, satır içeriği, yedi ikon, önem etiketleri, ekran okuyucuda "Okunmamış" | K1, K2, K10 |
| T09 | Ekran | Dokunma: talep, cihaz, bağlantısız; okundu isteği başarısız; geri dönünce konum | K4 |
| T10 | Ekran | Tümünü okundu: "Vazgeç" istek göndermez, başarı, hata, okunmamış yokken pasif düğme; ipucu ve ekran okuyucu etiketi | K5, K10 |
| T11 | Ekran | Kaydırarak ve menüden silme, "Geri al", hatırlatma notu, ekran okuyucu işlemi | K6 |
| T24 | Birim, ekran | Sabit saatle: dakika, saat, dün, bu hafta, eski; gece yarısı, pazartesi, yıl başı, ileri saat; bölüm başlıkları ve ayraçlar; dakikada bir yenilenme | K19 |
| T12 | Ekran | Cihaz detayı 403: `EMPLOYEE` mesajı ve "Geri dön"; 404 değişmedi | K9 |
| T13 | Ekran | 360, 640 × 360, 800 dp, %130 yazı | K10 |
| G11 | Golden | Bildirim listesi; telefon ve tablet, açık ve koyu (4 görüntü) | K2, K10 |

**Emülatörde, bulut backend'iyle** (profile sürümü; giriş ve parola kuralları prompt'ta). Numaralar `profile-settings.md` ile ortaktır, E6 - E9 oradadır.

| No | Senaryo | Kriter |
|---|---|---|
| E0 | Başlangıç kaydı: üç demo hesabının bildirim ve okunmamış sayısı, demo `EMPLOYEE`'nin telefonu (yalnızca bellekte tutulur, yazdırılmaz) | |
| E1 | `EMPLOYEE`: rozet ile liste aynı; #309 talep bildirimine dokunma → talep detayı → geri; rozet bir azalır; metinler Türkçe | K1 - K5 |
| E2 | `EMPLOYEE`: iade ettiği cihazın bildirimi → "size zimmetli değil" → geri | K9 |
| E3 | `EMPLOYEE`: #309'un bir durum bildirimini silip "Geri al" (sunucuda duruyor); yeniden silip 6 saniye dolmadan ana ekrana çıkma ve uygulamayı kapatma (sunucuda yok, toplam bir azaldı); "Tümünü okundu yap": önce "Vazgeç", sonra onay | K5, K6, K18 |
| E4 | `IT_STAFF`: atanan talep bildirimini açma; "Önemli" etiketi; 25 bildirimde ikinci sayfa. `ADMIN`: bakım ve garanti metinleri, bakım bildiriminden cihaz detayı | K1 - K4 |
| E5 | İnternet kapalıyken liste ve silme: satır geri gelir; sonra "Tekrar dene" | K7, K10 |

**Canlı veri kuralı.** Yalnızca üç demo hesabının **kendi** bildirimleri değişir. Kalıcı olarak **bir** bildirim silinir: demo `EMPLOYEE`'nin, test talebi
#309'dan doğmuş bir durum bildirimi. Okundu yapılanlar geri alınamaz, bu kabul edilir. Yeni bildirim üretmek için talep, zimmet veya bakım
oluşturulmaz; `POST /notifications/generate` **çağrılmaz**, çünkü demo dışındaki bütün `ADMIN` ve `IT_STAFF` hesaplarına bildirim yazar.

**Deneme sonucu (2026-12-28):** E0 - E5 geçti; kalıcı silinen tek bildirim 1651 (#309, "İşlemde → Beklemede"). K18 emülatörde yalnızca internet
kapalıyken görüldü: uygulama arka plana geçince istek 6 saniye beklenmeden denendi. İnternet açıkken yalnızca testli (T23). Ayrıntı: prompt bölüm 10.

**Gerçek ortamda denenemeyecekler:** hiç bildirimi olmayan kullanıcı, `GENERAL` türü, hatırlatmanın yeniden oluşması, gerçek telefon.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/app_notification.dart`, `models/enums.dart` | Model, iki enum |
| `core/notification_text.dart` | Metnin düzenlenmesi; saf fonksiyon |
| `core/notification_target.dart` | Bildirimin açacağı adres; saf fonksiyon |
| `repositories/notification_repository.dart` | Dört yeni uç |
| `providers/notification_list_provider.dart` | Liste, okundu, bekleyen silme; `PagedListProvider`'dan türer |
| `providers/paged_list_provider.dart` | Yüklenmiş satırı değiştirme, çıkarma, geri koyma |
| `providers/notification_badge_provider.dart` | Bilinen sayıyı doğrudan yazma |
| `screens/notifications/` | Ekran ve satır |
| `core/formatters.dart` | Göreli zaman ve tarih bölümü; saf fonksiyonlar, saati dışarıdan alır |
| `widgets/paged_list_view.dart` | İsteğe bağlı bölüm başlığı ve ayraç; diğer listeler değişmez |
| `widgets/app_list_row.dart` | Okunmamış görünümü, satır menüsü, silen kaydırma |
| `screens/assets/asset_detail_screen.dart` | 403 görünümü |

- Ekranda bildirim metni yalnızca `notificationText()` üzerinden yazılır; `message` doğrudan gösterilmez.
- Yeni paket ve yeni ikon eklenmez.
