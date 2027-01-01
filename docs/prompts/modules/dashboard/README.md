# Prompt: Ana sayfa, menü ve navigasyon modülü

> Ana sayfa, menü ve navigasyon modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Role göre menü, rota koruması, ana sayfa özeti, okunmamış rozeti |
| Gereksinimler | FR-09 - FR-12, FR-42; sonradan FR-72 - FR-74, FR-76 · AC-05, AC-14, AC-29, AC-31 · R06 - R08, R13, R14, R16, R17 |
| Dokümanlar | [`docs/modules/dashboard.md`](../../../modules/dashboard.md) |
| Dosyalar | `lib/models/dashboard_summary.dart`, `lib/core/permissions.dart`, `lib/core/app_menu.dart`, `lib/core/app_router.dart`, `lib/widgets/app_scaffold.dart`, `lib/providers/dashboard_provider.dart`, `lib/providers/notification_badge_provider.dart`, `lib/repositories/report_repository.dart`, `lib/repositories/notification_repository.dart`, `lib/screens/home/home_screen.dart`, `lib/screens/more/more_screen.dart`, `docs/modules/dashboard.md` |
| Commit'ler | Adım 7: `5930083` (prompt), `2bef878`, `958b747`, `83a5978`, `db9fd9d`; kendiliğinden yenileme `df1ac2f`, `a74921d`, `c3230e8`; geri tuşu `12d9302` |
| Günlük | [Kayıt 9](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`home-screen.md`](../../screens/home-screen.md), [`more-screen.md`](../../screens/more-screen.md) | Ekranlar | 4 |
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

<!-- ortak: modules/dashboard/module-context.md -->
### Ana sayfada kim ne görür?

| İşlem | Uç (`/api/v1`) | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|---|
| R: kendi özeti | `GET /reports/me` | `reportOwn` | ✔ | ✔ | ✔ |
| R: kurum özeti | `GET /reports/overview` | `reportOverview` | ✔ | ✔ | ✖ 403 |
| R: okunmamış bildirim sayısı | `GET /notifications/unread-count` | `notificationList` | Kendi | Kendi | Kendi |

Uç `can(role, AppAction.reportOverview)` ile seçilir; `EMPLOYEE` için `/reports/overview` hiç çağrılmaz. Modül yalnızca okur: ekleme, güncelleme ve silme yoktur. Backend'de `SecurityConfig` rolü denetler,
`/reports/me` kullanıcı numarasını istekten değil token'dan alır; başkasının özeti istenemez.

### Ana sayfanın verisi

Hepsi `count(*)` sonucudur, `null` gelmez. Eksik alan 0 sayılmaz, hata olur.

| `GET /reports/me` alanı | Tablo ve koşul |
|---|---|
| `myAssets` | `assignments`: çalışan benim, `returned_at` boş |
| `pendingAcknowledgements` | Bunlardan `acknowledged_at` boş olanlar |
| `myOpenTickets` | `support_tickets`: açan benim, durum `OPEN`, `IN_PROGRESS`, `WAITING` |
| `myTotalTickets` | Açtığım bütün talepler |
| `assignedOpenTickets`, `assignedMaintenance`, `unreadNotifications` | Gelir, ana sayfada okunmaz |

| `GET /reports/overview` → `summary` alanı | Tablo ve koşul |
|---|---|
| `totalAssets` | `assets`, emekli hariç |
| `availableAssets`, `assignedAssets`, `maintenanceAssets`, `faultyAssets` | `assets.status` |
| `activeAssignments`, `pendingAcknowledgements` | Açık zimmetler; onay bekleyenler |
| `openTickets`, `urgentOpenTickets`, `unassignedTickets` | Açık talepler; önceliği `HIGH` / `CRITICAL`; atanmamış |
| `overdueMaintenance`, `upcomingMaintenance` | `PLANNED` bakımlar; tarihi geçmiş; 30 gün içinde |

### Ana sayfanın API örnekleri

```json
{"myAssets": 2, "pendingAcknowledgements": 1, "myOpenTickets": 1, "myTotalTickets": 4, "assignedOpenTickets": 0, "assignedMaintenance": 0, "unreadNotifications": 3}
```

`GET /reports/overview` (kullanılan kısım; dıştaki `openTickets` bir listedir, sayı `summary` içindedir):

```json
{"summary": {"totalAssets": 148, "availableAssets": 60, "assignedAssets": 75, "maintenanceAssets": 8, "faultyAssets": 5, "activeAssignments": 80, "pendingAcknowledgements": 4,
 "openTickets": 30, "urgentOpenTickets": 9, "unassignedTickets": 6, "overdueMaintenance": 3, "upcomingMaintenance": 12},
 "ticketTrend": [{"month": "2026-12", "opened": 24, "resolved": 20}]}
```

