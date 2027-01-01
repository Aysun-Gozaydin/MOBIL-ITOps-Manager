# Prompt: Bildirim · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Bildirim modeli, metni ve hedefi |
| Gereksinimler | FR-41, FR-45 · NFR-04 |
| Dokümanlar | [`docs/modules/notifications.md`](../../../modules/notifications.md) |
| Dosyalar | `lib/models/app_notification.dart`, `lib/core/notification_text.dart`, `lib/core/notification_target.dart` |
| Commit'ler | `46c0c49`, `a70998c`, `28d0430` |
| Günlük | Kayıt 15 |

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

<!-- ortak: docs/modules/notifications.md#Veri modelleri -->
### Veri modelleri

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
<!-- /ortak -->

<!-- ortak: docs/modules/notifications.md#İş kuralları -->
### İş kuralları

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
<!-- /ortak -->

## 1. Rol ve bağlam

Sunucunun metni ham değer taşıyabilir ("OPEN -> IN_PROGRESS"). Çeviri ve hedef seçimi ekrandan ayrı iki dosyadadır.

### Akış

- **Önce:** `TicketStatus` ve diğer enum'lar, `permissions.dart`.
- **Üretir:** `AppNotification`, `notificationText`, `notificationTarget`.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Her bildirim Türkçe okunsun ve rolün açabildiği doğru kayda gitsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/notifications.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `AppNotification` = `notifications` satırı.

### API

- `GET /notifications` satırı. `assetTag` ve `readAt` ekranda kullanılmadığı için okunmaz.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse hata olur. İki enum bilerek istisnadır: bilinmeyen `type` `general`, bilinmeyen `severity` `info` sayılır; yeni bir tür bütün listeyi açılmaz yapmasın.
- Biçim tutmazsa metin olduğu gibi gösterilir; kullanıcının yazdığı talep başlığı değiştirilmez.

### Roller ve yetkiler

- Hedef role göre seçilir: `EMPLOYEE` bakım bildirimi almaz, açamayacağı kayda yönlendirilmez (`null`).

### Güvenlik

- Bilinmeyen tür hata değildir; "Genel" görünümüyle gösterilir.

## 5. Adımlar ve onay noktaları

1. `NotificationType`, `NotificationSeverity` ve model.
2. Türe göre metin düzenleme: durum adları, tarih, gün sayısı.
3. Hedef adres.

Metin biçimi SQL'deki ile aynı değilse **DUR** ve sor.

| Enum | Değer (API) ve ekrandaki adı |
|---|---|
| `NotificationType` | `TICKET_ASSIGNED` · `TICKET_STATUS_CHANGED` · `ASSET_ASSIGNED` · `MAINTENANCE_UPCOMING` · `MAINTENANCE_OVERDUE` · `WARRANTY_EXPIRING` · `GENERAL` |
| `NotificationSeverity` | `INFO` · `WARNING` · `CRITICAL` |

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "^Talep durumu: (\S+) -> (\S+)$" · "^(.+ garantisi ){…}( tarihinde bitiyor) \\(-?\\d+ gün kaldı\\)\\.\$" · "^(.+ için bakım ){…}( tarihinde planlı)\\.\$" · "^(.+ için bakım ){…}( tarihinde yapılmalıydı) \\(-?\\d+ gün gecikme\\)\\.\$" · "Talebinizin durumu değişti."

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AppNotification` | Kullanıcının bir bildirimi: backend `NotificationItem` (FR-41). Flutter'ın kendi `Notification` sınıfıyla karışmasın diye bu ad seçildi. Üyeler: `AppNotification({id, type, severity, title, isRead, createdAt, message, assetId, ticketId, maintenanceId})`, `id`, `type`, `severity`, `title`, `assetId`, `ticketId`, `maintenanceId`, `isRead`, `createdAt`, `asRead()`. <br>`toCacheJson()`: Telefondaki kopya (FR-63). Bütün alanları satırda veya ilgili kayda giderken kullanılır. <br>`message`: Sunucudan gelen ham metin. Ekranda `notificationText()` ile gösterilir. |
| `notificationText(notification)` | Düzenleme türe göre yapılır: talep başlığı gibi kullanıcının yazdığı metne dokunulmaz. Beklenen biçim tutmazsa metin olduğu gibi döner. |
| `notificationTarget(notification, role)` | Bildirime dokununca açılacak adres (FR-45). Bağlantı yoksa veya rol o ekranı açamıyorsa null.  Bakım bildirimi cihazı da taşır; bakım numarası yoksa veya rol bakımı göremiyorsa cihaz açılır. |

**Ayrıntı adları.** `notificationText` metindeki durum adını ve tarihi düzenli ifadeyle bulur (`match`); biçim tutmazsa metin aynen kalır. Durum bildiriminde eski durum `from` adıyla okunur.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/app_notification_test.dart` | 4 | T01 dolu ve boş bağlantılar okunur (FR-41, FR-45) · T01 bilinmeyen tür ve önem listeyi bozmaz (FR-41) · T01 zorunlu alan eksikse hata olur (FR-41) · T01 okundu kopyası yalnızca okunmayı değiştirir (FR-43) |
| `test/core/notification_text_test.dart` | 7 | T02 metinler Türkçeleşir, eskiyen gün sayısı atılır (FR-41) · T02 kullanıcının yazdığı talep başlığına dokunulmaz (FR-41) · T02 tanınmayan durum adı gösterilmez; tutmayan biçim ve boş metin olduğu gibi kalır (NFR-04) · T02 metin kalıpları veritabanındaki kaynakla aynıdır (FR-41) · T03 hedef: talep, cihaz veya yok; üç rolde (FR-45) · T05 numarası olmayan bakım bildirimi cihazı açar (FR-45) · T03 bağlantısı olmayan bildirim hiçbir yere gitmez (FR-45) |

## 8. Öz denetim listesi

- [ ] Ham API değeri veya ISO tarih ekranda kalıyor mu? (Beklenen: hayır)
- [ ] Talep başlığı değişiyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Backend metni değişir | Test biçimleri SQL'den alır; tutmayan metin aynen görünür |

## 10. Sonuç ve sapmalar

- Adım 11'de yazıldı. Bakım bildiriminin hedefi Adım 12'de cihazdan bakım detayına döndü.
