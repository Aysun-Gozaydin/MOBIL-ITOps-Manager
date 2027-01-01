# Prompt: Ana sayfa · Durum yönetimi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Ana sayfanın durumu ve kendiliğinden yenilenmesi |
| Gereksinimler | FR-10, FR-11, FR-42 · NFR-01, NFR-02 |
| Dokümanlar | [`docs/modules/dashboard.md`](../../../modules/dashboard.md) |
| Dosyalar | `lib/providers/dashboard_provider.dart`, `lib/providers/notification_badge_provider.dart` |
| Commit'ler | `83a5978`, `a74921d`, `86d77a3` |
| Günlük | Kayıt 9; kendiliğinden yenileme 2026-12-27 |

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

Ana sayfa sekme olarak hep açık kalır; bu yüzden ne zaman yenileneceğine provider karar verir.

### Akış

- **Önce:** `repository.md`, modüllerin `changes` bildirimi.
- **Üretir:** `DashboardProvider`, `NotificationBadgeProvider`.
- **Sonra:** ekranlar bu durumu dinler (`screens/`).

## 2. Amaç

Kullanıcı bir kaydı değiştirip dönünce sayı doğru olsun; boşuna istek de gitmesin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/dashboard.md` | "İş kuralları" |

### Veri

- Yalnızca bellekteki özet.

### API

- Görünmezken gelen değişiklik işaretlenir, sayfa görününce tek istek gider.

## 4. Kısıtlar

- Provider ekran (`BuildContext`) ve HTTP bilmez; rol kararını `permissions.dart` verir.
- Kapandıktan sonra gelen cevap hata vermez, geç gelen eski cevap yok sayılır.

### Roller ve yetkiler

- Rol `reportOverview` yetkisine göre ya kurum ya kişi özetini ister.

### Güvenlik

- Oturum değişince provider yeniden kurulur; önceki kişinin sayıları kalmaz.

## 5. Adımlar ve onay noktaları

1. `load`, `refresh`.
2. `setVisible` ve değişiklik işareti.
3. Rozetin oturumu dinlemesi.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- `status` (`ViewStatus`) ekranın dört durumunu belirler: `loading` iskelet, `error` mesaj ve "Tekrar dene", `empty` açıklama, `data` içerik.
- Yazma sürerken yalnızca ilgili düğme kilitlenir; yenileme hatasında eski veri kalır.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `DashboardProvider` | Ana sayfanın durumu (docs/modules/dashboard.md). Ekran açık kaldıkça yaşar. Rolün yetkisine göre ya kurum özetini ya da kullanıcının kendi özetini tutar. Üyeler: `DashboardProvider({repository, role, _changes})`, `status`, `error`. <br>`mine`: EMPLOYEE özeti (FR-10); kurum özeti gösteriliyorsa null. <br>`organization`: ADMIN ve IT_STAFF özeti (FR-11); kendi özeti gösteriliyorsa null. <br>`load()`: İlk yükleme ve "Tekrar dene". <br>`refresh()`: Aşağı çekerek yenileme (NFR-02). Hata olursa eski sayılar kalır ve hata döner. <br>`setVisible(value)`: Ana sayfa göründü veya başka bir sayfanın arkasında kaldı. Görününce, arada bir kayıt değiştiyse sayılar yenilenir; değişmediyse istek gitmez. |
| `NotificationBadgeProvider` | Menüdeki okunmamış bildirim sayısı (FR-42). Uygulama açık kaldıkça yaşar, oturumu dinler. Yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır. Üyeler: `NotificationBadgeProvider({repository, _auth})`, `unread`. <br>`reloads`: Bildirim listesinin yenilenmesi gereken anlar (`refreshAll`). <br>`refreshAll()`: Bildirimler sekmesine girilince ve uygulama arka plandan dönünce: sayı ve açık liste tazelenir. <br>`follow(request)`: Okundu yapma isteğinin cevabı kalan sayıyı taşır; sayı için ayrıca istek gitmez (FR-43). İsteğin hatası çağırana döner. <br>`refresh()`: Sayıyı yeniden alır. Oturum yoksa veya parola değişimi zorunluysa istek atmaz. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/home/home_auto_refresh_test.dart` | 5 | T15 başka sekmede iki kayıt değişti: dönünce tek istek, yeni sayı, rozet istenmez (FR-11, NFR-02) · T15 kayıt değişmediyse sekme ve detay dönüşünde istek yok (NFR-02) · T15 ana sayfanın üstünde açılan formdan talep açıldı: geri dönünce sayı yenilenir (FR-10, FR-30) · T16 yenileme hata aldı: eski sayı kalır, mesaj yok, sonraki dönüşte yeniden denenir (NFR-04) · T16 istek sürerken kayıt değişti: bir istek daha gider, son sayı kalır (NFR-02) |
| `test/providers/notification_badge_provider_test.dart` | 9 | T10 oturum açılınca sayı alınır, çıkışta sıfırlanır (FR-42) · T10 hata sessizdir, son sayı kalır (FR-42) · T10 önceki oturumdan geç gelen cevap yok sayılır (FR-42) · T10 geç gelen eski cevap yeni sayının yerine geçmez (FR-42) · T10 parola zorunluyken istek atılmaz, sonra alınır (FR-04) · T07 okundu cevabındaki sayı yazılır, ek istek gitmez; süren eski istek onu ezmez (FR-42, FR-43) · T07 okundu isteğinin hatası çağırana döner, sayı kalır (FR-42) · sekmeye girince liste ve sayı birlikte yenilenir (FR-42) · kapandıktan sonra gelen cevap hata vermez |

## 8. Öz denetim listesi

- [ ] Değişiklik yokken dönüşte istek gidiyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Yeni modül bildirimi bağlanmaz | Bağlantı `home_screen.dart`'ta; modül bitiş kontrolünde vardır |

## 10. Sonuç ve sapmalar

- Adım 7'de yazıldı. Kendiliğinden yenileme Adım 9 sonrasında eklendi (`df1ac2f`, `a74921d`, `c3230e8`).