`GET /notifications/unread-count` → `{"unread": 3}`. Hatalar: 401 ve 403; hatalı giriş alanı olmadığı için 400 ve 409 yoktur.

### Ana sayfanın dosyaları

| Katman | `lib/` altındaki dosyalar |
|---|---|
| Model | `models/dashboard_summary.dart` (`MySummary`, `OrgSummary`) |
| Repository | `repositories/report_repository.dart` (`fetchMySummary`, `fetchOrgSummary`), `notification_repository.dart` |
| Provider | `providers/dashboard_provider.dart` (`DashboardProvider`), `notification_badge_provider.dart` |
| Ekran | `screens/home/home_screen.dart`, `home_content.dart`, `widgets/home_header.dart`, `summary_cards.dart`, `stat_card_grid.dart` |
| Menü ve rota | `core/permissions.dart`, `core/app_menu.dart`, `core/app_router.dart`, `widgets/app_scaffold.dart` |
| Backend | `ReportController`, `ReportService`, `ReportQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/dashboard.md#İş kuralları -->
### İş kuralları

1. Menü, rota ve ana sayfa içeriği yalnızca `permissions.dart` üzerinden belirlenir. Ekranda `role == ...` yazılmaz.
2. Ana sayfanın ucu `can(role, reportOverview)` ile seçilir: evet ise `/reports/overview`, hayır ise `/reports/me`. `EMPLOYEE`
   için `/overview` hiç çağrılmaz.
3. Okunmamış sayısı şu anlarda alınır: oturum açılınca (açılıştaki geri yükleme dahil), ana sayfa yenilenince, Bildirimler
   sekmesine girilince ve uygulama arka plandan dönünce. Sürekli sorgulama yapılmaz; pil ve uyuyan sunucu gereksiz yorulmaz.
4. Rozet yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır.
5. Çıkışta rozet sıfırlanır. Eski kullanıcının geç gelen cevabı yeni oturumda gösterilmez.
6. Parola değişimi zorunluyken menü ve rozet yüklenmez (backend bu uçlara 403 döner).
7. Kullanıcı ana sayfayı aşağı çekerek yenilerken hata olursa eski sayılar ekranda kalır, hata SnackBar'da gösterilir.
8. Kayıt değişikliğini repository'ler haber verir (`changes`; listelerin kullandığı bildirimle aynı). Yeni modül kendi
   repository'sini ana sayfaya bağlar. Zamanlayıcı veya sürekli sorgulama yoktur.
9. Kendiliğinden yenileme yalnızca özet ucunu çağırır, rozeti istemez (kural 3'teki "yenilenince" aşağı çekmedir): kullanıcının
   kendi işlemi bildirimi çoğunlukla başkasına üretir.

**Bilinen sınırlar**

- Admin bir kullanıcının rolünü değiştirirse backend yeni rolü hemen uygular, mobil menü ise uygulama yeniden açılınca veya
  yeniden giriş yapılınca değişir. Arada yetkisiz istek 403 alır, veri sızmaz.
- Başka bir kullanıcının yaptığı değişiklik kendiliğinden görünmez; aşağı çekince gelir. Sunucu telefona haber göndermez.
- Uygulama açıkken sunucu uyursa ilk istek 20 sn sınırına takılabilir (`03`) ve "Tekrar dene" görünür.
<!-- /ortak -->

## 1. Rol ve bağlam

Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Flutter temeli (Adım 5), giriş, kayıt, parola ve oturum (Adım 6).
- **Hazır:** `can()`, `AsyncView`, `AuthProvider`, `redirectFor`'un oturum kuralları.
- **Henüz yok:** menü, bölümler ve gerçek ana sayfa; girişten sonra geçici sayfa açılıyor.

### Akış

- **Önce hazır olmalı:** oturum ve yetki dosyası.
- **Bu modül üretir:** bütün modüllerin içine yerleştiği kabuk: alt menü, yan ray, "Diğer", rota koruması, ana sayfa.
- **Sonraki adım:** cihazlar (Adım 8). Her modül kendi ekranını `_sectionRoute`'a, `changes` bildirimini ana sayfaya bağlar.
- **İlişkiler:** kartlar ilgili listeyi süzülmüş açar; rozet bildirimlerden gelir.

## 2. Amaç

Her rol yalnızca kendi bölümlerini görsün; ana sayfa buluttaki gerçek sayıları göstersin ve ilgili listeye götürsün.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/dashboard.md` | "İş kuralları" |
| `docs/modules/auth.md` | `redirect` tablosu, çıkış ve parola ekranı |
| `docs/03` | Katmanlar, "Durum yönetimi", "Tek merkezi yetki dosyası" |
| `docs/05` | "Geçiş kuralları", "Role göre menü", responsive kurallar |
| `docs/06` | Yetki tablosu |
| Backend `ReportController`, `NotificationController` | Özet ve okunmamış sayısı; yalnızca okunur |

