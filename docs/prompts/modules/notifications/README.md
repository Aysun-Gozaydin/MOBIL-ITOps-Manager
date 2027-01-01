# Prompt: Bildirim modülü

> Bildirim modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Bildirim listesi, okundu yapma, silme ve "Geri al", rozet, ilgili kayda gitme |
| Gereksinimler | FR-41 - FR-45 · K1 - K10, K18 |
| İsterler | R03, R05 - R08, R13, R14, R17 |
| Modül dokümanı | [`docs/modules/notifications.md`](../../../modules/notifications.md) |
| Adım ve commit'ler | Adım 11: `3d7cda4`, `3bc28da`, `46c0c49`, `86d77a3`, `469c612`, `54acbe8` |
| Günlük | [Kayıt 15](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`notification-list-screen.md`](../../screens/notification-list-screen.md) | Ekranlar | 4 |
| [`security/authorization.md`](../../security/authorization.md) | Rotaların ve düğmelerin yetkisi | 2 - 4 |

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

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-10, geri tuşu ve liste düzeltmeleri. 18 ekran, 741 mobil test, CI yeşil.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow` (sola kaydırma işlemi dahil), `ModuleBadge`, `StatusChip`, `showAppSheet`,
  `showUndoMessage`, `showConfirmDialog`, `SectionCard`, `CardAction`, `GradientHeader`, `InitialsAvatar`, `AppIllustration`,
  `NotificationBadgeProvider`, `SettingsProvider`, `ChangePasswordScreen`, iki tema, bildirim ve profil `AppAction`'ları. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/notifications`, `/profile` ve `/settings` `ComingSoonScreen` gösteriyor. Uygulama yalnızca telefonun temasını izliyor. Parola
  değiştirme ve çıkış "Diğer" sayfasında.
- **Backend:** Render'da canlı; gereken uçların hepsi hazır ve testli.

### Akış

- **Önce:** talep ve zimmet; bildirimi bu işlemler üretir. Rozet Adım 7'den beri vardır.
- **Üretir:** bildirim ekranı; ortak listede satır değiştirme, kaydırarak silme, "Geri al".
- **Sonra:** aynı adımda profil ve ayarlar (`../profile-settings/README.md`); bakım bildiriminin hedefi Adım 12'de bakım detayı olur.
- **İlişkiler:** `TICKET_*` talebi, `ASSET_ASSIGNED` ve garanti cihazı, `MAINTENANCE_*` bakımı açar.

## 2. Amaç

Kullanıcı kendisini ilgilendiren olayları görüp ilgili kayda gitsin, bildirimlerini okundu yapsın ve silsin.

- **FR:** FR-41 - FR-45 (zorunlu). Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** ayrı bir AC yoktur. Modülün kendi kriterleri: K1 - K10 ve K18 (`notifications.md`)
- **R:** R03, R05, R06, R07, R08, R13, R14, R17

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/notifications.md` | Tamamı. Alanlar, metinler, iş kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, P6 (kaydırma), iş kuralı 4 ("Geri al"), golden kuralları |
| `docs/modules/dashboard.md` | Rozet kuralları (iş kuralı 3 - 6), "Diğer" sayfası |
| `docs/02-functional-requirements.md` | FR-41 - FR-45, NFR'ler |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, telefonda saklanan veriler |
| `docs/05-ui-ux-guidelines.md` | Renk tablosu, geri bildirim, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Bildirimler" yetki tablosu |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/NotificationController.java`, `dto/NotificationDtos.java` | Yollar, alan adları |
| `service/NotificationService.java`, `repository/query/NotificationQueryRepository.java` | Okundu ve silme kuralları, sıra |
| `database/04_functions.sql`, `database/05_triggers.sql` (repo kökünde) | Bildirim metinlerinin biçimi |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

`notifications`: okundu alanları güncellenir, silinen satır kalıcı kalkar. Satırları uygulama eklemez; veritabanı tetikleyicileri ve günlük iş ekler.

### API

Beş istek: liste, okunmamış sayısı, tek okundu, tümü okundu, silme. Üretme ucu (`POST /notifications/generate`) mobilden çağrılmaz.

