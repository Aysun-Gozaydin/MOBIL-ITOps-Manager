# Prompt: Ekran 16 · Bildirimler

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/notifications`, `NotificationListScreen` |
| Roller | Üç rol, yalnızca kendi bildirimleri |
| Gereksinimler | FR-41 - FR-45, FR-63 · AC-13 · NFR-01, NFR-02, NFR-09 · R03, R14 |
| Dokümanlar | [`docs/modules/notifications.md`](../../modules/notifications.md) |
| Dosyalar | `lib/screens/notifications/notification_list_screen.dart`, `lib/screens/notifications/widgets/notification_tile.dart` |
| Commit'ler | `86d77a3`, `469c612`, `54acbe8`, `0e866ba`, `28d0430`, `7c7badb` |
| Günlük | Kayıt 15; çevrimdışı Kayıt 18.4 |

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

<!-- ortak: modules/notifications/module-context.md -->
### Bildirimin tablosu

| Tablo | Alanlar ve kurallar |
|---|---|
| `notifications` | `notification_id`, `recipient_id` (kullanıcı), `notification_type`, `severity`, `title` (200), `message`? (1000), `asset_id`?, `ticket_id`?, `maintenance_id`?, `dedup_key`? (150), `is_read`, `read_at`?, `created_at` |

- **Kim yazar?** Talep ve zimmet bildirimini veritabanı tetikleyicisi (`trg_tickets_04_notify`, `trg_assignments_02_after_insert`), bakım ve garanti hatırlatmasını backend'in günlük işi üretir: sunucu açılınca günde bir kez.
- **Çift kayıt:** aynı alıcıya aynı `dedup_key` ile ikinci satır yazılamaz (`uq_notifications_dedup`).
- **Silme politikası:** uygulamadaki gerçek satır silme iki yerdedir: bildirim ve talep yorumu. Silinen bildirim geri gelmez.

### Bildirimin API örnekleri

`GET /notifications?page=0&size=20&unread=true` cevabındaki `content` satırı:

```json
{"notificationId": 1, "notificationType": "TICKET_STATUS_CHANGED", "severity": "INFO", "title": "Talebiniz güncellendi: #12", "message": "Talep durumu: OPEN -> IN_PROGRESS",
 "assetId": null, "assetTag": null, "ticketId": 12, "maintenanceId": null, "read": false, "readAt": null, "createdAt": "2026-12-27T09:32:34.118736Z"}
```

`GET /notifications/unread-count`, `PATCH /notifications/{id}/read` ve `POST /notifications/read-all` aynı biçimde `{"unread": 3}` döner; `DELETE` 204 ve boş gövde döner.
Başkasının bildirimi, `ADMIN` için de 404'tür: varlığı gizlenir.

### Bildirim modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model ve kural | `lib/models/app_notification.dart`, `lib/core/notification_text.dart`, `lib/core/notification_target.dart` |
| Repository | `lib/repositories/notification_repository.dart` |
| Provider | `lib/providers/notification_list_provider.dart`, `lib/providers/notification_badge_provider.dart` |
| Ekran | `lib/screens/notifications/notification_list_screen.dart`, `lib/screens/notifications/widgets/notification_tile.dart` |
| Backend | `NotificationController`, `NotificationService`, `NotificationQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/notifications.md#16. Bildirimler -->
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
<!-- /ortak -->

<!-- ortak: docs/modules/notifications.md#Metinlerin Türkçeleştirilmesi -->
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
<!-- /ortak -->

<!-- ortak: docs/modules/notifications.md#Hedef kayıt açılamazsa -->
### Hedef kayıt açılamazsa