### Veri

Modül hiçbir tabloya yazmaz. `MySummary` kişinin, `OrgSummary` kurumun backend'de hesaplanmış sayılarıdır. Eksik alan 0 sayılmaz, hata olur.

### API

Üç istek: `GET /reports/me`, `GET /reports/overview` (`summary` nesnesi), `GET /notifications/unread-count`. Ana sayfa role göre ilk ikisinden yalnızca birini atar.

## 4. Kısıtlar

- Ekranda `role == ...`, sabit renk ve rastgele ölçü yazılmaz.
- Rol için ayrı menü listesi yazılmaz; ortak liste `can()` ile süzülür.
- `flutter_localizations` dışında paket eklenmez; backend değişmez.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır.

### Roller ve yetkiler

- `ADMIN`, `IT_STAFF`: kurum özeti ve bütün iş bölümleri; `EMPLOYEE`: kişisel özet, "Cihazlarım", "Taleplerim", "Zimmetlerim".
- Alt menü üç rolde beş sekmedir; "Diğer"in içeriği role göre değişir.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): `GET /reports/me` Y Y Y · `GET /reports/overview` Y Y N · okunmamış sayısı üçünde de yalnızca kendi bildirimleri.

### Güvenlik

- Yetkisiz veya tanımsız adres `/home`'a, oturum yoksa `/login`'e döner; `/assetsx` gibi benzer adres o bölüm sayılmaz.
- Menünün gizlenmesi güvenlik sayılmaz; karar backend'indir.
- Çıkışta rozet sıfırlanır; önceki oturumdan geç gelen cevap yok sayılır.

## 5. Adımlar ve onay noktaları

1. **Parça 1: modeller ve repository'ler (FR-10, FR-11, FR-42).** `MySummary`, `OrgSummary`, üç istek. Beklenmeyen cevap `AppException.server` olur. Test: T01, T02.
2. **Parça 2: yetki, menü, navigasyon (FR-09).** `AppSection`, `canOpen`, `bottomMenuFor`, `moreMenuFor`; `StatefulShellRoute.indexedStack`; 600 dp altında `NavigationBar`, üstünde `NavigationRail`; "Diğer"; Türkçe yerelleştirme. Test: T03, T04, T11, T13, T14.
3. **Parça 3: ana sayfa ve rozet (FR-10 - FR-12, FR-42).** `DashboardProvider`, `NotificationBadgeProvider`, kartlar (2 / 3 / 4 sütun), yenileme, rozet "99+". Test: T05 - T10, T12.
4. **Emülatör:** E1 - E6, üç rolle bulut backend'iyle; parolaları kullanıcı girer.

Doküman ile kod çelişirse **DUR** ve sor. Her parça kendi testleriyle biter; `flutter analyze` ve `flutter test` temizse commit'lenir.

### Ekran ve davranış

| Sayfa | Rota | Dosyası |
|---|---|---|
| `HomeScreen` | `/home` | [`home-screen.md`](../../screens/home-screen.md) |
| `MoreScreen` | `/more` | [`more-screen.md`](../../screens/more-screen.md) |

Kart hedefi alt menüdeyse o sekmeye geçilir, değilse sayfa üstte açılır. Yenileme hata verirse eski sayılar kalır ve mesaj çıkar. Uyarı kartı yalnızca bekleyen teslim varken en üsttedir.