## 4. Kısıtlar

- Yalnızca Adım 11. Bakım, rapor ve kullanıcı ekranlarına, çevrimdışı okumaya geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- Yeni paket ve yeni ikon eklenmez.
- `POST /notifications/generate` ne koddan ne betikten çağrılır.
- Bildirimin `message` alanı ekranda doğrudan gösterilmez; `notificationText()` kullanılır.
- `AppListRow` ve `PagedListProvider` genişlerken cihaz, talep ve zimmet listelerinin testlerinde hiçbir beklenti değişmez.
- Beklentisi değişebilecek testler yalnızca şunlardır: "Diğer" sayfasındaki parola ve çıkış düğmelerini arayanlar, üç `ComingSoonScreen`
  sayfasını bekleyenler, Yardım'ın parola cevabı ve cihaz detayının 403 görünümü. Her biri bölüm 10'a yazılır.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır. Testler gerçek sunucuya istek atmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token, parola ve gerçek telefon numarası koda, çıktıya, teste veya dokümana girmez.
- Bulutta yalnızca üç demo hesabının kendi bildirimleri ve demo `EMPLOYEE`'nin telefonu değişir. **Demo parolası değiştirilmez.**

### Roller ve yetkiler

- Üç rol de **yalnızca kendi** bildirimlerini görür, okur ve siler.
- Yönetici başkasınınkine ulaşamaz; 404 alır.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): liste, sayı, tümü okundu Y Y Y · üretme Y N N (yalnızca `ADMIN`). Sahiplik: `NotificationAuditIntegrationTest.recipientDeletesOwnNotification`, `NotificationAuditIntegrationTest.othersCannotDeleteNotificationEvenAdmin`.

### Güvenlik

- Alıcı token'dan belirlenir; varlığı 403 yerine 404 ile gizlenir.
- Çıkıştan sonra bekleyen silme gönderilmez.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve
CI'ın yeşil olduğu görülür.

1. **Parça 1: Model, metin, hedef, repository (FR-41 - FR-45)**
   1. Bölüm 3'teki backend dosyalarını modül dokümanıyla karşılaştır.
   2. `app_notification.dart`, iki enum, `notification_text.dart`, `notification_target.dart`, dört yeni uç.
   3. Test: T01, T02, T03, T04.
2. **Parça 2: Bildirim listesi ve okundu (FR-41, FR-42, FR-43, FR-45)**
   1. `PagedListProvider`'a satır değiştirme, çıkarma ve geri koyma; `AppListRow`'a okunmamış görünümü ve satır menüsü.
   2. Liste provider'ı, ekran, filtre, tümünü okundu yapma, rozet, `/notifications` rotası; cihaz detayının 403 görünümü.
   3. Test: T07 (silme hariç), T08, T09, T10, T12, T13.
3. **Parça 3: Silme ve "Geri al" (FR-44)**
   1. Geciken silme isteği (uygulama arka plana geçince veya kapanınca hemen gider), kaydırma ve menü, hatada geri koyma, sonraki sayfanın hesabı.
   2. Golden G11; dört görüntünün her birine bak.
   3. Test: T05, T06, T11, T23, T07'nin silme kısmı.
4. **DUR 1:** Bildirim listesinin açık ve koyu telefon görüntüsünü, "Geri al" mesajını, test sayısını ve sapmaları göster. Onaysız Ayarlar'a geçme.
5. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın
   altındaysa **DUR** ve sor. Emülatör `-gpu host -dns-server 8.8.8.8` ile açılır.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`),
     `ahmet.yilmaz@itops.local` (`ADMIN`).
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: `uiautomator dump` → "Giriş yap" düğmesi ve parola alanı var mı bak → parola alanına
     dokun → listeyi yeniden al, odağın **parola alanında** olduğunu gör → ancak o zaman `source ~/.itops-env` ile
     `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz. Aynı hesapta iki giriş başarısız
     olursa **DUR** ve sor.
   - **E3'te** silinecek bildirimin #309 talebine ait olduğu, silmeden önce API'den okunarak doğrulanır. Birden fazla bildirim eksilirse **DUR** ve sor.
   - Bulunan her hata için önce testi yaz, sonra düzelt.
