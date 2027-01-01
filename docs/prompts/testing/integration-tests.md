# Prompt: Uçtan uca testler

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Gerçek uygulama ve gerçek backend ile üç rolün senaryosu ve AC-15; yazma bekçisi |
| Gereksinimler | R09, R13, R15, R18, R23 · AC-06, AC-07, AC-15, AC-28 |
| Dokümanlar | [`docs/01`](../../01-project-overview.md) "Örnek senaryo", [`testing.md`](testing.md) |
| Dosyalar | `integration_test/roles_test.dart`, `integration_test/scenario_test.dart`, `integration_test/support/app_robot.dart`, `integration_test/support/run_plan.dart`, `integration_test/support/write_guard.dart`, `integration_test/support/write_rules.dart`, `tool/integration_test.sh`, `tool/integration_run.py`, `test_driver/integration_test.dart` |
| Commit'ler | `139edc0` (senaryolar, bekçi), `895d736` (metin girişi, hesaplar), `cd06bd7` (bulut sonucu), `33e0d3a` (numarayla seçim) |
| Günlük | [Kayıt 18.2](../PROMPT_JOURNAL.md) |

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

## 1. Rol ve bağlam

Flutter, Python ve REST bilen bir test mühendisi olarak çalışıyorsun. 13 adım bitti; birim ve ekran testleri sahte cevapla çalışıyor. Şimdi aynı uygulama emülatörde ve buluttaki gerçek sunucuyla, insan eli değmeden denenecek. Buluttaki kayıtların çoğu silinemez: yanlış bir yazma kalıcıdır.

### Akış

- **Önce hazır olmalı:** bütün modüller, üç demo hesabı, boşta bir cihaz.
- **1.** Betik üç hesapla birer kez giriş yapar, sayıları ve cihazı yazar, uygun değilse durur.
- **2.** `flutter drive` uygulamayı profile sürümüyle açar; robot ekrana dokunur.
- **3.** Her yazma isteği bekçiden geçer.
- **4.** Betik sonucu başlangıçla karşılaştırır; test yarıda kaldıysa açık kayıtları kapatır.
- **Sonraki:** erişilebilirlik (Adım 14, Parça 4).

## 2. Amaç