**Kodda geçen diğer metinler** ({…}: değişken): "Zimmetli cihazın durumu, iade alınınca değişir" · "Durum, bakım kaydı kapatılınca değişir" · "Emekli cihazın durumu değiştirilemez" · "Bakımdaki cihaz devredilemez" · "Arızalı cihaz devredilemez" · "Bu cihaz şu anda devredilemez" · "\n— Kapanış notu: " · "Bakımlar" · "Kullanıcılar" · "Hakkında" · "{…}?assetId={…}${ticketId == null ? " · "Kurumda henüz kayıt yok" · "Üzerinize kayıtlı cihaz veya talep yok"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve `test/` altında aynı klasör yapısındaki karşılıkları.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MySummary` | Kullanıcının kendi özeti: `GET /reports/me` (FR-10). Üyeler: `MySummary({assets, pendingAcknowledgements, openTickets, totalTickets})`, `isEmpty`. <br>`assets`: İade edilmemiş zimmetlerim. <br>`pendingAcknowledgements`: Teslimini henüz onaylamadığım zimmetler (`assets` içindedir). <br>`openTickets`: Açtığım, henüz çözülmemiş talepler. <br>`totalTickets`: Açtığım bütün talepler. |
| `OrgSummary` | Kurum özeti: `GET /reports/overview` cevabındaki `summary` nesnesi (FR-11). Üyeler: `OrgSummary({totalAssets, availableAssets, assignedAssets, maintenanceAssets, faultyAssets, activeAssignments, pendingAcknowledgements, openTickets, urgentOpenTickets, unassignedTickets, overdueMaintenance, upcomingMaintenance, openedPerMonth})`, `availableAssets`, `assignedAssets`, `maintenanceAssets`, `faultyAssets`, `openTickets`, `unassignedTickets`, `isEmpty`. <br>`OrgSummary.fromOverview(json)`: Cevabın tamamı: sayılar `summary`, aylık seri `ticketTrend` içindedir. Dıştaki `openTickets` listedir, sayıyla karıştırılmaz. <br>`totalAssets`: Emekli cihazlar hariç. <br>`activeAssignments`: Kapanmamış zimmetler. Sahibi olan bakımdaki cihazlar da sayıldığı için `assignedAssets`'ten büyük olabilir. <br>`pendingAcknowledgements`: Teslimi henüz onaylanmamış olanlar (`activeAssignments` içindedir). <br>`urgentOpenTickets`: Önceliği yüksek veya kritik olan açık talepler. <br>`overdueMaintenance`: Planlanan tarihi geçmiş bakımlar. <br>`upcomingMaintenance`: Önümüzdeki 30 günde planlanan bakımlar. <br>`openedPerMonth`: Son 6 ayda, ay başına açılan talep (FR-76). Son ay henüz tamamlanmamıştır. |
| `AppAction` (enum) | Uygulamadaki bütün işlemler. Her değer docs/06 tablosunda bir satıra karşılık gelir. Üyeler: `assetListAll`, `assetListOwn`, `assetView`, `fiyatsız`, `assetCreate`, `assetUpdate`, `assetChangeStatus`, `assetChangeLocation`, `assetTimeline`, `assignmentListAll`, `assignmentListOwn`, `assignmentView`, `assignmentCreate`, `assignmentAcknowledge`, `assignmentReturn`, `assignmentTransfer`, `ticketList`, `ticketView`, `ticketCreate`, `ticketChoosePriority`, `commentCreate`, `commentDelete`, `diğerleri`, `ticketUpdate`, `ticketAssign`, `ticketChangeStatus`, `maintenanceView`, `maintenanceCreate`, `maintenanceChangeStatus`, `maintenanceUpdate`, `notificationList`, `notificationMarkRead`, `notificationDelete`, `reportOwn`, `reportOverview`, `reportCosts`, `userView`, `userCreate`, `userChangeStatus`, `userChangeRole`, `profileView`, `profileUpdate`, `categoryManage`, `departmentManage`, `auditView`. |
| `allowedRoles(action)` | Bu işlemi hangi roller yapabilir? `switch` bütün değerleri kapsamak zorunda olduğu için yeni bir AppAction eklenip burası unutulursa kod derlenmez. |
| `can(role, action)` | Rol bu işlemi yapabilir mi? Ekranlarda `role == ...` yazılmaz, bu fonksiyon kullanılır. |
| `actionForPath(location)` | Bölümün alt adresinin gerektirdiği işlem (docs/03 "Tek merkezi yetki dosyası"). Genel arama gibi menüde bölümü olmayan adres de buradadır. Null: ayrı bir yetki gerekmez, bölümün kendi yetkisi yeterlidir. |
| `canSeeAssetCosts(role)` | Cihazın fiyat, fatura ve maliyet bilgisini görebilir mi? Backend bu alanları EMPLOYEE'ye boş gönderir; bütün cihazları görebilen roller bunları da görür (FR-16). |
| `selectableStatuses(role, current)` | Elle seçilebilen yeni durumlar (FR-19). "Zimmetli" ve "Bakımda"yı yalnızca sistem atar. |
| `statusLockReason(current)` | Durum elle değiştirilemiyorsa nedeni; değiştirilebiliyorsa null. |
| `canAcknowledge(user, assignment)` | Teslimi yalnızca cihazı alan kişi onaylar; ADMIN başkasının yerine onaylayamaz (FR-25). |
| `canReturn(role, assignment)` | Aktif zimmet her durumda iade alınabilir; cihaz bakımda olsa bile (FR-26). |
| `canTransfer(role, assignment)` | Devir yalnızca cihaz "Zimmetli" iken olur. Bakımdaki cihazın da sahibi olabilir ama backend devrini reddeder (FR-27, iş kuralı 5). |
| `transferLockReason(assignment)` | Aktif zimmetteki cihaz devredilemiyorsa nedeni; devredilebiliyorsa null (iş kuralı 5). |
| `canAssignAsset(role, status, departmentId)` | Yalnızca müsait ve ortak kullanımda olmayan cihaz kişiye zimmetlenir (FR-24, iş kuralı 2). `departmentId` doluysa cihaz departmanın ortak cihazıdır. |
| `nextTicketStatuses(role, current)` | Talebin geçebileceği durumlar (FR-36). Kuralı veritabanı uygular (`fn_tickets_guard`); çözülen talep yeniden işleme alınmaz, kapanan talep hiç değişmez. |
| `canBeAssignedTickets(role)` | Talep yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 4 ve 6). |
| `canDeleteComment(user, comment, status)` | Yorumu yazan veya ADMIN siler; kapalı talepte kimse silemez (FR-33). |
| `maxTicketNote` | Çözüm ve kapanış notunun en fazla uzunluğu (backend `TicketStatusRequest`). |
| `closingNoteLimit(resolutionNote)` | Backend kapanış notunu çözüm notunun sonuna ekler ve birleşimi 1000 karakterde sessizce keser. Sınır kalan yere göre konur ki yazılan kaybolmasın (iş kuralı 3). |
| `AppSection` (enum) | Menüdeki bölümler (docs/modules/dashboard.md "Yetkilendirme"). Adı, ikonu ve rotası `app_menu.dart` içindedir; burada yalnızca yetkisi durur. Üyeler: `home`, `assets`, `tickets`, `notifications`, `more`, `assignments`, `maintenance`, `reports`, `users`, `categories`, `departments`, `audit`, `profile`, `settings`, `help`, `about`. |
| `requiredAction(section)` | Bölümü açmak için gereken işlem. Null: oturum açık olması yeterli. |
| `canOpen(role, section)` | Rol bu bölümü açabilir mi? Menü ve rota koruması aynı fonksiyonu kullanır (FR-09, R13). |
| `tabSections` | Alt menüdeki sekmeler, sırasıyla. |
| `moreSections` | "Diğer" sayfasındaki satırlar, sırasıyla. |
| `bottomMenuFor(role)` | Yardımcı fonksiyon |
| `moreMenuFor(role)` | Yardımcı fonksiyon |
| `AppSectionMenu` (extension) | Bölümlerin görünen adı, ikonu ve rotası (docs/05 "Role göre menü"). Kimin hangi bölümü göreceği burada değil, `permissions.dart` içinde belirlenir. Üyeler: `route`, `icon`. <br>`label(role)`: Yalnızca kendi kayıtlarını gören rolde ad da bunu söyler ("Cihazlarım"). |
| `sectionsWithList` | Listesi yapılmış bölümler; "Tümünü gör ›" yalnızca bunlarda çıkar. Her modül kendini ekler. |
| `sectionOf(location)` | Adresin ait olduğu bölüm; alt adresler de dahildir (`/maintenance/5` → bakım). Hiçbir bölüme ait değilse null (örnek: `/login`). |
| `AppRoutes` | Menü dışındaki rota adresleri (docs/05 "Ekran listesi"). Bölümlerin rotası `app_menu.dart` içindedir. Üyeler: `startup`, `intro`, `login`, `register`, `changePassword`, `assetNew`, `assetScan`, `search`, `ticketNew`, `assignmentNew`, `assignmentsActive`, `assignmentsAll`, `assignment(id)`, `assignmentReturn(id)`, `assignmentTransfer(id)`, `maintenanceUpcoming`, `maintenanceAll`, `maintenanceSearch(query)`, `maintenanceOf(assetId)`, `maintenance(id)`, `maintenanceEdit(id)`, `maintenanceNew`, `userNew`, `user(id)`, `categoryNew`, `categoryEdit(id)`, `departmentNew`, `departmentEdit(id)`. <br>`assetTypeCode`: Okutma ekranı, elle yazma alanı odaklı. <br>`assignmentsPending`: Zimmet listesi, istenen filtreyle (`AssignmentFilters.initial`). <br>`assignmentsSearch(query)`: Bütün zimmetler, genel aramanın metniyle. <br>`assignmentNewFor(assetId)`: Yeni zimmet, `assetId` cihazı seçili. <br>`maintenanceOverdue`: Bakım listesi, istenen süzgeçle (`MaintenanceFilters.initial`). <br>`maintenanceNewFor(assetId, {ticketId})`: Yeni bakım, `assetId` cihazı seçili; `ticketId` verilirse talebe bağlı. <br>`ticketNewFor(assetId)`: Yeni talep, `assetId` cihazı seçili. |
| `redirectFor({status, mustChangePassword, location, role, introSeen})` | Korumalı ekranların tek kontrol noktası (R13; auth.md ve dashboard.md "Yetkilendirme"). Gidilmesi gereken adresi, istenen adres uygunsa null döner. Önce oturuma, sonra role bakar. |
| `createRouter(auth, settings)` | Oturum durumu değişince `redirectFor` yeniden çalışır; ekranlar elle yönlendirme yapmaz.  Tercihler dinlenmez, yalnızca okunur: tanıtım bitince ekran girişi kendisi açar. |
| `AppScaffold` | Kök sayfaların çerçevesi: telefonda alt menü, 600 dp ve üstünde sol yan ray (FR-09, docs/05). Üyeler: `AppScaffold({shell})`. <br>`shell`: Açık sekmenin sayfası; sekmelerin durumunu go_router korur. |
| `DashboardProvider` | Ana sayfanın durumu (docs/modules/dashboard.md). Ekran açık kaldıkça yaşar. Rolün yetkisine göre ya kurum özetini ya da kullanıcının kendi özetini tutar. Üyeler: `DashboardProvider({repository, role, _changes})`, `status`, `error`. <br>`mine`: EMPLOYEE özeti (FR-10); kurum özeti gösteriliyorsa null. <br>`organization`: ADMIN ve IT_STAFF özeti (FR-11); kendi özeti gösteriliyorsa null. <br>`load()`: İlk yükleme ve "Tekrar dene". <br>`refresh()`: Aşağı çekerek yenileme (NFR-02). Hata olursa eski sayılar kalır ve hata döner. <br>`setVisible(value)`: Ana sayfa göründü veya başka bir sayfanın arkasında kaldı. Görününce, arada bir kayıt değiştiyse sayılar yenilenir; değişmediyse istek gitmez. |
| `NotificationBadgeProvider` | Menüdeki okunmamış bildirim sayısı (FR-42). Uygulama açık kaldıkça yaşar, oturumu dinler. Yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır. Üyeler: `NotificationBadgeProvider({repository, _auth})`, `unread`. <br>`reloads`: Bildirim listesinin yenilenmesi gereken anlar (`refreshAll`). <br>`refreshAll()`: Bildirimler sekmesine girilince ve uygulama arka plandan dönünce: sayı ve açık liste tazelenir. <br>`follow(request)`: Okundu yapma isteğinin cevabı kalan sayıyı taşır; sayı için ayrıca istek gitmez (FR-43). İsteğin hatası çağırana döner. <br>`refresh()`: Sayıyı yeniden alır. Oturum yoksa veya parola değişimi zorunluysa istek atmaz. |
| `ReportRepository` | Rapor uçları (`/api/v1/reports`): ana sayfa özetleri ve Raporlar ekranı. Üyeler: `ReportRepository(_api)`, `fetchTickets()`, `fetchMaintenance()`. <br>`fetchMySummary()`: Kullanıcının kendi özeti; bütün roller çağırabilir (FR-10). <br>`fetchOrgSummary()`: Kurum özeti; yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır (FR-11). <br>`fetchInventory()`: Cihaz, talep ve bakım raporları; yalnızca ADMIN ve IT_STAFF (FR-46). <br>`fetchCosts()`: Yalnızca ADMIN; IT_STAFF 403 alır (FR-47). |
| `NotificationRepository` | Bildirim uçları (`/api/v1/notifications`). Her kullanıcı yalnızca kendi bildirimine ulaşır; başkasınınki ADMIN'e de 404 döner (FR-41). Üyeler: `NotificationRepository(_api)`, `pageSize`. <br>`fetchNotifications({page, unreadOnly})`: En yeni üstte. <br>`fetchUnreadCount()`: Kullanıcının okunmamış bildirim sayısı (FR-42). <br>`markRead(id)`: Okundu yapar, kalan okunmamış sayısını döner (FR-43). <br>`markAllRead()`: Hepsini okundu yapar, kalan okunmamış sayısını döner (FR-43). <br>`delete(id)`: Kalıcı olarak siler; geri alma ucu yoktur (FR-44). Zaten yoksa istenen olmuştur. |
| `HomeScreen` | Ekran 4: Ana sayfa. Kartlar role göre değişir (FR-10, FR-11, FR-12). |
| `MoreScreen` | "Diğer" sayfası: alt menüye sığmayan bölümler (FR-09). Üstteki kart Profil'i açar; parola Profil'de, çıkış Ayarlar'dadır. Başvuruları onaylayan rol bekleyenlerin sayısını görür (FR-48). |

## 7. Kabul kriterleri ve test planı

- **AC-05:** her rol kendi menüsünü görür. **AC-14:** internetsiz hata ve "Tekrar dene" görünür.
- dashboard.md'deki T01 - T14; sonradan T15, T16 (kendiliğinden yenileme) ve T17 (geri tuşu).

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/dashboard_summary_test.dart` | 5 | T01 MySummary alanları doğru okunur (FR-10) · T01 OrgSummary alanları doğru okunur (FR-11, FR-12) · T01 eksik alan 0 sayılmaz, hata olur (FR-10, FR-11) · T06 MySummary boş: cihaz da talep de yok (NFR-01) · T06 OrgSummary boş: gösterilen bütün sayılar 0 (NFR-01) |
| `test/core/app_menu_test.dart` | 3 | T03 … menüsü doğru öğe, ad ve sırada (FR-09) · T04 her rol × her bölüm: yetkisiz olan ana sayfaya gider (R13) · T04 benzer adres bölümün parçası sayılmaz (R13) |
| `test/core/permissions_test.dart` | 2 | tablo bütün AppAction değerlerini bir kez kapsar · …: ADMIN=…, IT_STAFF=…, EMPLOYEE=… |
| `test/repositories/dashboard_repositories_test.dart` | 5 | T02 kendi özeti /reports/me ucundan gelir (FR-10) · T02 kurum özeti summary nesnesinden okunur, dıştaki openTickets listesiyle karışmaz (FR-11) · T02 okunmamış sayısı (FR-42) · T02 beklenmeyen veya eksik cevap server hatası olur (NFR-04) · T02 403 yetki hatası olarak döner (FR-11) |
| `test/providers/notification_badge_provider_test.dart` | 9 | T10 oturum açılınca sayı alınır, çıkışta sıfırlanır (FR-42) · T10 hata sessizdir, son sayı kalır (FR-42) · T10 önceki oturumdan geç gelen cevap yok sayılır (FR-42) · T10 geç gelen eski cevap yeni sayının yerine geçmez (FR-42) · T10 parola zorunluyken istek atılmaz, sonra alınır (FR-04) · T07 okundu cevabındaki sayı yazılır, ek istek gitmez; süren eski istek onu ezmez (FR-42, FR-43) · T07 okundu isteğinin hatası çağırana döner, sayı kalır (FR-42) · sekmeye girince liste ve sayı birlikte yenilenir (FR-42) · kapandıktan sonra gelen cevap hata vermez |
| `test/screens/navigation_test.dart` | 9 | T03 … ekranda doğru menüyü görür (FR-09, AC-05) · henüz yapılmamış sekme boş sayfa gösterir (FR-09) · T13 "Diğer" satırı tam ekran açılır, "Geri" Türkçedir · T04 EMPLOYEE yetkisiz adreste ana sayfada kalır (R13) · T04 tanımsız adres: oturum varsa ana sayfa, yoksa giriş (R13) · T14 "Diğer": bilgi, parola ekranı ve çıkış (FR-05, FR-08) · çıkıştan sonra başka rolle girince menü değişir (FR-09) · T11 yatayda çentik boşluğu içerikte ikinci kez uygulanmaz (NFR-05) · T11 …×… dp, %130 yazı: doğru menü, taşma yok (NFR-05) |
| `test/screens/home/home_asset_filter_test.dart` | 3 | T13 durum kartı listeyi o filtreyle açar, "Toplam cihaz" filtreleri temizler (FR-12) · T13 filtre elle değişince aynı kart yeniden uygulanır; sekmeye dönmek uygulamaz (FR-12) · T13 liste kaydırılmışken karta dokununca yeni liste baştan açılır, etkin filtre görünür (FR-12) |
| `test/screens/home/home_auto_refresh_test.dart` | 5 | T15 başka sekmede iki kayıt değişti: dönünce tek istek, yeni sayı, rozet istenmez (FR-11, NFR-02) · T15 kayıt değişmediyse sekme ve detay dönüşünde istek yok (NFR-02) · T15 ana sayfanın üstünde açılan formdan talep açıldı: geri dönünce sayı yenilenir (FR-10, FR-30) · T16 yenileme hata aldı: eski sayı kalır, mesaj yok, sonraki dönüşte yeniden denenir (NFR-04) · T16 istek sürerken kayıt değişti: bir istek daha gider, son sayı kalır (NFR-02) |
| `test/screens/home/home_premium_test.dart` | 15 | kartla açılan liste odaklanmaz · EMPLOYEE: kodu elle yazma alanı odaklı, yetkisiz uç yok · …: QR simgesi okutmayı açar · saat sınırları · iki sayı da 0 ise bekleyen iş yok · … gelen sayıları ve tarihi görür · yüklenirken ve hatada özet yazılmaz, selamlama kalır · … yalnızca yapılmış işlemleri görür · EMPLOYEE yalnızca okutma ve talep açmayı görür · T28 "Tümünü gör ›" yalnızca yapılmış listede (K26) · T28 kartın tamamı listeyi filtresiyle açar, okuyucu işlemi söyler (K29) · T28 durum kartları etiketle aynı tonda, toplam modül renginde (K30) · yalnızca "Açık talep" kartında, gelen sayılarla · seri gelmezse grafik yok, sayı durur · EMPLOYEE'de grafik yok |
| `test/screens/home/home_screen_test.dart` | 15 | T05 EMPLOYEE yalnızca kendi özetini ister ve görür (FR-10) · T05 … yalnızca kurum özetini ister ve görür (FR-11) · T06 yüklenirken gösterge, menü açık (NFR-01) · T06 hata: Türkçe mesaj, "Tekrar dene" yeniler (NFR-01) · T06 eksik alanlı cevap 0 değil hata gösterir (NFR-04) · T06 boş durum rolüne göre anlatılır (NFR-01) · T06 kurum boşsa ayrı mesaj (NFR-01) · T07 aşağı çekince yenilenir; hatada eski sayı kalır (NFR-02) · T07 yenilerken oturum bittiyse giriş ekranı (FR-07) · T08 teslim onayı uyarısı 2 ise en üstte, dokununca zimmetler (FR-10, FR-12) · T08 bekleyen teslim yoksa uyarı da yok (FR-10) · T09 kart ilgili bölümü açar (FR-12) · T10 0 ise yok, 3 ise "3", 120 ise "99+" (FR-42) · T10 rozet hatası ana sayfayı etkilemez (FR-42) · T11 T12 … dp, %130 yazı: … sütun, taşma yok (NFR-05) |