6. **Bitiş kontrolü (E9):** telefon eski değerinde, demo parolasıyla giriş yapılabiliyor, yalnızca bir bildirim silinmiş. Değilse önce bu düzeltilir.
7. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
8. **DUR 2:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 12'ye geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'te sayılanlar dışında).

### Ekran ve davranış

`NotificationListScreen` (`/notifications`) alt menünün dördüncü sekmesidir. Satır dokununca okundu olur ve ilgili kaydı açar; silme 6 saniye bekletilir. Dört durum, tarih bölümleri ve dakikada bir yenilenen göreli zaman vardır.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/app_notification.dart`, `enums.dart`; `lib/core/notification_text.dart`, `notification_target.dart`; `lib/repositories/notification_repository.dart` |
| 2 | `lib/providers/notification_list_provider.dart`, `notification_badge_provider.dart`, `paged_list_provider.dart`; `lib/screens/notifications/`; `lib/widgets/app_list_row.dart`; `lib/screens/assets/asset_detail_screen.dart`; `lib/core/app_router.dart`; `lib/main.dart` |
| 3 | `lib/providers/notification_list_provider.dart`; `lib/screens/notifications/`; `lib/widgets/app_list_row.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/golden/` |
| Görüntü | `docs/screenshots/adim11-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1'de görüntüler; emülatörde
senaryo başına sonuç; en sonda öz denetim cevapları ve denenmeyenler.

### Kod

Sınıflar: `NotificationRepository`, `NotificationListProvider`, `NotificationBadgeProvider`, `AppNotification`. Fonksiyonlar: `notificationText`, `notificationTarget`.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K10, K18
- **Otomatik testler:** T01 - T13, T22 - T24, G11; profil ve ayarların testleri `../profile-settings/README.md`'dedir. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-41 | K1, K2, K3 | T01, T02, T04, T08 | E1, E4 |
| FR-42 | K5 | T07 | E1, E3 |
| FR-43 | K4, K5 | T04, T07, T09, T10 | E1, E3 |
| FR-44, R03 | K6, K7, K8, K18 | T04, T05, T06, T11, T23 | E3, E5 |
| FR-45 | K4, K9 | T03, T09, T12 | E1, E2, E4 |
| R13, R14, R17 | K1, K11 | T03, T08, T17 | E1, E4 |
| NFR-01, NFR-02, NFR-05, NFR-09 - NFR-13 | K2, K8, K10, K17 | T06, T08, T13, T22, G11 - G13 | E4, E5, E8 |
| NFR-03, NFR-04 | K3, K12 | T02, T15, T18 | E1, E6 |
| NFR-08 | K5, K6 | T05, T10, T11 | E3 |

