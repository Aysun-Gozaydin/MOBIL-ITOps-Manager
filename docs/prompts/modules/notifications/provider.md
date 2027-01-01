# Prompt: Bildirim · Durum yönetimi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Bildirim listesi, geciktirilmiş silme ve rozet |
| Gereksinimler | FR-41 - FR-44 · NFR-02, NFR-08, NFR-09 |
| Dokümanlar | [`docs/modules/notifications.md`](../../../modules/notifications.md) |
| Dosyalar | `lib/providers/notification_list_provider.dart`, `lib/providers/notification_badge_provider.dart` |
| Commit'ler | `83a5978`, `86d77a3`, `469c612`, `28d0430` |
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

Liste ekranla, rozet uygulama boyunca yaşar. İkisi aynı sayıyı göstermek zorundadır.

### Akış

- **Önce:** `repository.md`, `PagedListProvider`, `AuthProvider`.
- **Üretir:** iki provider.
- **Sonra:** ekranlar bu durumu dinler (`screens/`).

## 2. Amaç

"Geri al" gerçek olsun; rozet ve liste hiç ayrışmasın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/notifications.md` | "İş kuralları" |

### Veri

- Bekleyen silme (`pendingDelete`) yalnızca bellektedir.

### API

- Silme isteği süre dolunca, ikinci silmede veya uygulama arka plana geçince gider.

## 4. Kısıtlar

- Provider ekran (`BuildContext`) ve HTTP bilmez; rol kararını `permissions.dart` verir.
- Kapandıktan sonra gelen cevap hata vermez, geç gelen eski cevap yok sayılır.
- Aynı silme iki kez gitmez.
- Sonraki sayfa, silinenlerden sonra sayfa numarasından değil kayıt sayısından hesaplanır.

### Roller ve yetkiler

- Üç rolde aynıdır.

### Güvenlik

- Çıkışta bekleyen silme gönderilmez; başka oturumun token'ıyla istek gitmez.
- Parola değişimi zorunluyken rozet istek atmaz.

## 5. Adımlar ve onay noktaları

1. Liste ve "Okunmamış" süzgeci.
2. `markRead`, `markAllRead` ve rozetin cevaptan güncellenmesi.
3. `delete`, `undoDelete`, `commitPendingDelete`.
4. Rozet: oturumu dinleme, `refreshAll`.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- `status` (`ViewStatus`) ekranın dört durumunu belirler: `loading` iskelet, `error` mesaj ve "Tekrar dene", `empty` açıklama, `data` içerik.
- Yazma sürerken yalnızca ilgili düğme kilitlenir; yenileme hatasında eski veri kalır.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `NotificationListProvider` | Bildirim listesinin durumu (FR-41, FR-43, FR-44). Kendi işlemlerimiz listeyi baştan yüklemez.  Backend silineni geri getiremez. Üyeler: `NotificationListProvider({repository, _badge, onDeleteFailed, cache})`, `unreadOnly`, `pendingDelete`, `isFiltered`, `idOf(item)`, `setUnreadOnly(value)`, `fetchSlice(cursor)`. <br>`onDeleteFailed`: Silme isteği başarısız oldu, satır yerine kondu. <br>`markRead(item)`: Okundu yapar (FR-43). Hata döner, satır o zaman okunmamış kalır. <br>`markAllRead()`: Hepsini okundu yapar (FR-43). <br>`delete(item)`: Satırı hemen kaldırır, isteği geciktirir (FR-44). Bekleyen başka silme varsa o şimdi gider. <br>`undoDelete()`: "Geri al": istek hiç gitmez, satır yerine döner. <br>`commitPendingDelete()`: Bekleyen silmeyi beklemeden gönderir: süre dolunca, yeni silmede ve uygulama görünmez olunca. Bekleyen yoksa bir şey yapmaz, bu yüzden aynı silme iki kez gitmez. |
| `NotificationBadgeProvider` | Menüdeki okunmamış bildirim sayısı (FR-42). Uygulama açık kaldıkça yaşar, oturumu dinler. Yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır. Üyeler: `NotificationBadgeProvider({repository, _auth})`, `unread`. <br>`reloads`: Bildirim listesinin yenilenmesi gereken anlar (`refreshAll`). <br>`refreshAll()`: Bildirimler sekmesine girilince ve uygulama arka plandan dönünce: sayı ve açık liste tazelenir. <br>`follow(request)`: Okundu yapma isteğinin cevabı kalan sayıyı taşır; sayı için ayrıca istek gitmez (FR-43). İsteğin hatası çağırana döner. <br>`refresh()`: Sayıyı yeniden alır. Oturum yoksa veya parola değişimi zorunluysa istek atmaz. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/providers/notification_list_provider_test.dart` | 1 | T05 çıkışta bekleyen silme gitmez, bildirim durur (FR-44) |
| `test/providers/notification_badge_provider_test.dart` | 9 | T10 oturum açılınca sayı alınır, çıkışta sıfırlanır (FR-42) · T10 hata sessizdir, son sayı kalır (FR-42) · T10 önceki oturumdan geç gelen cevap yok sayılır (FR-42) · T10 geç gelen eski cevap yeni sayının yerine geçmez (FR-42) · T10 parola zorunluyken istek atılmaz, sonra alınır (FR-04) · T07 okundu cevabındaki sayı yazılır, ek istek gitmez; süren eski istek onu ezmez (FR-42, FR-43) · T07 okundu isteğinin hatası çağırana döner, sayı kalır (FR-42) · sekmeye girince liste ve sayı birlikte yenilenir (FR-42) · kapandıktan sonra gelen cevap hata vermez |

## 8. Öz denetim listesi

- [ ] "Geri al" satırı aynı yere koyuyor mu?
- [ ] Başarısız silmede satır dönüyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Rozet cevabı geç gelir | İstek sırası korunur |
| Süreç öldürülür | Bilinen sınır; bildirim yeniden görünür |

## 10. Sonuç ve sapmalar

- Adım 11'de yazıldı. İnternet açıkken arka planda gönderme yalnızca testlidir.
