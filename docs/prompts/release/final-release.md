# Prompt: Final ve Teslim

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Son denetim, uçtan uca test, erişilebilirlik, çevrimdışı okuma, imzalı APK, README, video, parolalar |
| Gereksinimler | FR-41, FR-45, FR-63 · AC-01 - AC-31'in son kontrolü · R01, R02, R08 - R10, R12, R13, R15, R18, R19, R21 - R24, R27, R29 - R33 |
| Dokümanlar | [`docs/00`](../../00-hoca-duyurusu.md), [`docs/07`](../../07-requirements-checklist.md), [`docs/03`](../../03-technical-architecture.md) |
| İlgili dosyalar | [`testing.md`](../testing/testing.md), [`integration-tests.md`](../testing/integration-tests.md), [`independent-review.md`](../testing/independent-review.md) |
| Commit'ler | Adım 14: `4f14762`, `a9b4365`, `5aaca16`, `139edc0`, `9470db3`, `656a080`, `28d0430`, `8d13ce3`, `00093b9`, `b83c016`, `51c0dde`, `4cae8c4`; ayrıntı bölüm 10 |
| Günlük | [Kayıt 18](../PROMPT_JOURNAL.md) |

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

Kıdemli bir Flutter geliştiricisi ve teslimden sorumlu proje lideri olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-13. 32 ekran, 1229 mobil test (106 golden), 241 backend testi, CI. Render yalnızca CI yeşilse ve `backend/` değişmişse deploy eder.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `SettingsStorage` (`shared_preferences`), `UnsavedChangesScope`, `FormSubmitProvider`, `AppMark`, golden aracı.
- **Henüz yok:** `integration_test/`, uygulama ikonu (Flutter logosu duruyor, uygulamanın adı `itops_mobile`), release imzası, GitHub Release, FR-63, FR-64, FR-65, FR-66.
  `docs/prompts/testing/testing.md` boş şablondur.
- **Bulut:** bakım ve garanti hatırlatmaları üretilmiyor (`docs/modules/notifications.md`, bilinen kısıt 1). Bütün demo hesapları aynı parolayı kullanıyor.

### Akış

- **Önce hazır olmalı:** Adım 0 - 13.
- **Sıra:** denetim → hatırlatma → uçtan uca test → erişilebilirlik → cila → bağımsız denetim → çevrimdışı okuma → teslim paketi → parolalar → kapanış. Her **DUR** onay bekler.
- **Bu prompt üretir:** kurulabilen imzalı APK, README, Release, kanıt tabloları.
- **Sonraki:** teslimi kullanıcı yapar.

## 2. Amaç

Duyurudaki her isterin kanıtıyla kapanması ve hocanın README'den başlayıp APK'yı kurarak projeyi deneyebilmesi.