**Emülatörde kalıcı değişiklik:** bir bildirim silinir, okunan bildirimler okundu kalır. Telefon eski değerine döner, parola hiç değişmez. Başarılı
parola değişimi yalnızca otomatik testle (T20) doğrulanır.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, metin biçimleri ve kurallar backend dosyalarıyla karşılaştırıldı mı?
- [x] "OPEN", "IN_PROGRESS" gibi ham ad, ISO tarih veya "gün kaldı" herhangi bir satırda görünüyor mu? (Beklenen: hayır)
- [x] Talep başlığı metin düzenlemesinden etkileniyor mu? (Beklenen: hayır)
- [x] "Geri al"dan sonra silme isteği gidiyor mu? (Beklenen: hayır)
- [x] 6 saniye dolmadan uygulama kapatılınca silme isteği hemen ve bir kez gidiyor mu?
- [x] Silme başarısız olunca kullanıcı bunu görüyor mu?
- [x] Silmeden sonra kaydırınca atlanan bildirim var mı? (Beklenen: hayır)
- [x] Rozet sayısı listedeki okunmamış sayısıyla aynı mı? Emülatördeki sayılar kaç?
- [x] Cihaz, talep ve zimmet listelerinin testleri beklentisi değişmeden geçti mi?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] Modül dokümanı ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] Demo `EMPLOYEE`'nin telefonu eski değerinde mi, demo parolası geçerli mi, silinen bildirim bir mi? (Beklenen: evet; evet; evet)
- [x] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [x] Gizli bilgi, gerçek telefon veya sahte veri `lib/`, `test/` ve dokümanlara girdi mi? (Beklenen: hayır)
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Silinen kayıt sunucudaki sayfaları kaydırır | Bir bildirim hiç görünmez | Sonraki sayfa kayıt sayısından hesaplanır; T06 |
| Uygulama 6 saniye dolmadan arka plana geçer veya kapanır | Silme kaybolur, bildirim geri gelir | Bekleyen istek `onHide` ve `onDetach` anında hemen gönderilir (iş kuralı 10); T23, E3 |
| Aynı silme iki kez gönderilir (arka plan ve süre) | Gereksiz istek, 404 | Gönderilen istek bekleyenlerden çıkarılır; T23 |
| İstek yoldayken Android süreci öldürür | Silme ulaşmayabilir | Bilinen sınır; bildirim sonraki açılışta görünür, yanlış "silindi" kaydı oluşmaz |
| Bekleyen silme sırasında liste yenilenir | Silinen satır yeniden belirir | Bekleyen numara gelen listeden çıkarılır; T05 |
| Aynı `Dismissible` satır ağaçta kalır | Flutter hata verir | Satır, kaydırma bitince listeden çıkarılır; T11 |
| Metin biçimi backend'de değişir | Ham metin görünür | Tutmayan biçim aynen gösterilir; T02 biçimleri SQL'den alır |
| Metin düzenleme talep başlığını bozar | Kullanıcının yazısı değişir | Düzenleme türe göre yapılır; T02 |
| `AppListRow` ve `PagedListProvider` değişir | Üç liste geriler | Mevcut testler değişmeden geçer |
| Rozet cevabı geç gelir | Eski sayı yazılır | İstek sırası korunur; T07 |
| Denemede başka bildirim silinir | Demo verisi eksilir | Numara API'den doğrulanır; E3, E9 |
| Render uykuda | İlk istek 75 sn sürebilir | Denemeden önce sunucu uyandırılır |
| 28 Aralık'a sığmaz | Adım 12 kayar | Parça 1-5 önce biter; yeni Yardım soruları ve Ayarlar'daki tanıtım satırı ertelenebilir, ertelenirse yazılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-27 ve 28. `3bc28da` (dokümanlar), `46c0c49` (model, metin, uçlar), `86d77a3` (liste, okundu, rozet), `469c612`
  (silme, "Geri al"), `54acbe8` (DUR 1 rötuşları), `e1d68ac` (Ayarlar, tema), `2d7dc26` (Profil, Yardım) ve kapanış commit'i.
- **Test sonucu:** 846 test geçti (52 golden), analiz 0 sorun, CI yeşil (mobil 794, backend 228). Emülatör denemesinden sonra kod değişmedi.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol; 2026-12-28)

| No | Sonuç |
|---|---|
| E0 | Toplam / okunmamış: çalışan 12 / 6, BT 25 / 4, yönetici 6 / 6. Telefon yalnızca bellekte tutuldu |
| E1 | Geçti; rozet 6, liste Türkçe; #309 bildirimi talebi açtı, dönünce rozet 5, sunucuda da 5 |
| E2 | Geçti; "Bu cihaz şu anda size zimmetli değil." ve "Geri dön" |
| E3 | Geçti, sırası değişti (aşağıda). Süre dolunca 1651 sunucudan silindi; "Geri al"dan 8,5 sn sonra kayıt sunucuda ve satır aynı yerde; "Vazgeç" sayıyı değiştirmedi, onaydan sonra 0 |
| E4 | Geçti; BT'nin 25 bildirimi iki sayfada, sunucuyla aynı sırada; "Önemli" ve "Acil" etiketleri; yöneticinin tarihleri Türkçe, gün sayısı yok; bakım bildirimi cihazı açtı |
| E5 | Geçti; internetsiz silmede satır döndü ve nedeni yazdı; liste hatası "Tekrar dene" ile düzeldi |
| E8 | Geçti; koyu tema yeniden açılışta sürdü (video kareleriyle bakıldı, beyaz parlama yok), telefon koyuyken "Açık", "Sistem", çıkıştan sonra aynı tema; 800 dp, yatay, animasyonsuz (koyu temada) |
| E9 | Geçti; telefon birebir aynı, parola geçerli, silinen bildirim bir (1651), yeni bildirim yok |