Üç rolün gerçek sunucuda doğru menüyü ve kaydı gördüğü, yetkisiz isteğin 403 aldığı ve örnek senaryonun baştan sona çalıştığı kanıtlansın; bulutta plansız kayıt kalmasın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/01` | "Örnek senaryo": AC-15'in altı adımı |
| `docs/06` | 403 beklenen istekler |
| Backend `SecurityConfig` | Yol ve yetki |
| `testing.md` | "Buluta yazma güvenliği" |

### Veri

- `roles`: 285 numaralı cihazın (`LT-0136`) durumu değişir ve geri döner; yeni kayıt oluşmaz.
- `ac15`: 275 numaralı cihaz (`LT-0126`) için bir talep ve bir bakım açılır, ikisi de kapatılır. Bulutta talep #311 ve bakım #202 kalıcıdır.
- Durum geçmişi, bildirim, giriş ve denetim satırları yan etkidir; silinemez.

### API

| Senaryo | İzinli yazma | Sınır |
|---|---|---|
| Hepsi | `POST /auth/login`, `POST /auth/logout` | Oturum başına 1 |
| `roles` | `PATCH /assets/285/status` (`FAULTY`, `AVAILABLE`) | Her biri 1 |
| `roles` | 403 beklenen istekler, boş gövde ve 0 numaralı kayıtla | Her biri 1 |
| `ac15` | `POST /tickets`, `POST /maintenance`, talebin önceliği ve durumları, bakımın iki durumu, bir bildirimi okundu yapma | Her biri 1 |

`POST /notifications/generate` hiç çağrılmaz. Cevabı gelmeyen istek de sayılır ve yeniden denenmez.

## 4. Kısıtlar

- Yalnızca `tool/integration_test.sh` ile, elle başlatılır; CI'a eklenmez. Plan verilmeden açılan test hemen durur.
- `ac15` bulutta **bir kez** çalışır; betik ikinci denemeyi reddeder.
- `lib/` ve `backend/` senaryo için değiştirilmez.
- Bulutta yalnızca izin listesindeki yazmalar yapılır.

### Roller ve yetkiler

- Hesaplar: Ahmet (`ADMIN`), Deniz (`IT_STAFF`), Kerem (`EMPLOYEE`).
- **I1:** çalışan yalnızca kendi kaydını görür. **I2:** BT personeli cihazı bulur, durumunu değiştirir ve geri alır. **I3:** yönetici kullanıcıları, denetim kaydını ve maliyeti görür.
- **I4:** yetkisiz adresler ana sayfaya döner (çalışanda 12 adres). **I5:** yetkisiz istekler doğrudan sunucuya gönderilir ve 403 alır.

### Güvenlik

- Parola `~/.itops-env`'den okunur, `127.0.0.1` üzerinden teste geçer; komut satırında, APK'da ve çıktıda yer almaz.
- `--dart-define` ile parola verilmez, çünkü APK'nın içinde kalır.
- Yanlış parola yeniden denenmez; 5 hatada hesap kilitlenir.
- Kayıt adla değil **numarayla** seçilir; numara ile etiket birlikte tutmazsa test başlamaz.

## 5. Adımlar ve onay noktaları

1. **Parça 3a:** üç rolün senaryosu, AC-15, yazma bekçisi ve betiği; emülatörsüz, yerel sunucuda ve veritabanının geçici kopyasında prova.
2. Bekçinin ve betiğin kendi testleri (`test/integration_support/`, `tool/integration_run_test.py`).
3. **DUR:** prova sonucu ve izin listesi gösterilir; emülatör kullanıcı "kapattım" deyince açılır.
4. **Parça 3b:** `roles` iki kez, `ac15` bir kez, bulutta.
5. Sonuç sayıları önce ve sonra karşılaştırılır; fark varsa **DUR**.

Ön denetim uygun değilse, izinsiz yazma istenirse veya son denetim farklıysa **DUR**; kendiliğinden yeniden deneme yapılmaz.

### Ekran ve davranış

**AC-15, altı adım:** çalışan kendi cihazıyla talep açar → BT personeli önceliği yükseltir ve işleme alır → bakım açar, başlayınca cihaz "Bakımda" olur → bakım tamamlanır, cihaz "Zimmetli"ye döner, talep açıklamayla çözülür → çalışan bildirimden sonucu görür → yönetici rapor sayılarını izler ve talebi kapatır.

Robot ekrandaki yazıya bakarak ilerler; beklenen ekran gelmezse neyi beklediğini yazarak durur. Komutlar `testing.md` "Komutlar" tablosundadır.

**Kodda geçen diğer metinler** ({…}: değişken): "Plan bu senaryo için değil: {…}" · "I1, I4, I5: EMPLOYEE yalnızca kendi kayıtlarını görür (R09, R13, R15, FR-09)" · "Bakımlar" · "Kullanıcılar" · "Cihazlarım" · "İade al" · "Sorun bildir" · "Talebi gönder" · "Başlık zorunludur" · "I2, I4, I5: IT_STAFF cihazı bulur, durumunu değiştirir; yönetici işlerini yapamaz (R09, R13, R15, FR-19, FR-71)" · "Cihaz, talep, etiket ara…" · "İşlemler" · "Durumu değiştir" · "I3: ADMIN kullanıcıları, denetim kaydını ve maliyeti görür (R09, FR-47, FR-48, FR-60)" · "^\d+ kullanıcı" · "Kategoriye göre cihaz" · "Satın alma değeri" · "AC-15: çalışan talep açar, BT bakımla çözer, çalışan bildirim alır, yönetici raporu görür" · "Başlık *" · "Açıklama" · "Önceliği değiştir" · "Yüksek" · "İşleme al" · "Bakım planla" · "Düzeltici bakım" · "Planlanan tarih *" · "Bakımı planla" · "Başlat" · "Kapanan bakım kaydı değiştirilemez" · "Çözüm açıklaması *" · "Talebi çöz" · "Talebiniz güncellendi: #{…}" · "İşlemde → Çözüldü" · "Çözüldü" · "Toplam talep" · "Açık bakımlar" · "Kapanış açıklaması *" · "Talebi kapat" · "Kapalı talep değiştirilemez" · "Uygulama {…} adresine bağlı, plan {…} için" · "{…} kaybolmalı" · "{…} beklendi, gelmedi. Ekranda: {…}" · ""{…}" sayfası" · "E-posta *" · "Parola *" · "Çıkış yap" · "Plan alınamadı: {…}" · "Plan yok: test tool/integration_test.sh ile başlatılır" · "RunPlan({…}, {…})" · "Önceki ihlalden sonra istek: {…}" · "Red denemesinin gövdesi boş değil: {…}" · "403 bekleniyordu, {…} geldi: {…}" · "İzin verilmeyen yazma: {…}" · "Yazma sınırı doldu: {…}" · "Bilgisayar açılmıyor" · "Güç tuşuna basınca tepki vermiyor." · "Güç kablosu kontrolü" · "Güç kablosu yenilendi." · "Cihaz çalışıyor, talep kapatıldı."

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar; `tool/local_run/` altında emülatörsüz prova; sonuçlar bölüm 10'da.

### Kod

- `AppRobot` ekranı kullanır, `RunPlan` betiğin verdiği planı okur, `WriteGuard` isteği denetler, `write_rules.dart` izin listesidir.
- `enterText` profile sürümünde metni yazmadığı için robot test klavyesini kaydeder.

| Ad | Görevi ve açık üyeleri |
|---|---|
| `main()` | Yardımcı fonksiyon |
| `main()` | Yardımcı fonksiyon |
| `AppRobot` | Gerçek uygulamayı gerçek sunucuyla açar ve kullanıcı gibi kullanır.  Dokunuş bir kez yapılır, istek yeniden denenmez: cevabı gelmeyen istek ikinci kayıt açabilirdi. Üyeler: `tester`, `plan`, `guard`, `api`, `waitForText(text)`, `waitGone(finder)`, `tapText(text)`, `tapButton(label)`, `tapInSheet(label)`, `enter(label, text)`, `closeKeyboard()`, `location`, `waitForLocation(location)`, `openTab(label)`, `waitForPage(name)`, `signOut()`. <br>`launch(tester, plan, rules)`: `main()` ile aynı kurulum; tek fark, araya giren `WriteGuard`. Oturumsuz ve tanıtımsız başlar. <br>`waitFor(finder, {timeout})`: `finder` görünene kadar bekler. Bekçi ihlal gördüyse hemen durur. <br>`settle()`: Geçiş animasyonu biter. `pumpAndSettle` kullanılmaz: yükleniyor göstergesi hiç durmaz. <br>`tap(finder)`: Görünür yapar ve bir kez dokunur. <br>`tapInDialog(label)`: Onay penceresindeki düğme; aynı yazı arkadaki ekranda da olabilir. <br>`enterFirst(text)`: Sayfadaki tek arama kutusu. <br>`scrollTo(row)`: Sayfalı listede satır görünene kadar kaydırır. <br>`waitForNewRecord(section)`: Kayıttan sonra açılan detayın numarası. <br>`goTo(location)`: Adres elle yazılmış gibi gider. <br>`signIn(email)`: Parola yalnızca giriş ekranı görüldükten sonra yazılır, bir kez gönderilir: yanlış parola yeniden denenirse hesap kilitlenir. <br>`expectForbidden(method, path)`: İsteği uygulamanın kendi istemcisiyle gönderir; 403 değilse senaryo durur (R15). |
| `RunPlan` | Bu çalıştırmanın planı: hesaplar, parola ve kullanılacak kayıtlar.  `tool/integration_test.sh` önce sunucunun durumunu denetler, sonra planı yalnızca `127.0.0.1`'den verir. Üyeler: `load()`, `password`, `admin`, `itStaff`, `employee`. <br>`apiBaseUrl`: Betiğin denetlediği sunucu; uygulama başka sunucuya bağlıysa senaryo başlamaz. <br>`scenario`: `roles` veya `ac15`. <br>`asset`: Betiğin numarasıyla seçtiği cihaz. `roles`: boştaki cihaz. `ac15`: çalışanın kendi zimmetli cihazı. <br>`foreignTicketId`: `employee`'nin açmadığı bir talep (AC-07). |
| `WriteRule` | İzin verilen bir yazma isteği. `max` kez gönderilebilir, gövdesi `allows`'a uymalıdır. Üyeler: `WriteRule(method, path, {max, allows})`, `method`, `max`, `allows`, `used`, `matches(method, path, body)`. |
| `WriteGuard` | Uygulama ile ağ arasındaki bekçi (`docs/prompts/testing/testing.md` "Buluta yazma güvenliği").  Okumalar serbesttir. Üyeler: `WriteGuard(_inner, rules)`, `allow(rule)`, `fetch(options, requestStream, cancelFuture)`, `close({force})`. <br>`violation`: İlk ihlal; doluysa senaryo durur. <br>`expectForbidden(method, path)`: Reddedilmesi beklenen istek için tek geçişlik izin (R15). Gövde boş olmalıdır: yetki bozuk olsaydı bile sunucu doğrulamada durur, kayıt oluşmazdı. 403 dışındaki cevap ihlaldir. |
| `ScenarioTexts` | AC-15 senaryosunun metinleri. Başlık ve açıklama `tool/integration_run.py` ile aynıdır. Üyeler: `title`, `description`, `maintenance`, `resolution`, `closing`. |
| `assetStatusRules(assetId)` | `roles`: yalnızca bu cihaz "Arızalı" ve yeniden "Müsait" olur. |
| `ticketCreateRules(assetId)` | `ac15`: bu cihaza tek talep. |
| `ticketFlowRules(ticketId, assetId)` | `ac15`: numarası sunucudan dönen talebin önceliği, üç durumu ve ona bağlı tek bakım. |
| `maintenanceStatusRules(maintenanceId)` | `ac15`: numarası sunucudan dönen bakım başlar ve tamamlanır. |
| `main()` | `flutter drive` için sürücü; sonuç dosyası yazılmaz. |

## 7. Kabul kriterleri ve test planı

- **AC-15:** her adım hatasız tamamlanır. **AC-06, AC-07, AC-28:** 403 ve yönlendirme bulutta görülür.

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/integration_support/write_guard_test.dart` | 6 | R23: okuma serbest, izinli yazma sınırı kadar gider · R23: ikinci kayıt ağa çıkmadan durur · R23: cevabı gelmeyen yazma da sayılır, ikincisi gitmez · R23: başka gövde, başka yol ve ihlalden sonraki her istek durur · R15: red denemesi yalnızca boş gövdeyle ve bir kez gider · R15: 403 dışındaki cevap ve dolu gövde ihlaldir |
| `test/integration_support/write_rules_test.dart` | 6 | R23: roles yalnızca plandaki cihaz numarasının durumunu değiştirir · R23: talep yalnızca plandaki cihaza ve birebir metinle açılır · R23: ikinci talep gitmez · R23: talep oluşunca izin yalnızca onun numarasına ve notlarına verilir · R23: bakım yalnızca bu talebe ve bu cihaza açılır · R23: bakımın durumu yalnızca oluşan numarada, birer kez |