## 8. Öz denetim listesi

- [ ] Üç rolün beklenen menüsü testte elle mi yazıldı, koddan üretilmedi mi?
- [ ] `EMPLOYEE` oturumunda `/reports/overview` isteği gidiyor mu? (Beklenen: hayır)
- [ ] Yenileme hata verince eski sayılar kalıyor mu?
- [ ] Yetkisiz her adres ana sayfaya dönüyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Yatay telefonda yan ray taşar | Alçak ekranda kaydırılabilir; T11 |
| Rozet cevabı çıkıştan sonra gelir | Oturum kimliği karşılaştırılır; T10 |
| Yeni modül ana sayfaya bağlanmayı unutur | Modül bitiş kontrolünde (`docs/07`) vardır |

## 10. Sonuç ve sapmalar

- Tarih 2026-12-25. Tüm proje 202 test (önceden 146), analiz 0 sorun.
- **Sapma:** ekran testlerinde sahte rapor deposu yerine sahte HTTP cevabı kullanıldı; gerçek repository kodu da testten geçiyor.
- **Hata:** yatay ekranda başlık sağa kayıyordu; çentik boşluğu iki kez uygulanıyordu. Önce hatayı gösteren test yazıldı, sonra düzeltildi (`db9fd9d`).
- **E1:** üç rolün menüsü doğru. **E2:** kurum özeti 137 cihaz, 16 açık talep, 9 geciken bakım; çalışan özeti 1 cihaz, 1 talep. **E3:** kart hedefleri doğru. **E4:** rozet 5, 1 ve yok. **E5:** internetsiz yenilemede eski sayılar kaldı. **E6:** 800 dp'de yan ray ve 3 sütun, yatay telefonda 4 sütun.
- **O gün gerçek sunucuyla denenmeyenler:** teslim uyarısı, boş durum, 99'dan büyük rozet, yetkisiz adres, ana sayfanın kendi hata ekranı, gerçek tablet.
- **Sonradan:** sayılar kayıt değişince kendiliğinden yenilenir (2026-12-27); geri tuşu sekmeden Ana sayfaya döner; yapılmamış bölümleri gösteren `ComingSoonScreen` Adım 13'te silindi.