- **Sapmalar (ne değişti, neden):**
  - `assetTag` ve `readAt` modele alınmadı: ekranda kullanılmıyorlar. `notifications.md` güncellendi.
  - Yardım testinde yalnızca parola cevabı değil, **beklenen soru listesi de** değişti: dört yeni soru eklendi. Bölüm 4 bunu saymamıştı.
  - DUR 1'den sonra kullanıcının isteğiyle tarih bölümleri, göreli zaman ve satır ayracı eklendi (K19, T24).
  - Bölüm 4'te sayılan diğer beklentiler planlandığı gibi değişti: "Diğer"deki iki düğme, `ComingSoonScreen`, cihaz detayının 403 görünümü.
  - **E3'ün sırası:** ekran okuma aracı "Geri al" görünürken 5 saniyeden uzun sürdü, betik düğmeye yetişemedi ve planlanan tek silme, denemenin
    başında süre dolarak gerçekleşti. İkinci bir kalıcı silme yapılmadı: "Geri al" önce internetsiz prova edildi, sonra internetle başka bir #309
    bildiriminde denendi; arka plana geçme yalnızca internetsiz denendi.
- **Bulunan ve düzeltilen hatalar:** emülatörde düzeltme gerektiren hata çıkmadı. Görüntü incelemesinde (DUR 1) filtre düğmeleri sola alındı.
- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (T01 - T24, G11 - G13).
  - Alanlar ve metin biçimleri backend ile karşılaştırıldı mı? Evet; bulutta üç rolle de görüldü.
  - Ham ad, ISO tarih veya "gün kaldı" görünüyor mu? Hayır (T02, E1, E4). Talep başlığı etkileniyor mu? Hayır (T02, E4).
  - "Geri al"dan sonra istek gidiyor mu? Hayır (T05, E3).
  - 6 saniye dolmadan uygulama kapanınca istek hemen ve bir kez gidiyor mu? Testte evet (T23). Emülatörde hemen denendiği yalnızca internetsiz görüldü.
  - Silme başarısız olunca kullanıcı görüyor mu? Evet (T05, E5). Kaydırınca atlanan var mı? Hayır (T06); E4'te silme olmadan 25'in 25'i görüldü.
  - Rozet listeyle aynı mı? Evet: çalışan 6 → 5 → 4 → 3 → 2 → 0, BT 4 → 3, yönetici 6 → 5; sunucu sayılarıyla aynı.
  - Cihaz, talep ve zimmet listelerinin testleri değişmeden geçti mi? Evet. `backend/` veya `database/` değişti mi? Hayır.
  - Modül dokümanları ile kod aynı mı? Evet, farklar yukarıda.
  - Gizli bilgi, gerçek telefon veya sahte veri girdi mi? Hayır; eski telefonun göründüğü görüntü repoya konmadı.
- **Denenmeyenler:** internet açıkken arka plana geçince silmenin sunucuya ulaşması (yalnızca T23), başarılı parola değişimi (yalnızca T20),
  yatay (golden'da tablet var), hatırlatmanın yeniden oluşması, gerçek telefon, ekran okuyucu.
- **Kalıcı değişiklik:** 1651 silindi; çalışanın bütün, BT'nin ve yöneticinin birer bildirimi okundu oldu.
- **Güncellenen dokümanlar:** `07`, `modules/notifications.md`, `profile-settings.md`, `dashboard.md`, `design-system.md`, `03`, `PROMPT_LOG.md`, `CLAUDE.md`.