`EMPLOYEE` iade ettiği cihazın eski bildirimine dokunursa backend 403 döner. Canlıda örnek çalışanın 4 zimmet bildiriminden 3'ü böyledir, yani sık
karşılaşılır. Cihaz detayı bugün "Bu işlem için yetkiniz yok." ve işe yaramayan bir "Tekrar dene" gösterir. Bu adımda 403'te
**"Bu cihaz şu anda size zimmetli değil."** ve "Geri dön" gösterilir (`EMPLOYEE`'de cihaz detayının tek 403 nedeni budur). 404'ün görünümü değişmez.
<!-- /ortak -->

<!-- ortak: docs/modules/notifications.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Listele, okunmamış sayısı | `notificationList` | Kendi | Kendi | Kendi |
| **U** Okundu yap (tek, tümü) | `notificationMarkRead` | Kendi | Kendi | Kendi |
| **D** Sil | `notificationDelete` | Kendi | Kendi | Kendi |
| **C** Bildirim oluşturma | yok | ✖ | ✖ | ✖ |

İşlemler `permissions.dart`'ta hazırdır. Hedef ekranın yetkisi o modülündür: bağlantı rotası `can()` ile açılamıyorsa satır yalnızca okundu yapılır.

**Backend testleri:** beş uç `PermissionMatrixIntegrationTest`'te üç rolle "yalnızca kendi" olarak; başkasının bildirimini okuma ve silme
(`ADMIN` dahil 404), ikinci silme ve hatırlatmanın yeniden oluşması `NotificationAuditIntegrationTest`'te deneniyor.
<!-- /ortak -->

<!-- ortak: docs/modules/notifications.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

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
<!-- /ortak -->

## 1. Rol ve bağlam

Gerçek kayıt silmenin olduğu iki yerden biridir. `NotificationListProvider` silmeyi geciktirir, böylece "Geri al" gerçek olur.

### Akış

- **Önce:** ortak sayfalı liste, iki bildirim provider'ı, `notificationText`, `notificationTarget`.
- **Üretir:** menünün dördüncü sekmesi ve rozeti.
- **Sonra:** satır ilgili talep, cihaz veya bakım detayını açar.

## 2. Amaç

Kullanıcı kendisini ilgilendiren değişikliği kaçırmasın ve ilgili kayda tek dokunuşla ulaşsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/notifications.md` | "16. Bildirimler", "Metinlerin Türkçeleştirilmesi", "Hedef kayıt açılamazsa", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `notifications` okunur; okundu yapma `is_read` ve `read_at`'i günceller, silme satırı kalıcı kaldırır.
- Bildirimi uygulama üretmez (tetikleyici ve günlük iş).

### API

- `GET /notifications?page=&size=20&unread=`, `PATCH /{id}/read`, `POST /read-all`, `DELETE /{id}`.
- Silme isteği 6 saniye bekletilir; 404 "zaten silinmiş" sayılır.

## 4. Kısıtlar

- Ayrı bildirim detayı yoktur.
- "Geri al" silinen satırı sunucudan geri istemez; istek hiç gitmemiştir.
- Backend metni ham göründüğü yerde Türkçeye çevrilir, talep başlığına dokunulmaz.

### Roller ve yetkiler

- Üç rol de yalnızca kendi bildirimlerini görür, okur ve siler (`notificationList`, `notificationMarkRead`, `notificationDelete`).
- `ADMIN` başkasının bildirimini açamaz ve silemez: 404.
- Hedef kayıt role kapalıysa dokunma yalnızca okundu yapar.

### Güvenlik

- Alıcı her istekte token'dan belirlenir.
- Çıkışta bekleyen silme iptal edilir; başka hesapla istek gitmez.

## 5. Adımlar ve onay noktaları

1. Tarih bölümlü liste ve satır (`NotificationTile`).
2. "Tümü" ve "Okunmamış" çipleri.
3. Dokununca okundu yapma ve hedefe gitme.
4. "Tümünü okundu yap" onayı.
5. Kaydırarak ve menüden silme, "Geri al".
6. Uygulama arka plana geçince bekleyen silmenin gönderilmesi.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "16. Bildirimler" bölümündedir. Form yoktur.
- Çevrimdışıyken son kopya okunur; okundu yapma ve silme hata mesajı verir, satır geri döner.
- Erişilebilirlik: okunmamış satır "Okunmamış" diye okunur; silme kaydırma dışında menüde de vardır.

**Kodda geçen diğer metinler** ({…}: değişken): "Okuduğunuz bildirimler "Tümü" altında durur." · "Bildirim işlemleri"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `NotificationListScreen` | Ekran 16: Bildirimler. Her rol yalnızca kendi bildirimlerini görür (FR-41 - FR-45). |
| `NotificationTypeStyle` (extension) | Türün modül rengi ve ikonu (docs/modules/notifications.md "Türler"). Üyeler: `module`, `icon`. |
| `NotificationTile` | Bildirim satırı. Ayrı bir detay ekranı yoktur; ayrıntı ilgili kayıttadır. Üyeler: `NotificationTile({notification, now, onOpen, onMenu, onDelete})`, `notification`, `onOpen`, `onDelete`. <br>`now`: Göreli zaman buna göre yazılır. <br>`onMenu`: İkisi de internet yokken null: düğme pasif olur, satır kaymaz (FR-63). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/notifications/notification_list_screen_test.dart` | 25 | T08 yedi türün ikonu ve modülü, Türkçe metinler, önem etiketi (FR-41, NFR-04) · T08 okunmamış satır renk olmadan da ayırt edilir (FR-41, NFR-10) · T08 okunmamış zemininde yazı okunur (NFR-10, NFR-11) · T08 yükleniyor, hata ve "Tekrar dene" (NFR-01) · T08 boş durum rolüne göre, filtrede "Tümünü göster" (NFR-01) · T08 sekmeye yeniden girince ve uygulamaya dönünce liste yenilenir (FR-42) · T09 dokununca kayıt açılır, bildirim okundu olur; dönünce liste yerindedir (FR-43, FR-45) · T09 cihaz bildirimi cihazı açar, bağlantısız olan yalnızca okundu olur (FR-45) · T09 okundu isteği başarısızsa dokunmada mesaj yok, menüde var; satır okunmamış kalır (FR-43) · T09 okundu yaparken internet kesilirse mesaj çıkar, satır okunmamış kalır ve yazma işlemleri kapanır (FR-43, FR-63) · T09 menüden okundu yapma kaydı açmaz; "Okunmamış" filtresinde satır yerinde kalır (FR-43) · T09 bu sırada silinmiş bildirim listeden kalkar (FR-43) · T10 tümünü okundu: "Vazgeç" istek göndermez, onay gönderir (FR-43, NFR-08) · T10 tümünü okundu başarısızsa satırlar değişmez (FR-43) · ve 11 test daha |
| `test/providers/notification_list_provider_test.dart` | 1 | T05 çıkışta bekleyen silme gitmez, bildirim durur (FR-44) |
| `test/core/notification_text_test.dart` | 7 | T02 metinler Türkçeleşir, eskiyen gün sayısı atılır (FR-41) · T02 kullanıcının yazdığı talep başlığına dokunulmaz (FR-41) · T02 tanınmayan durum adı gösterilmez; tutmayan biçim ve boş metin olduğu gibi kalır (NFR-04) · T02 metin kalıpları veritabanındaki kaynakla aynıdır (FR-41) · T03 hedef: talep, cihaz veya yok; üç rolde (FR-45) · T05 numarası olmayan bakım bildirimi cihazı açar (FR-45) · T03 bağlantısı olmayan bildirim hiçbir yere gitmez (FR-45) |

- Golden: `bildirim-listesi-*.png`. Backend: `NotificationAuditIntegrationTest`.
- Emülatör: E1 - E5.

## 8. Öz denetim listesi

- [ ] "Geri al"dan sonra istek gidiyor mu? (Beklenen: hayır)
- [ ] Ham `OPEN -> IN_PROGRESS` görünüyor mu? (Beklenen: hayır)
- [ ] Rozet listeyle aynı mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Silinen kayıt sunucudaki sayfaları kaydırır | Sonraki sayfa kayıt sayısından hesaplanır |
| Süreç öldürülürse silme ulaşmaz | Bilinen sınır; bildirim yeniden görünür |

## 10. Sonuç ve sapmalar

- Emülatörde üç rolle denendi; 1651 numaralı bildirim kalıcı silindi (2026-12-28).
- Tarih bölümleri ve göreli zaman, görüntü onayından sonra eklendi.
- **Denenmeyen:** internet açıkken arka plana geçince silmenin ulaşması yalnızca testlidir.