- Betik: `python3 -m unittest tool/integration_run_test.py` (ağsız).

## 8. Öz denetim listesi

- [ ] Bekçi izinsiz isteği ağa çıkmadan durduruyor mu?
- [ ] Yarıda kalan denemede cihaz eski haline dönüyor mu?
- [ ] Önceki ve sonraki sayılar aynı mı (planlı kayıtlar dışında)?
- [ ] Parola çıktıda geçiyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Test yarıda kalır, cihaz "Bakımda" kalır | `recover` komutu kayıtları kapatır |
| Ad değişince yanlış kayıt seçilir | Seçim numarayla, etiket ikinci denetim |
| Sunucu uykudadır | Giriş yapmadan önce sağlık beklenir; cevap yoksa durulur |

## 10. Sonuç ve sapmalar

- **Prova (2026-12-28):** yerelde geçti; zorla durdurma ve ikinci çalıştırma da denendi.
- **Bulut (2026-12-29):** `roles` arka arkaya iki kez, `ac15` bir kez geçti. Kalıcı kayıtlar: talep #311 (Kapalı), bakım #202 (Tamamlandı).
- **Sapma:** ilk hesaplar Elif ve Ayşe idi; Elif'in girişi 401 alınca betik kayıt açmadan durdu, Deniz ve Kerem'e geçildi.
- **2026-12-31:** kayıt adları gerçekçi hale gelince seçim numaraya geçti; izin listesi gövdeyi birebir karşılaştırır. Bu değişiklikten sonra testlerin kendi testleri geçti, bulutta yeniden çalıştırılmadı.
- Gerçek klavye bu testte kullanılmaz; modüllerin elle denemelerinde kullanıldı.