- **FR:** FR-63 (FR-64 2026-12-31'de kapsam dışı bırakıldı); FR-41 ve FR-45 (hatırlatmalar). FR-65 ve FR-66 kapsam dışıdır (S2). NFR-01, NFR-05 - NFR-07, NFR-10 - NFR-12
- **AC:** AC-01 - AC-31'in son kontrolü (`docs/02`: "Adım 14'teki son testte hepsi gerçek backend ile denenir"); yeni olan AC-20. AC-21 (2026-12-31) ve AC-23 kapsam dışıdır
- **R:** R01, R02, R08, R09, R10, R12, R13, R15, R18, R19, R21 - R24, R27, R29 - R33

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları, emülatör ve bulut kuralları |
| `docs/00-hoca-duyurusu.md` | Tamamı; son kontrolün ölçütü |
| `docs/07-requirements-checklist.md` | İster tablosu, takvim, risk kuralı |
| `docs/02-functional-requirements.md` | Yukarıdaki FR ve NFR'ler, AC-01 - AC-31 |
| `docs/03-technical-architecture.md` | "Telefonda saklanan veriler (FR-63)", "Sürekli entegrasyon", "Kodlama standartları" |
| `docs/05-ui-ux-guidelines.md` | Çevrimdışı şeridi, responsive kurallar, ekran listesi |
| `docs/06-authentication-authorization.md` | Yetki tabloları (R13, R15 denemesi) |
| `docs/modules/design-system.md` | K1 - K34, golden kuralları |
| `docs/modules/notifications.md`, `docs/modules/assets.md`, `docs/modules/tickets.md`, `docs/modules/maintenance.md` | Hatırlatma kısıtı, FR-63 ve FR-64'ün geçtiği ekranlar |
| `docs/prompts/*.md` bölüm 10 | "Denenmeyenler" ve "Bilinen küçük işler" |
| `docs/prompts/testing/independent-review.md` | Bağımsız denetim (Parça 6) |
| `backend/src/main/java/com/itops/manager/service/NotificationService.java`, `database/04_functions.sql` | Hatırlatma üretimi, alıcılar, tekrar kuralı (`dedup_key`) |
| `backend/src/main/java/com/itops/manager/tools/PasswordHashTool.java` | Yeni parolanın özeti (Parça 10) |
| `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/` | İmza, ad, ikon, açılış |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

Yeni tablo yoktur. Parça 2 `notifications` satırı üretir, Parça 3 bir talep ve bir bakım bırakır, Parça 10 yalnızca `users.password_hash` değiştirir. Çevrimdışı kopya telefondadır: beş listenin ilk 20 satırı, kullanıcı ve role bağlı, hassas alanlar olmadan.

### API

Parça 2 dışında uç eklenmez; günlük hatırlatma sunucu açılınca çalışır. Denetimden sonra `POST /auth/change-password` yeni token döner. Canlı denetim: `GET /api/health` (veritabanıyla) ve `GET /api/health/live`.

## 4. Kısıtlar

- Yeni modül, ekran ve yetki eklenmez. `docs/00-hoca-duyurusu.md` ve `database/` değişmez.
- `backend/` yalnızca Parça 2'de ve yalnızca bölüm 6'daki dosyalarda değişir.
- Eklenen tek paket `integration_test`'tir (Flutter SDK, geliştirme bağımlılığı). İkon üreten paket eklenmez.
- `POST /notifications/generate` çağrılmaz.
- **Bulutta izin verilen yazmalar:** Parça 2'nin hatırlatmaları (S1), Parça 3'te `MOB-TEST-002`'nin durumunun değişip geri dönmesi ve AC-15 için en fazla 2 kalıcı kayıt ile çalışanın kendi cihazının geçici olarak "Bakımda" olması (S5), Parça 10'da parola özetleri. Giriş kayıtları
  oluşur. Bunların dışında kalıcı kayıt görülürse **DUR**.
- Kullanıcı rolleri değişmez; Burak Arslan'a dokunulmaz. `MOB-TEST-002` sonunda "Müsait" ve "İyi" kalır.
- Parola, token, imza anahtarı ve özet; koda, komut metnine, çıktıya, dokümana, ekran görüntüsüne veya APK'ya girmez.
- Testler gerçek sunucuya istek atmaz; tek istisna, elle başlatılan `integration_test`'tir. CI'a eklenmez.
- Kod dondurma: **31 Aralık 14.00.** Sonrasında yalnızca teslimi engelleyen hata düzeltilir; düzeltilirse APK yeniden üretilir.
- Kod İngilizce, yorum ve ekran metni Türkçe. Denenmeyen şey "çalışıyor" diye yazılmaz.

### Roller ve yetkiler

- Yeni yetki yoktur. Üç rolün sınırı uçtan uca testle bulutta yeniden denenir (I1 - I5).
- Çevrimdışı kopya kullanıcı **ve** role bağlıdır; başka kişiye veya değişen role gösterilmez.
- Parola değişiminde Burak'ın "Onay bekliyor" durumu korunur.

### Güvenlik

- İmza anahtarı repo dışındadır (`~/.itops-keys/`); `key.properties` ve `*.jks` `.gitignore`'dadır.
- APK'nın içinde parola aranır. Parola README'ye yazılmaz, teslimle ayrı iletilir.
- Parola değişince eski token'lar 401 alır: token parola özetinin parmak izini taşır.

## 5. Adımlar ve onay noktaları

Her kod parçası kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test -j 6` geçince commit'lenir ve push edilir. Süren CI bitmeden yeni push yapılmaz, çünkü
eskisi iptal olur. Emülatör, kullanıcı Docker ve diğer Claude oturumu için "kapattım" dedikten sonra açılır.

1. **Parça 1: Zorunlu kapanış (R02, R09, R19, R22, R24, R27, R29 - R33)** · 29 Aralık
   1. `docs/00` baştan okunur; bölüm 7'deki "Açık isterler" tablosu satır satır denetlenir.
   2. Doküman ile kod karşılaştırılır: ekran listesi ve rotalar, yetki tablosu ve `permissions.dart`, tablo listesi ve `database/01_schema.sql`, paket listesi ve `pubspec.yaml`,
      dosya yolları, sayılar. Bilinen örnekler: `docs/03`'te CI test sayıları (474, 228) ve `design-system.md` K14'te golden sayısı (32) eskidir.
   3. `docs/prompts/testing/testing.md` standarda göre doldurulur: test türleri (birim, ekran, golden, backend, `integration_test`, emülatör), her birinin sayısı ve ne zaman çalıştığı, "yalnızca
      testle doğrulananlar ve nedeni" tablosu. Sayılar komut çıktısından alınır.
   4. AC-01 - AC-31 tablosu çıkarılır: nerede, ne zaman denendi; denenmeyen hangi parçada denenecek.
2. **DUR 1:** Bulunan farkları, `testing.md`'yi ve AC tablosunu göster.
3. **Parça 2: Hatırlatmalar (FR-41, FR-45; karar S1)** · 29 Aralık
   1. Oluşacak bildirim sayısı önce yalnızca okuyarak hesaplanır (bakım ve garanti kayıtları × aktif `ADMIN` ve `IT_STAFF`).
   2. Sunucu açılınca, o gün sistem üretimi yapılmamışsa bir kez üretir. Günlük kural korunur: silinen hatırlatma en erken ertesi gün döner. Test ortamında kapalıdır. Test: B01.
   3. **DUR 2:** Sayıyı ve farkı göster. Onaydan sonra tek başına push edilir; CI, deploy ve `GET /api/health` izlenir.
   4. Beklenen sayı ile oluşan sayı karşılaştırılır; `notifications.md` kısıt 1 güncellenir.
4. **Parça 3: `integration_test` (R13, R15, R18, R23)** · 29 Aralık
   1. Üç rolün senaryosu: I1 - I5. Profile sürümüyle `flutter drive` ile çalışır, çünkü debug sürümü bu Mac'te emülatörü takıyor.
   2. Parola derlemeye verilmez (`--dart-define` APK'nın içinde kalır). `tool/integration_test.sh` parolayı `~/.itops-env`'den okur, yalnızca `127.0.0.1`'de çalışan geçici
      bir uçtan `adb reverse` ile teste iletir ve sonunda kapatır.
   3. Test yarıda kalırsa betik `MOB-TEST-002`'nin durumunu API'den okur; "Müsait" değilse düzeltir ve bildirir.
   4. **AC-15, örnek senaryo:** baştan sona tek akış, bulutta, **bir kez** ve `integration_test`'ten ayrı (E7). En fazla 1 talep ve 1 bakım oluşur, ikisinin başlığı da
      `MOB-TEST` ile başlar; sonunda talep kapalı, bakım tamamlanmış veya iptaldir. Önce ve sonra sayılar API'den okunur; fazlası oluşursa **DUR**.
      **Cihaz:** çalışanın kendi zimmetli cihazı. Açık talebi, açık bakımı ve bekleyen teslim onayı olmayan cihaz seçilir; başlangıç hâli (durum, fiziksel durum, sahip,
      aktif zimmet) yazılır. Cihaz deneme sırasında "Bakımda", sonunda yeniden "Zimmetli" ve aynı kişide olmalıdır; değilse **DUR**.
5. **Parça 4: Erişilebilirlik (NFR-10, NFR-11)** · 29 Aralık
   1. Bütün ekranlarda otomatik denetim: etiketli düğme, 48 dp dokunma alanı, yazı kontrastı, %130 yazı. Test: T01, T02.
   2. Emülatörde TalkBack turu (E1). TalkBack bu emülatörde yoksa veya konuşma metni okunamıyorsa **denenmedi** yazılır.
6. **Parça 5: Son cila (R08, NFR-05, NFR-11)** · 29 Aralık; bitmezse kalanı 31 Aralık sabahı

   | No | İş | Kaynak | Test |
   |---|---|---|---|
   | C1 | Uygulama ikonu (`AppMark` çiziminden, uyarlanabilir ve eski sürüm için PNG), açılış ekranındaki Flutter logosu, uygulama adı "ITOps Mobile" | `prompts/base/design-system.md` | E2 |
   | C2 | Kullanıcı listesinde avatar rengi role göre; rol yazısı kalır | `docs/07`, 14b | T03, golden |
   | C3 | Mesaj şeridi cihaz ve talep sekmesinde yüzen düğmeyi örtmesin | `prompts/modules/tickets/README.md` | T04 |
   | C4 | Seçilemeyen ortak cihazın ikonu soluk görünsün | `docs/07`, 14b | T05 |
   | C5 | 300 satırı aşan ekran ve bileşenler bölünür: `home_screen.dart` (401), `ticket_form_screen.dart` (342), `app_illustration.dart` (316), `maintenance_form.dart` (314), `assignment_form.dart` (309). Kuralın dışındaki `app_router.dart`, `permissions.dart`, `asset.dart`, `enums.dart`, `app_colors.dart` tablo ve modeldir, bölünmez | `docs/03` | Var olan testler değişmeden geçer |
   | C6 | Yatayda çentik payı: `PagedListView` ve arama dışındaki ekranlar da denetlenir | Adım 13, E9 | T06 |
   | C7 | Durum değişince cihaz detayının en alta kayması (bir kez görüldü): yeniden denenir, tekrarlanmazsa yazılır | `prompts/modules/assets/README.md` | E2 |
   | C8 | 32 ekran K1 - K34 ile tek tek gözden geçirilir; bulunanlar listelenir | `docs/07`, takvim | Golden |

7. **DUR 3:** İkonun, avatarların ve C8 listesinin görüntülerini, TalkBack ve `integration_test` sonuçlarını göster.
8. **Parça 6: Bağımsız denetim** · 30 Aralık
   1. **Kullanıcı** yeni bir Claude oturumu açar ve `independent-review.md` sonundaki metni yapıştırır. Bu sırada bu oturumda test ve derleme çalıştırılmaz.
   2. Kullanıcı sonucu bu oturuma yapıştırır. Her bulgu kaynağından doğrulanır: **düzelt**, **belgele** veya **geçersiz (kanıtıyla)**.
   3. **DUR 4:** Sınıflandırılmış listeyi göster. Düzeltmeler 31 Aralık sabahı yapılır; önce "kritik" olanlar.
9. **Parça 7: Çevrimdışı okuma (FR-63)** · 29 Aralık'a alındı (kullanıcı, 2026-12-29; bakım listesi de kapsamda), yalnızca kod ve otomatik test; emülatör denemesi 31 Aralık. Kurallar `docs/03`'te. Test: T07 - T10; E3.
10. **Parça 8: Form taslağı (FR-64)** · **Kapsam dışı (karar 2026-12-31), yapılmadı**; T11 - T13 ve E4 de düştü. Gerekçe: `docs/02`. Asıl plan: 31 Aralık sabahı. Kurallar `docs/03`'te. Test: T11 - T13; E4. 12.00'ye kadar bitmezse kod geri alınır, FR-64 kapsam dışı yazılır.
11. **DUR 5 (kod dondurma):** Test sayısı, CI, denetim düzeltmeleri, E3 ve E4 sonuçları. Onaydan sonra Parça 9 başlar.
12. **Parça 9: Teslim paketi (R01, R10, R18)** · 31 Aralık öğleden sonra
    1. **APK:** S3 kararındaki imzayla `flutter clean` sonrası `flutter build apk --release --split-per-abi` ve bulut ayarı. Anahtar deposu repo dışındadır; parolasını kullanıcı girer.
       APK'nın içinde parola aranır (sonuç 0 olmalı). Emülatöre kurulup üç rolle açılır (E5).
    2. **README:** proje özeti, CI rozeti, mimari şeması (Mermaid), ekran ve tablo sayısı, APK kurulumu, geliştirici kurulumu, rol başına ekran görüntüleri, demo hesapları (**parolasız**;
       "parola teslimle birlikte ayrıca iletilir"), PDD akışı ve bir özelliğin izi (FR → doküman → prompt → commit → test), bilinen sınırlar (sunucunun uyanması, iOS).
    3. **Video senaryosu** `docs/demo-video.md`: 3-4 dakika; sahne, süre, hesap, ekranda yapılacak, söylenecek cümle. Videoyu kullanıcı çeker. Çekimden önce sunucu uyandırılır.
    4. **Bulut sunucusunun açık kalması** (kullanıcı isteği, 2026-12-29). Aşağıdaki "Sunucu kesintisi ve uyanık tutma" bölümüne uyulur: önce log incelemesi, sonra zamanlanmış
       iş eklenir. Karar (kullanıcı, 2026-12-29): iş 31 Aralık'ta, bu parçada eklenir; 30 Aralık'ta sunucunun açık olması gerekmez, Neon kotası korunur. Eklendikten sonra **bir kez
       çalıştığı doğrulanır** (elle başlatma ve ilk zamanlanmış çalışma).
    5. **DUR 6:** README'yi, APK boyutunu ve SHA-256 değerini, Release metnini göster. Onaydan sonra `v1.0.0` etiketi ve GitHub Release yayımlanır; indirilen dosyanın SHA-256'sı karşılaştırılır.
13. **Parça 10: Demo parolaları (R10, R12; karar S6)** · 2027-01-01, videolar ve `v1.0.1`'den sonra (kullanıcı onayı 2027-01-01)

    **Neden:** eski parola kısaydı ve geliştirme boyunca kullanıldı; sekiz hesap da internette yaygın bir örnek özeti taşıyor (Bulgu 3). Teslimde hocaya yeni ve yalnızca ona iletilen bir parola verilir.

    1. **Yeni parola:** kullanıcı kendi terminalinde `zsh tool/new_demo_password.sh` çalıştırır. Betik gizli okur (iki kez, en az 12 karakter; adb'nin sorunsuz yazdığı harf, rakam, `.`, `_`, `-`) ve `~/.itops-env`'e
       `NEW_DEMO_PASSWORD` olarak yazar (600).
    2. **Kapsam: 61 hesabın hepsi, numarayla** (1 - 9, 60 - 111): 1 `ADMIN`, 5 `IT_STAFF`, 55 `EMPLOYEE`; 5'i kapalı, 1'i onay bekliyor (Burak, durumu değişmez). `elcin.tuna` ve `ceren.aktas` ile sonradan açılan hesapların
       parolasını başvuran seçer; numaraları listede olmadığı için dokunulmaz.
    3. **Yol:** backend'de yöneticinin başkasının parolasını sıfırladığı bir uç yoktur (`/auth/change-password` yalnızca kişinin kendisi içindir). Bu yüzden `tool/change_demo_passwords.py apply` tek veritabanı işlemi yapar:
       her hesaba ayrı tuzlu BCrypt özeti (`tool/BcryptBatch.java`, backend'in sınıfı ve maliyeti 10), sayaç 0, kilit boş. Arada değişen bir hesap varsa veya sayı 61 değilse işlem tümüyle geri alınır. `must_change_password`, rol ve
       durum değişmez.
    4. **Denetim kaydı:** aynı işlemde tek satır: `PASSWORD_RESET`, kişi boş (uygulamada "Sistem"), notta hesap sayısı. Hiçbir kişi adına satır eklenmez.
    5. **Yedek ve geri dönüş:** değişmeden önce eski özetler `~/.itops-keys/parola-yedek-<zaman>.json` dosyasına yazılır (600, repo dışı). Geri dönüş: `python3 tool/change_demo_passwords.py restore <dosya>`, sonra `~/.itops-env`'deki
       `DEMO_PASSWORD` elle eski değerine çevrilir.
    6. **Doğrulama:** değişimden önce alınan üç token 401; üç rolde eski parola bir kez denenir ve 401, yeni parola 200 ve doğru rol; rastgele beş hesap daha yeni parolayla girer; 61 özet yeni, sayacı dolu hesap 0. Sonra `finish`
       ortam dosyasını günceller ve `tool/integration_test.sh readonly cloud` emülatörde üç rolle, hiçbir kayda yazmadan çalışır. Repoda eski parola aranır.
    7. **Prova (2027-01-01):** geçici yerel veritabanı ve sunucuda baştan sona çalıştı: 59 hesap değişti, 22 kontrol geçti, geri yükleme eski parolayı geri getirdi. Veritabanı sonra silindi.
14. **Parça 11: Kapanış** · 31 Aralık akşamı ve 1 Ocak sabahı
    1. `PROMPT_JOURNAL.md`'ye projenin genel özeti önerilir (DUR 8), onaylanırsa eklenir. `PROMPT_LOG.md`, `docs/07`, `CLAUDE.md` ve bölüm 10 güncellenir.
    2. 1 Ocak sabahı temiz bir klasöre `git clone` → README adımları → APK'yı Release'ten indirip kurma → üç rolle giriş (E6). README'deki her bağlantı açılır.
    3. **DUR 9:** Son `docs/07` tablosunu ve denenmeyenleri göster. Teslimi kullanıcı yapar.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez; C2 ve FR-63'ün bilerek değiştirdiği beklentiler bölüm 10'a yazılır.

### Sunucu kesintisi ve uyanık tutma (Parça 9, madde 4)

Neden araştırıldı (2026-12-31, aşağıda). Zamanlanmış iş 2026-12-31'de eklendi (karar: 15 Ocak'a kadar, Türkiye saatiyle 06.00 - 22.00); güncel saatler ve kota hesabı `docs/03` "Uyanık tutma"dadır, aşağıdaki öneri ilk plandır.

**Olay:** 29 Aralık 2026, yaklaşık 13.44 - 13.57 (UTC 10.44 - 10.57). `/api/health` 13 dakika boyunca cevap vermedi, sonra kendiliğinden 200 döndü. O sırada deploy yoktu.

**1. Nedenin aranması** (kullanıcı panelde bakar, yalnızca okur; gizli değer kopyalamaz)

1. `dashboard.render.com` → proje → `mobil-itops-manager` servisi.
2. **Events:** 29 Aralık 13.30 - 14.00 arasında "Deploy", "Instance failed", "Service suspended" veya yeniden başlatma var mı?
3. **Logs:** zaman aralığı 13.40 - 14.00 seçilir. Sırayla aranır: `Starting` / `Started` (açılış ne kadar sürdü, kaç kez denendi), `Hikari` veya `Connection` (Neon'a bağlanamadı mı),
   `OutOfMemory` veya `Killed` (512 MB yetmedi mi), `Exception`.
4. **Metrics:** aynı aralıkta bellek 512 MB'a dayandı mı, CPU sürekli dolu muydu?
5. **Workspace → Billing:** ücretsiz çalışma saatinin ne kadarı kullanıldı, çalışma alanında başka ücretsiz servis var mı?
6. `status.render.com` ve `neonstatus.com`: o saatte duyurulmuş kesinti var mı?
7. `console.neon.tech` → proje → **Monitoring**: bilgi işlem (compute) o saatte açılmış mı; **Usage**: CU-saat kullanımı.

**Sonuç (2026-12-31, Render API'si, yalnızca okundu; saatler UTC):**

| Saat | Ne oldu? | Kaynak |
|---|---|---|
| 10.44 | İlk cevapsız istek | O günkü deneme |
| 10.51.34 | Uygulama süreci başladı; öncesinde o saat için log yok | Log |
| 10.52.40 | Uygulama hazır (açılış 60,9 sn), veritabanına 4 sn'de bağlandı | Log |
| 10.57.07 | Uygulamaya ilk istek ulaştı | Log |

- Gecikmenin yaklaşık 7 dakikası süreç başlamadan önce, 4,5 dakikası uygulama hazırken ama istek gelmeden geçti. İkisi de uygulamanın dışındadır.
- Bellek en çok 278 MB (sınır 512 MB); `OutOfMemory`, hata veya uyarı satırı yok; o aralıkta servis olayı (deploy, çökme) yok.
- **Render'ın neden beklettiği bulunamadı.** API bunu vermiyor. Kodda düzeltilecek bir şey görülmedi; yeniden olabilir.
- Hesapta tek servis var. Ay boyunca açık kalınan süre bellek ölçümünden yaklaşık 16 saat; Render'ın resmî ücretsiz saat sayacı API'de yok.
- Neon: `max_connections` 901, dokümandaki tabloya göre üst sınır 2 CU. Alt sınır ve CU-saat SQL ile görülemiyor.

Loglar sınırlı süre saklanır, bu yüzden inceleme ertelenmez. Neden bulunamazsa "bulunamadı" yazılır, tahmin neden gibi yazılmaz.

**2. Zamanlanmış iş önerisi:** `.github/workflows/keep-awake.yml`, 31 Aralık 2026 - 15 Ocak 2027

| Konu | Öneri |
|---|---|
| Zaman | 10 dakikada bir, saat başı dışında: `7,17,27,37,47,57 * 31 12 *` ve `7,17,27,37,47,57 * 1-15 1 *` (UTC). Yıl yazılamaz; 15 Ocak'tan sonra dosya silinir, yoksa gelecek yıl yeniden çalışır |
| İstek | `GET /api/health/live`, `curl` ile, sınırlı süre ve az sayıda yeniden deneme. Veritabanına gitmez |
| Gizli bilgi | Yok: uç herkese açık, adres zaten repoda. `permissions: {}`, repo indirilmez |
| Hata | Render yalnızca CI yeşilse deploy eder. Uyarı olarak yazılır, çalışma kırmızı bitmez; yoksa aynı commit'in deploy'unu engelleyebilir (denenecek) |
| GitHub maliyeti | Repo herkese açık; standart çalıştırıcı dakikası ücretsizdir. 16 gün × 144 = 2304 çalışma |
| Doğrulama | `workflow_dispatch` ile bir kez elle başlatılır, cevabın 200 olduğu görülür; sonra ilk zamanlanmış çalışma `gh run list` ile kontrol edilir |

**Render saat hesabı** (sınır: çalışma alanı başına ayda 750 saat; devretmez, biterse servis ay sonuna kadar durur)

| Ay | Sürekli açık | Sonuç |
|---|---|---|
| Aralık | En kötü durumda bütün ay: 31 × 24 = 744 saat (işin eklediği: en çok 24) | 750'nin altında, pay 6 saat |
| Ocak | 15 × 24 = 360 saat | Pay 390 saat; 16 Ocak'tan sonra servis yine uyur |

Hesap, çalışma alanında **tek** ücretsiz servis varsa geçerlidir. İkinci bir servis sürekli açıksa Aralık'ta sınır aşılabilir; panelden bakılmadan iş eklenmez.

**Neon hesabı** (sınır: ayda 100 CU-saat). `/api/health/live` veritabanına gitmez, ama uyanık backend'in bağlantı havuzu (HikariCP 6.3.3) boştaki bağlantıyı varsayılan olarak 2 dakikada bir
yoklar; Neon'un 5 dakikalık uyku süresi bu yüzden hiç dolmayabilir. 0,25 CU'da en kötü durum: Aralık 24 × 0,25 = 6, Ocak 360 × 0,25 = **90 CU-saat**. Sınırın altında ama pay dardır; Neon
panelinden CU boyutu ve kullanım okunur, ilk günün sonunda yeniden bakılır.

**Garanti değildir:** GitHub zamanlanmış işleri yoğunlukta geciktirebilir veya atlayabilir. Render 15 dakika sonra uyuduğu için tek atlama bile uyutabilir. Uyanık tutma, 13 dakikalık kesintinin
nedenini de çözmez. Video ve teslimden önce `/api/health` yine elle denenir.

Kaynaklar: [Render ücretsiz plan](https://render.com/docs/free), [GitHub zamanlanmış işler](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows),
[Neon planları](https://neon.com/docs/introduction/plans).

### Ekran ve davranış

Yeni ekran yoktur. Değişen davranışlar: internetsizken beş liste son haliyle ve "son güncelleme" zamanıyla açılır, ekleme, arama ve süzgeç kapanır; uygulama ikonu ve açılış işareti; kullanıcı avatarının rengi role göre; yüzen düğme mesajı örtmez; yatayda çentik payı.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `docs/prompts/testing/testing.md`; `docs/` altındaki düzeltmeler |
| 2 | `NotificationService.java`, `NotificationQueryRepository.java`, `application.properties`, `application-test.properties`, `NotificationAuditIntegrationTest.java`; `docs/modules/notifications.md` |
| 3 | `integration_test/roles_test.dart`, `test_driver/integration_test.dart`, `tool/integration_test.sh`; `pubspec.yaml`, `pubspec.lock` |
| 4 | `test/accessibility/`; denetimin gösterdiği ekranlar |
| 5 | `android/app/src/main/res/`, `AndroidManifest.xml`; C2 - C6'nın ekran ve bileşenleri; `test/golden/images/` |
| 6 | Bulgu tablosu bölüm 10'a |
| 7 | `lib/services/list_cache.dart`, `lib/providers/paged_list_provider.dart`, `lib/widgets/paged_list_view.dart`, beş liste ekranı ve modeli, `lib/main.dart`, `AndroidManifest.xml` |
| 8 | Kapsam dışı, dosya yok |
| 9 | `README.md`, `docs/demo-video.md`, `android/app/build.gradle.kts`, `.github/workflows/keep-awake.yml` (onaylanırsa); GitHub Release (repo dışı) |
| 10 | Repoda dosya değişmez |
| 11 | `docs/prompts/PROMPT_JOURNAL.md`, `PROMPT_LOG.md`, `docs/07-requirements-checklist.md`, `CLAUDE.md` |
| Görüntü | `docs/screenshots/final-*.png` |

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR noktalarında orada yazılanlar; en sonda öz denetim cevapları ve denenmeyenler.

### Kod

| Konu | Dosyalar |
|---|---|
| Çevrimdışı okuma | `lib/services/list_cache.dart`, `lib/widgets/offline_banner.dart`, `offline_filter_note.dart`, modellerde `toCacheJson` |
| Hatırlatma | backend `NotificationService`, `SchedulingConfig` |
| Token iptali | backend `JwtService`, `AppUserDetailsService` |
| İmza ve ikon | `android/app/build.gradle.kts`, `tool/create_release_key.sh`, `tool/build_app_icon.py` |
| Gösterim | `tool/demo.sh`, `.github/workflows/keep-awake.yml` |

Derleme: `flutter build apk --release --split-per-abi --dart-define-from-file=config/cloud.json`.

## 7. Kabul kriterleri ve test planı

**Açık isterler: ne zaman ✅ olur?**

| İster | Kapanma koşulu | Parça |
|---|---|---|
| R01, R18 | Release APK emülatörde üç rolle açılır (E5) ve Release'ten indirilip kurulur (E6) | 9, 11 |
| R02, R27 | 22 tablonun her birinin hangi ekranda veya kuralda kullanıldığı yazılı; kullanılmayan varsa açıkça belirtilir. AC-08, AC-17, AC-18 kanıtlı | 1 |
| R08 | T01, T02, T06 geçer; C8 tamam | 4, 5 |
| R09 | `lib/` içinde sabit veri taraması 0; I1 - I3 buluttan geçer | 1, 3 |
| R10 | Release sürümü `http://` adresini reddeder, APK'da parola yok, parolalar değişti | 9, 10 |
| R12 | Oturum: yeniden açılışta sürer, çıkışta silinir, süre dolunca mesaj (`docs/07`'deki kanıtlar) ve yeni parolayla giriş | 10 |
| R13, R15 | I4 ve I5: yetkisiz adres yönlenir, yetkisiz istek telefondan 403 alır | 3 |
| R19, R24, R30, R31, R33 | Parça 1'in fark listesi kapandı; `testing.md` dolu | 1 |
| R21, R22, R29, R32 | Her FR için doküman, prompt, commit ve test bulunur; bulunamayan listelenir | 1 |
| R23 | Son testler, `integration_test` ve AC tablosu tamam | 1, 3, 11 |

**Otomatik testler**

| No | Tür | Senaryo | Karşılığı |
|---|---|---|---|
| B01 | Backend | Açılışta üretim: o gün üretilmediyse bir kez, üretildiyse yok; ikinci çalışmada çift bildirim yok; test ortamında kapalı | FR-41, FR-45 |
| T01 | Ekran | Veri yüklenmiş bütün ekranlar, açık ve koyu: `labeledTapTargetGuideline`, `androidTapTargetGuideline`, `textContrastGuideline` | NFR-10, NFR-11 |
| T02 | Ekran | %130 yazı, 360 dp ve yatay: 32 ekranın her birinin testi var mı; eksikler eklenir | NFR-05, NFR-10 |
| T03 | Birim | Üç rolün avatar rengi, iki temada en az 4,5:1 | NFR-11 |
| T04 | Ekran | Mesaj görünürken yüzen düğmenin alanı ile şerit kesişmez | R08 |
| T05 | Ekran | Seçilemeyen satırın ikonu, yazısıyla aynı soluklukta | R08 |
| T06 | Ekran | Çentik payıyla yatayda başlık ve içerik aynı hizada | NFR-05 |
| T07 | Birim | Saklama: yalnızca filtresiz ilk sayfa; anahtarda kullanıcı numarası; bozuk kopya yok sayılır; fiyat yazılmaz | FR-63 |
| T08 | Birim | Kopya yalnızca ağ hatasında kullanılır; 401, 403 ve 5xx'te kullanılmaz | FR-63 |
| T09 | Ekran | Beş listede şerit ve zaman, kapalı ekleme düğmesi; kopya yoksa eski hata ekranı | AC-20, AC-14 |
| T10 | Birim | Çıkışta ve oturum bitince kopyalar ve taslaklar silinir; başka kullanıcı görmez | FR-63, FR-64 |
| T11 | Kapsam dışı | Üç formda taslak: arka plana geçince yazılır, yeniden açınca gelir | AC-21 |
| T12 | Kapsam dışı | Kaydedince ve "Değişiklikler kaybolacak" onayında silinir; "Taslağı sil" formu boşaltır | FR-64 |
| T13 | Kapsam dışı | Parola alanı olan formda taslak yoktur | FR-64, NFR-06 |

**`integration_test`** (emülatör, bulut, profile sürümü)

| No | Rol | Senaryo | Kalıcı iz |
|---|---|---|---|
| I1 | `EMPLOYEE` | Giriş → menüde yönetim yok → kendi cihazı → talep formunda boş gönderim hatası → çıkış | Giriş kaydı |
| I2 | `IT_STAFF` | Giriş → genel arama "MOB-TEST-002" → cihaz detayı → "Arızalı" → "Müsait" → çıkış | Giriş kaydı, 2 durum değişikliği (S5) |
| I3 | `ADMIN` | Giriş → kullanıcı listesi → denetim kaydında I2'nin iki satırı → raporlar, Maliyet sekmesi → çıkış | Giriş kaydı |
| I4 | `EMPLOYEE`, `IT_STAFF` | Yetkisiz adreslere (`/users`, `/audit-logs`, `/search` ...) gidince ana sayfa açılır | Yok |
| I5 | `EMPLOYEE`, `IT_STAFF` | Uygulamanın API istemcisiyle yetkisiz okuma ve **boş gövdeli** yazma 403 alır; yetki çalışmasaydı boş gövde 400 alırdı, kayıt oluşmazdı | Yok |

**Emülatör**

| No | Senaryo |
|---|---|
| E1 | TalkBack: giriş, ana sayfa, cihaz listesi ve detayı, bir form; her düğmenin adı ve sırası |
| E2 | İkon, açılış ve uygulama adı; C3, C4, C7; açık ve koyu |
| E3 | Beş listeyi aç → interneti kes → listeyi yeniden aç → şerit ve kapalı düğme → interneti aç → şerit kalkar |
| E4 | (Kapsam dışı) Yeni talebi yarıda bırak → uygulamayı kapat → aç → taslak gelir → sil. Gönderilmez |
| E5 | Release APK: kurulum, üç rolle giriş, cihaz, talep, rapor, kamera izni |
| E6 | Release'ten indirilen APK ve yeni parolayla son deneme |
| E7 | AC-15 (Parça 3): `docs/01`'deki altı adım, üç rolle tek akış; çalışanın kendi cihazı "Zimmetli" → "Bakımda" → "Zimmetli" |

**Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); `mvn test` tamamı geçer (Parça 2); CI iki işte de yeşil.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [ ] Bölüm 7'deki açık isterlerin hepsi kapandı mı? Kapanmayanın nedeni yazılı mı?
- [ ] AC-01 - AC-31'in her biri için nerede ve ne zaman denendiği yazılı mı?
- [ ] `testing.md`'deki sayılar komut çıktısıyla aynı mı?
- [ ] `git diff --stat` içinde `backend/` altından yalnızca Parça 2'nin dosyaları mı var? `database/` var mı? (Beklenen: hayır)
- [ ] Hatırlatmalarda beklenen sayı ile oluşan sayı aynı mı? İkisi kaç?
- [ ] `integration_test` arka arkaya iki kez geçti mi? `MOB-TEST-002` "Müsait" ve "İyi" mi?
- [ ] AC-15'te en fazla 1 talep ve 1 bakım mı oluştu? Çalışanın cihazı yeniden "Zimmetli" ve aynı kişide mi?
- [ ] Parola; repo geçmişinde, APK'da, derleme günlüğünde veya ekran görüntüsünde geçiyor mu? (Beklenen: hayır)
- [ ] 401 veya 403 alan kullanıcıya saklı veri gösteriliyor mu? (Beklenen: hayır) Hangi test bunu deniyor?
- [ ] Çıkıştan sonra telefonda kopya veya taslak kalıyor mu? (Beklenen: hayır)
- [ ] TalkBack turu yapıldı mı, yoksa "denenmedi" mi yazıldı?
- [ ] Bağımsız denetimin her bulgusunun sonucu yazılı mı?
- [ ] Release APK, son commit'ten mi üretildi? Etiketin commit'i ile aynı mı?
- [ ] Eski parola üç rolde de reddediliyor mu?
- [ ] README adımları temiz klasörde denendi mi?
- [ ] Beklentisi değişen testler bölüm 10'da mı?
- [ ] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| 29 Aralık'a çok iş sığmaz | Cila 31 Aralık'a taşar | Sıra önceliğe göredir; C1 ve C3 önce, C5 en son. Kalan 31 Aralık sabahına geçer |
| Gün kayar | Teslim paketi sıkışır | Önce form taslağı, sonra çevrimdışı okuma ertelenir; teslim paketi ertelenmez |
| Geç değişiklik çalışan ekranı bozar | Teslimde hata | 31 Aralık 14.00'te kod dondurma; C5'te davranış testleri değişmez |
| Açılışta üretim, sunucu her uyandığında çalışır | Silinen hatırlatma aynı gün döner, denetim kaydı şişer | Günde bir kez kuralı; B01 |
| `integration_test` yarıda kalır | Test cihazı "Arızalı" kalır | Betik durumu okur ve düzeltir (Parça 3) |
| Emülatörde bellek azalır | Ekran yavaşlar, yazılan metin bozulur | `-gpu host`, Gradle süreci önceden kapatılır, profile sürümü |
| İmza anahtarı kaybolur | Aynı imzayla güncelleme yapılamaz | Repo dışında durur; kullanıcı yedek alır |
| Release sürümü profile'dan farklı davranır | Kamera veya giriş çalışmaz | E5, Release yayımlanmadan yapılır |
| Parola değişimi yarıda kalır | Hesaplara girilemez | Tek işlem; hata olursa `ROLLBACK`; eski özetler yedeklenmez, araçla yeniden üretilir |
| Video çekilirken sunucu uyur | 75 saniyeye varan bekleme | Çekimden önce uyandırılır; senaryonun ilk satırıdır |
| Bağımsız denetim büyük bir eksik bulur | Kapsam değişir | 30 Aralık'ta yapılır; düzeltme için 31 Aralık sabahı ayrılmıştır |
| Render veya Neon teslim günü kapalı olur | Uygulama açılmaz | Video ve ekran görüntüleri kanıt olarak repoda ve Release'te bağlantılıdır |

## 10. Sonuç ve sapmalar

_Parça bittikçe doldurulur._

**Parça 1 (2026-12-28).** Kod ve backend değişmedi. Bulunan farklar:

| Fark | Yapılan |
|---|---|
| `03`: CI test sayıları (474, 228), bulut adresi, oturum süresi ve paket satırları eskiydi | Güncellendi (1123, 241) |
| `03`: "HTTP yalnızca debug sürümünde" yazıyordu; kod profile sürümünde de kabul ediyor | Doküman düzeltildi. Release'te reddedilmesi testli, Parça 9'da denenecek |
| `03`: `role == ...` yasağı, metin seçiminde kullanılan üç yeri açıklamıyordu | Kural netleştirildi: yasak, yetki kararı içindir |
| `04`: `audit_logs` "mobilde yok", `departments` "dolaylı" yazıyordu; ekranları Adım 13'te geldi | Güncellendi |
| `04`: hatırlatmanın yeniden oluşacağı silme onayında yazıyor deniyordu; Yardım'da yazıyor | Güncellendi |
| `05`, `dashboard.md`, `design-system.md`: silinen `ComingSoonScreen` duruyordu | "Kaldırıldı" yazıldı |
| `design-system.md` K14: 32 golden | 106 yapıldı |
| `01`: backend'in kopyalanması gelecek zamandaydı | Güncellendi |
| `pubspec.yaml`: `cupertino_icons` kullanılmıyor, `03`'te de yazmıyordu | Kaldırıldı (Parça 3a) |
| README: "Geliştirme aşamasında" ve bulut ayarı olmayan `flutter run` | Komut 2026-12-31'de düzeltildi; gerisi Parça 9'da |

Karşılaştırılıp fark bulunmayanlar: 22 tablonun kolonları, 32 ekranın rotaları, yetki tablosu, mobilin çağırdığı 64 uç, modül dokümanlarının 11 başlığı, doküman ve prompt'un
koddan önce yazılması (Adım 8-13), repo geçmişinde gizli değer. Modül dokümanlarındaki alan ve mesajlar yeniden tek tek okunmadı; onlar kendi adımlarında denetlenmişti.

**Parça 2 (2026-12-28), `5aaca16`.** Sunucu açılınca ve 07.00'de aynı üretim çalışır; sistem o gün ürettiyse ikincisi bir şey yapmaz.

| Kontrol | Sonuç |
|---|---|
| Testler | Backend 246 geçti (5 yeni; ikisi önce kırmızıydı). Yerel `itops_mobile` ile sunucu iki kez açıldı: 147, sonra 0 bildirim |
| Beklenen / oluşan | 135 / 135 (84 garanti, 51 geciken bakım); altı alıcının her birinde de aynı. Toplam bildirim 850 → 985 |
| CI ve deploy (UTC) | Backend işi 17.40.00, mobil iş 17.42.10'da bitti; yeni sürüm 17.43.58'de açılıp üretimi yaptı. Backend işi bittikten sonra mobil iş sürerken üretim yoktu. Render'ın Events sayfasına bakılmadı |
| Sağlık | `/api/health` 200 (0,98 sn), `/api/health/live` 200, tokensız istek 401 |
| Kalıcı kayıt | 135 bildirim, 1 denetim satırı (#206) |

- **Sapma:** ayar dosyaları değişmedi, çünkü `app.scheduling.enabled` anahtarı zaten vardı ve testte kapalıydı. Onların yerine `SchedulingConfig.java` ve `SchedulingConfigTest.java` değişti.
- **Bulutta henüz görülmeyenler (testli):** aynı gün ikinci açılışta üretim olmaması, silinen hatırlatmanın ertesi gün dönmesi.
- Backend push'u, önceki doküman commit'inin (`744a449`) süren CI'ını iptal etti; içeriği `5aaca16` ile sınandı.

**Parça 3a (2026-12-28).** Parça 3 kullanıcı kararıyla ikiye bölündü: 3a emülatör gerektirmeyen kısım, 3b senaryoların emülatörde ve bulutta çalıştırılması ile AC-15.

| Kontrol | Sonuç |
|---|---|
| Yazılanlar | Üç rolün akışı (I1 - I5, AC-07 dahil), AC-15 tek akış, yazma bekçisi ve 6 testi, çalıştırma ve kapatma betiği |
| Emülatörsüz prova | İki senaryo da Mac'te yerel sunucuyla geçti; yarıda kalma ve zorla kapatma denendi (`testing.md` "Buluta yazma güvenliği") |
| `cupertino_icons` | Kaldırıldı |
| Testler | 1235 mobil test geçti (6 yeni), analiz 0. Senaryolu profile APK derlendi, içinde parola yok; telefonda açılmadı |

- **Sapmalar:** Planda olmayan dosyalar: `integration_test/scenario_test.dart`, `integration_test/support/`, `tool/integration_run.py`, `tool/local_run/`, `test/integration_support/`. CI'ın biçim
  denetimi yeni klasörleri de kapsar; senaryolar CI'da çalışmaz. Üç rol, tek bir akış yerine rol başına bir testtir; I4 ve I5 ayrı test değil, rolün akışının içindedir.
- **3b için sıra:** emülatörde `rehearsal` (yerel sunucu) → `roles cloud` iki kez → `ac15 cloud` bir kez. AC-15'in bulutta tek hakkı vardır.

**Parça 3b (2026-12-29).** Senaryolar emülatörde çalıştırıldı. R09, R13 ve R15 kapandı.

| Kontrol | Sonuç |
|---|---|
| Emülatörde yerel sunucuyla prova | İki senaryo da geçti |
| Üç rol, bulut | Arka arkaya iki kez geçti; sayılar ve `MOB-TEST-002` ("Müsait", "İyi") aynı |
| AC-15 (E7), bulut, bir kez | Geçti: talep #311 (Kapalı), bakım #202 (Tamamlandı); `LT-0126` aynı kişide, "Zimmetli" |

- **Bulunan ve düzeltilen hata:** test robotu profile sürümünde form alanlarına yazamıyordu; test klavyesi kaydedildi. Uygulama kodu değişmedi.
- **Sapma (kullanıcı kararı):** senaryolar Elif ve Ayşe yerine Deniz ve Kerem'le çalışır, çünkü Elif'in girişi bulutta 401 aldı. AC-15'in bulutta tek cihazı `LT-0126`'dır.
- **Risk:** sunucu bir kez yaklaşık 13 dakika uyanmadı (önceki ölçüm 75,7 sn, uygulamanın bekleme sınırı 120 sn). Video ve teslim öncesi sunucu erkenden uyandırılmalıdır.
- **Denenmeyen:** telefonun gerçek klavyesi (senaryolar test klavyesi kullanır). Ayrıntı: `testing.md` "Buluta yazma güvenliği".

**Parça 4 (2026-12-29).** Otomatik denetim 31 ekranda, TalkBack turu beş ekranda yapıldı. NFR-10 karşılandı; R08 Parça 5'i (T06, C8) bekliyor.

| Bulunan sorun | Nasıl bulundu | Düzeltme |
|---|---|---|
| Arama alanının dokunma yüksekliği 24 dp | T01 | 48 dp oldu, görünüm aynı (`app_search_bar.dart`) |
| Boş arama alanının adı iki kez okunuyordu | T01 | Ad bir kez okunur |
| %200 yazıda giriş ve kayıt başlığı 16 piksel taşıyordu | T02 | Başlığın sınırı yazıyla büyür (`auth_layout.dart`) |
| Liste satırları, kartlar ve arama çubuğu "düğme" diye okunmuyordu | TalkBack; sonra teste eklendi, 15 sahnede çıktı | `pressable.dart` türü söyler; Yardım sorularında da eklendi |
| "Diğer" ekranında ad iki kez okunuyordu | TalkBack sonrası eklenen test | Avatar okunmaz |
| %200 yazıda cihazın sahibi satırdan kesiliyordu | Emülatör görüntüsü | Büyük yazıda alt yazı kesilmez (`app_list_row.dart`) |

- Her düzeltmenin testi önce kırmızı görüldü. 106 golden görüntünün hiçbiri değişmedi. 1639 test geçti, analiz 0.
- **CI:** ilk push'ta 19 kontrast testi Linux'ta kaldı (yazı kenarı farklı çizilir). Piksel kontrastı ayrı dosyaya alındı ve golden gibi yalnızca Mac'te çalışır; öbürleri CI'dadır.
- **Sapma:** kural %130 iken %200 de denetlendi (kullanıcı isteği). Alttan açılan paneller ve onay pencereleri T01 ve T02'de yok.
- **Denenmeyen:** kalan ekranlarda TalkBack, gerçek telefon, sesin kendisi. Satırın alt yazısının düzeltilmiş hali emülatörde görülmedi, testlidir.
- Görüntüler: `docs/screenshots/final-talkback-*.png`.

**Parça 5 (2026-12-29).** C1 - C8 yapıldı. Değişen golden: 6 (kullanıcı listesi 4, denetim ayrıntısı 2); 100'ü aynı.

| No | Sonuç |
|---|---|
| C1 | İkon, tek renkli hal, eski sürüm PNG'leri ve açılış işareti `tool/build_app_icon.py` ile kendi çizimimizden üretilir. Ad "ITOps Mobile". Emülatörde görüldü: Flutter logosu yok |
| C2 | Yönetici indigo, BT personeli yeşil, çalışan gri; kontrast iki temada en az 4,5:1; rol yazısı duruyor |
| C3 | Cihaz ve talep sekmesinde şerit düğmenin üstüne çıkar (telefon, yatay, tablet, %200 yazı testli) |
| C4 | Seçilemeyen cihazın ikonu yazısı kadar soluk; çalışan seçicide de aynı |
| C5 | `home_screen` 131, `ticket_form_screen` 276, `app_illustration` 67, `maintenance_form` 292, `assignment_form` 287 satır. Formlardaki tekrar `validateForm` ve `UnsavedChangesScope`'a taşındı |
| C6 | 40 sahne çentikle denetlendi. Raporlarda içerik çentiğe yapışıktı (16 dp eklendi). Sekme başlıkları geniş ekranda içerikten kayıktı (`AlignedAppBar`) |
| C7 | Ekran testinde tekrarlanmadı. Emülatörde denenmedi: buluta yazmak gerekirdi |
| C8 | 32 ekrana bakıldı: golden'lar, golden'ı olmayanlar için geçici görüntüler, açılış emülatörde. Bir bulgu düzeltildi: denetim ayrıntısındaki metin düğmesi 12 dp içerideydi |

- 1710 test geçti (71 yeni), analiz 0. Davranış testleri değişmedi; yalnızca `design_tokens_test.dart`'taki dosya adı istisnası taşındı.
- **Onay:** ikon, açılış, avatar renkleri ve 6 golden onaylandı (kullanıcı, 2026-12-29).
- **Bilinen kısıt (kullanıcı kararı, 2026-12-29):** tablette detay ekranının alt düğmeleri en fazla 720 dp'dir, kartlar tam genişliktedir; düğmeler kartlardan biraz içeride durur.
- **Emülatör (Pixel 8, bulut, Ahmet):** yalnızca okuma. Şerit, internet kapatılıp liste yenilenerek görüldü. Yanlış yazılan bir adresle bir kez başarısız giriş yapıldı; bir de başarılı giriş kaydı oluştu.
- **Denenmeyen:** Android 7 ve öncesinin ikonu, Android 13 temalı ikon, gerçek telefon, talep sekmesinde şerit (testli).
- Görüntüler: `docs/screenshots/final-ikon.png`, `final-acilis.png`, `final-golden-once-sonra.png`, `final-avatar-renkleri.png`, `final-mesaj-seridi.png`, `final-secilemeyen-cihaz.png`, `final-yatay-*.png`, `final-yazi-200.png`.

**Parça 7 (2026-12-29).** Kod ve otomatik testler bitti. **Emülatörde ve bulutta denenmedi** (E3, 31 Aralık); AC-20 bu yüzden yalnızca "Test".

| Konu | Sonuç |
|---|---|
| Listeler | Cihaz, talep, zimmet, bakım, bildirim: ilk açılıştaki halin ilk sayfası, en çok 20 satır |
| Sahiplik | Anahtarda kullanıcı numarası ve rol. `/auth/me` cevap vermeden okunmaz; çıkışta, 401'de, kullanıcı veya rol değişince silinir; 403 gelen listenin kopyası silinir |
| Hassas alan | Maliyet, firma, seri numarası, konum, not ve açıklama yazılmaz (`toCacheJson`); token ve parola hiç geçmez. Android yedeği kapatıldı |
| Yazma | Ekleme düğmesi, satır kaydırma, bildirim menüsü ve "Tümünü okundu yap" kapalı |
| Arama ve filtre | Çevrimdışıyken kapalı; aranan alanların ipucu yerine nedeni yazar. Etkin arama veya filtre sıfırlanınca saklanan listeye dönülür. QR simgesi soluktur, dokununca nedenini söyler |
| Testler | 1800 geçti (90 yeni), analiz 0. 4 yeni golden; var olan 106'sı değişmedi |
| Release APK | `flutter build apk --release --split-per-abi` ve bulut ayarıyla derlendi (şimdilik debug imzasıyla); telefonda açılmadı. Arama, filtre ve QR değişikliğinden sonra yeniden derlendi |

- **Onay:** parça ve golden görüntüler onaylandı (kullanıcı, 2026-12-29). Ardından kullanıcının sorusuyla arama, filtreler ve QR simgesi çevrimdışıyken kapatıldı; dört çevrimdışı golden bu yüzden yenilendi.
- **Sapma (kullanıcı kararı):** bakım listesi de kapsama alındı; onaylı metinde dört liste vardı. Parça, planlanandan bir gün önce yapıldı.
- **Sapma:** dosya listesinde olmayanlar değişti: `api_client.dart` (`isConnected`), `app_scaffold.dart`, `module_fab.dart`, `offline_banner.dart`, beş model.
- **Bulunan ve düzeltilen hatalar (yazarken):** ilk çözüm listeyi her dönüşte yeniden yüklüyordu; altı test bunun önceki kararı bozduğunu gösterdi. Yerine, sekmeye dokununca yalnızca okunmamış
  sayısı sorulur. Pasif düğmenin yazısı kontrast sınırının altındaydı.
- **Beklentisi bilerek değişen test:** `notification_list_screen_test.dart`, "okundu isteği başarısızsa ... menüde var". Ağ hatasından sonra menü artık kapanır; test sunucu hatasıyla (500)
  sürüyor, ağ hatası için ayrı test eklendi.
- **Bilinen kısıt:** sunucu uyurken gelen zaman aşımı da "Çevrimdışı" görünür; telefon bu ikisini ayıramaz. Kopya şifreli değildir, uygulamanın özel alanındadır.
- **Güncellenen dokümanlar:** `02`, `03`, `05`, `07`, `testing.md`, `design-system.md`, `notifications.md`.

**Parça 6 (2026-12-30 ve 31).** Denetimi ayrı bir oturum yaptı; rapor ve kapanış tablosu: [`docs/reviews/2026-12-30-bagimsiz-denetim.md`](../../reviews/2026-12-30-bagimsiz-denetim.md). Kararları kullanıcı verdi.

| Konu | Sonuç |
|---|---|
| Kapanan bulgular | 1, 2, 4, 5, 9, 10, 11 ve 8 (E3) |
| Teslim paketine kalanlar | 3 (parola değişimi, Parça 10), 6 ve 7 (Parça 9), 12 (uyanık tutma, Parça 9) |
| Yapılmadı; rapor teslimden sonrası için öneriyor | 13 (parola, departman ve çalışan değişikliklerinin denetim kaydı) |
| Backend | Parola değişince eski token'lar 401 alır. 252 test (6 yeni); üç senaryo önce kırmızı görüldü. CI yeşil. Yeni sürüm 08.54 UTC'de canlıda: parmak izi olmayan eski token 401, yeni token 200, `/api/health` 200. Parola değişiminin kendisi bulutta Parça 10'da görülecek |
| Mobil | Yeni token saklanır; tablette liste düğmenin üstünde biter. 1805 test (5 yeni), analiz 0, golden değişmedi |
| Buluta yazılan | Üç demo çalışan (111 - 113 numaralı, kalıcı) |

- **Beklentisi bilerek değişen testler:** parola değiştirme ucu 204 yerine 200 ve yeni token döner (`AuthIntegrationTest`, `SecurityWebMvcTest`, `AuthServiceTest`, `auth_repository_test`). `AuthIntegrationTest`'te
  geçici parolayla alınan token artık çalışmaya devam etmez, 401 alır.
- **Deploy ayrıntısı:** backend değişikliği ilk push'taydı (son commit'i `b85b0af`, `backend/`'e dokunmuyordu); CI yeşil olduktan 11 dakika sonra bile eski sürüm çalışıyordu. Son commit'i `backend/`'e dokunan ikinci push
  (`0c8b74a`) yaklaşık 2 dakikada canlıya geçti. Render API'sinde (yalnızca okundu) `b85b0af` için hiç deploy olayı yok, "atlandı" kaydı da yok. 28 - 31 Aralık'ta `backend/`'i değiştiren dört push'tan yalnızca bunun son commit'i `backend/`'e dokunmuyordu ve
  yalnızca bu deploy olmadı. Render'ın son commit'e baktığı açıklamasıyla uyumludur, ama Render bunu bir kayıtta söylemiyor.
- **Denenmeyen:** parolanın uygulamadan değiştirilmesi bulutta (testli); üç demo çalışanla kayıt (adresler tek kullanımlık, hocaya bırakıldı). Tablet düzeltmesi emülatörde 800 dp'de görüldü, gerçek tablette denenmedi.

**Parça 7, emülatör denemesi (E3, 2026-12-31).** Pixel 8 emülatörü, release sürümü (`b85b0af`, debug imzası), bulut, Ahmet.

| Kontrol | Sonuç |
|---|---|
| Beş liste, uçak modunda | Zimmet 20 / 65, bakım 20 / 26, cihaz 20 / 151, talep 20 / 160, bildirim 20 / 29 kayıt; şerit ve son güncelleme zamanı var |
| Yazma | Zimmetle, Bakım planla, Cihaz ekle, Talep aç ve "Tümünü okundu yap" pasif |
| Arama, filtre, QR | Pasif, nedeni yazıyor; QR'a dokununca "QR okutma internet gelince açılır." |
| Uygulama çevrimdışı kapatılıp açıldı | Saklı veri görünmedi; "Sunucuya ulaşılamadı" ve "Tekrar dene". İnternet gelince oturum sürdü |
| İnternet geldi | Şerit kalktı, toplam ve ekleme düğmesi geri geldi |
| Bulut | Cihaz, talep, zimmet, bakım ve bildirim sayıları aynı; yalnızca giriş kayıtları eklendi |

Görüntüler: `docs/screenshots/final-cevrimdisi-*.png`, `final-tablet-kullanicilar.png`. **Denenmeyen:** `IT_STAFF` ve `EMPLOYEE` ile çevrimdışı okuma, çıkıştan sonra kopyanın silinmesi (testli).

**Parça 9 (2026-12-31).**

- **İmzalı APK:** anahtar repo dışında, RSA 4096, imza sahibi `CN=ITOps Mobile`; sertifika SHA-256 `c20d69b0…ba9574`. Üç mimari: arm64 29,1 MB, armeabi-v7a 25,1 MB, x86_64 31,6 MB. Altı gizli değer (demo, veritabanı ve anahtar
  parolaları, `JWT_SECRET`, Neon adresi) üç APK'nın açılmış içeriğinde arandı: 0.
- **E5:** arm64 APK temiz kuruldu, tanıtım açıldı; Ahmet, Deniz ve Kerem girdi, menüleri rollerine göreydi, çıkış yaptılar. Görüntüler: `docs/screenshots/readme-*.png`. Diğer iki APK kurulmadı.
- **README** tamamlandı. **Release:** `v1.0.0`.
- **Uyanık tutma:** `keep-awake.yml` eklendi, güvenilir çalışmadı ve yedek kaldı; asıl çözüm 2027-01-01'de kurulan cron-job.org işidir (`docs/03` "Uyanık tutma").
- **Sürüm 1.0.1 (2027-01-01):** yalnızca görünüm ve sürüm numarası. Üç APK aynı anahtarla imzalandı (sertifika özeti 1.0.0 ile aynı), yedi gizli değer arandı: 0. arm64 APK emülatörde 1.0.0'ın üstüne kuruldu, Kerem girdi, "Hakkında" 1.0.1 gösterdi. 1811 mobil test geçti.
  Release'e üç APK, `SHA256SUMS.txt` ve üç video yüklendi; yedi dosya girişsiz indirildi, APK özetleri ve videolar yereldekiyle aynı. Diğer iki APK kurulmadı.
- **Parça 10 (2027-01-01):** 61 hesabın parolası bulutta tek işlemde değişti. Değişimden önce alınan üç token 401 aldı. Ahmet, Deniz ve Kerem'de eski parola bir kez denendi ve reddedildi, yeni parola doğru rolle girdi; rastgele beş hesap daha girdi. Rol, durum ve zorunlu değişim bayrağı aynı kaldı, sayacı dolu hesap kalmadı (önceden iki hesapta birer hatalı deneme vardı). Denetim kaydına "Sistem" adına tek satır eklendi (#308). Salt okuma entegrasyon testi emülatörde üç rolle geçti, canlı kayıt sayıları değişmedi. Eski ve yeni parola repoda, git geçmişinde ve Release metinlerinde yok. Yedek: `~/.itops-keys/` (600, repo dışı).
- **Videolar ve gösterim listesi:** tamam (kullanıcı 2026-12-31'de üç ayrı videonun emülatörden otomatik çekilmesini istedi; 2027-01-01'de çekildi, `docs/videos/video-plani.md` bölüm 8; plan: `docs/gosterim-gunu.md`).

**Parça 11 (2027-01-01).**

| Kontrol | Sonuç |
|---|---|
| E6 | `v1.0.1`'in yedi dosyası girişsiz indirildi; APK özetleri tuttu, videolar yereldekiyle aynı. Emülatörde kurulu APK indirilenle birebir aynı; üç rolle açıldı |
| Temiz klon | `flutter pub get`, analiz, biçim, `sync_prompts.py --check` ve betik testleri geçti. Klondan debug APK daha sonra derlendi (aşağıda), yerel veritabanı kurulumu yeniden yapılmadı |
| Gizli bilgi | 1099 dosya ve 222 commit'in farkları tarandı: 7 gizli değer, JWT, özel anahtar, Neon ve API anahtarı biçimi, hassas dosya adı 0. Telefon biçimindeki değerler uydurma örneklerdir (`0532 000 00 00` gibi) |
| QR | `releases/latest` → `v1.0.1` |
| Yetki reddi | `tool/show_forbidden.py`: yönetici 200, çalışan 403 (üç okuma, bir ekleme) |
| Canlı CRUD provası | **Yapılmadı:** oluşturulup düzenlenip silinebilen tek kayıt türü yok; seçenekler `docs/gosterim-gunu.md`'de |
| Dış izleme | `/api/health/live` 200. cron-job.org paneli görülmedi, kurulum kullanıcı beyanıdır. İş veritabanına gitmez ama sunucu uyanık kaldığı için Neon da uyanık kalır: en çok 90 / 100 CU-saat |

**Parça 11 eki: yeni plan (2027-01-01).** Teslim 3 Ocak'ta zip ile, gösterim 3 - 13 Ocak arasında haber verilmeden.

| İş | Sonuç |
|---|---|
| Neon kotası | İki Render değişkeniyle havuz son bağlantıyı bırakıyor; yerelde 143 saniyede 0 bağlantı. Proje sahibi ekledi, bulutta doğrulandı: bağlantı 200 saniyede 0, Neon uyudu, ilk istek 1,7 saniye (`docs/03` "Uyanık tutma") |
| Canlı akış provası | Yapıldı: yorum eklendi, görüldü, silindi; Lojistik'in açıklaması değişti ve geri alındı. 11 tablonun sayısı aynı, #174 satırı birebir aynı. Denetim kaydına bir silme satırı ve girişler eklendi |
| Her gün hazır olma | `docs/gosterim-gunu.md` 15 dakikalık liste, `tool/system_check.sh` |
| Prompt'lardaki bozuk metinler | `tool/screen_texts.py` Dart metinlerini iç içe tırnaklarla doğru okur; 27 dosyanın satırı yenilendi, bozuk parça 0. Yeniden üretim ölçümü aynı: 76 dosya, en düşük %90, ortalama %98 |
| Temiz klon | GitHub'dan klonlandı; `pub get`, analiz, 1619 test ve debug APK geçti. README'ye eksik olan klonlama, test ve debug APK adımları eklendi |
| Teslim zip'i | `tool/make_delivery_zip.py`; içi betikle denetlenir |

**Parça 8.** Yapılmadı; FR-64 kapsam dışı (kullanıcı kararı, 2026-12-31).

- **Tarih ve commit'ler:** 2026-12-28 - 2027-01-01; `4f14762`'den kapanış commit'ine kadar. Parça parça: `PROMPT_LOG.md`.
- **Test sonucu:** 1811 mobil (110 golden), 252 backend, 47 betik testi; hepsi geçti.
- **Sapmalar (ne değişti, neden):** Bölüm 7, R19, R30, R31, R32 ve R33'ün Parça 1'de kapanacağını yazıyordu. Kapanmadılar: ilk üçü `testing.md`'nin onayını, R32 uzun
  dosyaların bölünmesini (Parça 5), R33 kalan parçaları bekliyor.
- **Bağımsız denetimin bulguları ve sonuçları:** yukarıda, Parça 6.
- **Bulunan ve düzeltilen hatalar:** her parçanın kendi kaydında; denetimden gelenler Parça 6'da.
- **Öz denetim cevapları:** kod yalnızca izin verilen parçalarda değişti; gizli bilgi repoda yok; denenmeyenler yazıldı; `docs/07`'de yalnızca zorunlu olmayan R34 açık.
- **Denenmeyenler:** gerçek telefon ve tablet, iOS, armeabi-v7a ve x86_64 APK'ların kurulumu. Tam liste: `testing/testing.md`.
- **Güncellenen dokümanlar:** `03`, `07`, `gosterim-gunu.md`, `README.md`, `CLAUDE.md`, `testing/testing.md`, denetim raporunun kapanışı, `PROMPT_LOG.md`, `PROMPT_JOURNAL.md`.

## Ek: Kararlar (kullanıcı, 2026-12-28)

| No | Konu | Karar |
|---|---|---|
| S1 | Buluttaki hatırlatmalar | Sunucu açılınca günde bir kez üretilir; testleri yazılır, CI ve Render kapısından geçer |
| S2 | Arıza kaydı (FR-65, FR-66) | Kapsam dışı; gerekçesi `docs/01` ve `docs/02`'de |
| S3 | APK imzası | Kendi anahtarımızla; anahtar repo dışında, parolasını kullanıcı girer |
| S4 | Form taslağı | **Yapılmadı, kapsam dışı (2026-12-31).** İlk karar: yalnızca yeni kayıt formlarında: eski taslak, bu sırada başkasının yaptığı değişikliği ezebilir |
| S5 | `integration_test`'in buluta yazması | Yalnızca `MOB-TEST-002`: "Arızalı" → "Müsait"; her çalıştırma kalıcı denetim satırları bırakır. **Ek (2026-12-28):** AC-15 bulutta denenir; en fazla 2 kalıcı kayıt (1 talep, 1 bakım), başlıkları `MOB-TEST` ile başlar, talep kapalı, bakım tamamlanmış veya iptal bırakılır; fazlası oluşursa durulur. Çalışanın kendi cihazı kullanılır: deneme sırasında "Bakımda", sonunda "Zimmetli" |
| S6 | Demo parolaları | Bütün örnek hesaplar tek işlemle, yaygın örnek özeti paylaşanlar ve Burak Arslan dahil (**2026-12-31'de genişledi**; ilk karar Burak'ı ve örnek özetli hesapları dışarıda bırakıyordu); yeni parolayı yalnızca kullanıcı `read -s` ile girer |
