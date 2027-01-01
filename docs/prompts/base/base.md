# Prompt: Ortak mimari kurallar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Katmanlar, kodlama ve isimlendirme, hata yönetimi, test, gizli bilgi; bütün modül prompt'larının uyduğu kurallar |
| Gereksinimler | R07, R08, R12, R17, R22, R23 · NFR-01, NFR-04 - NFR-07 |
| Dokümanlar | [`docs/03`](../../03-technical-architecture.md), [`docs/05`](../../05-ui-ux-guidelines.md) |
| Dosyalar | `lib/main.dart`, `lib/core/view_status.dart`, `lib/core/app_exception.dart`, `lib/core/formatters.dart`, `lib/providers/form_submit_provider.dart`, `lib/widgets/async_view.dart`, `lib/models/page_result.dart` |
| Commit'ler | `df9162b`, `57c04a9` - `29d3135` (temel); sonraki her modül commit'i bu kurallara uyar |
| Günlük | [Kayıt 3](../PROMPT_JOURNAL.md), [Kayıt 6](../PROMPT_JOURNAL.md) |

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

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz. Bu dosya tek başına özellik üretmez; her modülün uyduğu ortak kuralı ve nedenini toplar.

### Akış

- **Önce hazır olmalı:** `docs/01` - `docs/06` onaylı.
- **Bu dosya tanımlar:** katman sınırlarını, adları ve ortak davranışı.
- **Sonraki adım:** `project-setup.md` ve `api-client.md` bu kuralları ilk kez koda döker; sonra modüller gelir.
- **Bir isteğin yolu:** ekran provider metodunu çağırır → provider `loading` yayınlar ve repository'yi çağırır → repository JSON'u modele çevirir → `ApiClient` token ekler, hatayı `AppException` yapar → provider `data`, `empty` veya `error` yayınlar → ekran yeniden çizilir.

## 2. Amaç

On modül farklı günlerde yazılsa da aynı yapıda, aynı adlarla ve aynı hata davranışıyla çıksın; yeni bir ekran eskisini bozmadan eklenebilsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/03` | Katmanlar, "Durum yönetimi", "Hataların ele alınması", "Kodlama standartları ve isimlendirme" |
| `docs/05` | Loading / Error / Empty, responsive kurallar |
| `docs/06` | Yetki tablosu |
| Backend `ErrorResponse`, `GlobalExceptionHandler`, `DatabaseErrorMapper` | Hata biçimi ve mesajları |

### Veri

- Mobil veritabanına ulaşmaz; yalnızca API cevabındaki kaydı görür. Kaydın kuralını veritabanı, backend ve mobil ayrı ayrı denetler; son söz veritabanınındır.
- Model, backend DTO'suna yakın ve tekil adlıdır (`Ticket`). Zorunlu alan eksikse hata olur, 0 veya boş metin uydurulmaz.
- Yazma işleminden sonra repository `changes` ile haber verir; açık liste ve ana sayfa kendini yeniler.

### API

- Uçlar yalnızca `repositories/` içinde yazılır; yol `/v1/...` ile başlar, `/api` öneki `ApiClient`'tadır.
- Bağlanma 10 sn, cevap 20 sn; giriş, kayıt ve sağlık isteğinde 120 sn, çünkü ücretsiz sunucu uykudan uyanıyor olabilir.
- Sayfalı liste `page`, `size` (20) gönderir ve `PageResult` okur.

## 4. Kısıtlar

- Ekran `dio` veya `ApiClient` çağırmaz; provider `BuildContext` almaz; model HTTP bilmez.
- Kod üreten paket (`json_serializable`, `freezed`) eklenmez; her satır anlatılabilir olmalıdır.
- Yeni paket ancak modülün dokümanında nedeniyle yazıyorsa eklenir.
- `lib/` altında sahte veri, yorumdan çıkarılmış kod ve `print` bulunmaz.

### Roller ve yetkiler

- Her rol aynı uygulamayı kullanır; fark `can(role, action)` ile süzülür. Rol için ayrı ekran sınıfı yazılmaz.
- Yeni işlem eklenince önce `docs/06` satırı, sonra `AppAction` ve `allowedRoles`, sonra iki taraftaki yetki testi yazılır.

### Güvenlik

- Parola ve token koda, günlüğe, commit'e, ekran görüntüsüne ve prompt'a yazılmaz. Adres ve gizli olmayan ayar `config/*.json`'dadır.
- Kullanıcıya teknik ayrıntı (istisna adı, SQL, yığın izi) gösterilmez.
- Form düğmesi istek sürerken kapanır; aynı kayıt iki kez gönderilmez.

## 5. Adımlar ve onay noktaları

1. Modül dokümanını ve backend kaynağını oku; alan ve mesajı tahmin etme.
2. Sırayla yaz: model ve kural → repository → provider → ekran; her biri kendi testiyle.
3. Dört ekran durumunu `AsyncView` ile göster; yenileme hatasında eski veri kalır.
4. Ekran 300 satırı geçerse `widgets/` altında böl.
5. `dart format .`, `flutter analyze`, `flutter test`; geçince gereksinim numarasıyla commit.
6. Doküman, prompt'un 10. bölümü ve `PROMPT_LOG.md` güncellenir.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

| Durum (`ViewStatus`) | Ekranda |
|---|---|
| `loading` | İskelet; sayfa başlığı ve menü durur |
| `error` | İkon, `AppException.message`, "Tekrar dene" |
| `empty` | İkon, ne yapılabileceğini söyleyen mesaj, varsa düğme |
| `data` | İçerik; aşağı çekince yenilenir |

Alan hatası alanın altında, genel hata formun üstünde görünür. 409 cevabında girilenler silinmez. Geri dönülemeyen işlem onay ister; kaydedilmemiş formdan çıkarken sorulur.

**Kodda geçen diğer metinler** ({…}: değişken): "Girilen bilgileri kontrol edin." · "E-posta veya parola hatalı." · "Devam etmeden önce parolanızı değiştirmelisiniz" · "İşlem mevcut kayıtla çakışıyor. Sayfayı yenileyip tekrar deneyin." · "dd.MM.yyyy HH:mm" · "Daha eski" · "1 dakikadan az" · "Henüz kayıt yok"

## 6. Beklenen çıktı biçimi

Ayrı özellik üretilmez; kurallar özet kutusundaki ortak dosyalarda ve bütün modüllerde görülür.

### Kod

- Ad kuralları: dosya `snake_case.dart`; `XxxScreen`, `XxxProvider`, `XxxRepository`; özel üye `_` ile başlar; rota küçük harf ve çoğuldur (`/tickets/:id`).
- Boolean üye soru gibi okunur (`isReminder`, `isSubmitting`); işlem fiille başlar (`load`, `refresh`, `submit`).
- Yorum kodun ne yaptığını değil **nedenini** söyler.

| Ad | Görevi ve açık üyeleri |
|---|---|
| `main()` | Yalnızca servisleri oluşturur, genel provider'ları ağaca ekler ve uygulamayı başlatır (docs/03). |
| `ItOpsApp` | Üyeler: `ItOpsApp({config, apiClient, authRepository, authProvider, settings, listStorage, codeReader, clock})`, `config`, `apiClient`, `authRepository`, `authProvider`, `settings`. <br>`listStorage`: Son görülen listelerin saklandığı yer (FR-63). <br>`codeReader`: QR / barkod okuyucu; testte kamera olmadığı için yerine sahtesi verilir. <br>`clock`: Selamlamanın ve saklanan listelerin saati; testte sabitlenir. |
| `ViewStatus` (enum) | Veri çeken her ekranın ortak durumu (docs/03 "Durum yönetimi", NFR-01). |
| `AppErrorType` (enum) | Hata türleri. Her birinin ekrandaki davranışı docs/03'teki tabloda yazar. Üyeler: `network`, `validation`, `unauthorized`, `sessionExpired`, `mustChangePassword`, `forbidden`, `notFound`, `conflict`, `server`. |
| `AppErrorMessages` | Kullanıcıya gösterilen sabit metinler. Üyeler: `network`, `validation`, `unauthorized`, `sessionExpired`, `mustChangePassword`, `forbidden`, `notFound`, `conflict`, `server`. |
| `AppException` | Üyeler: `AppException(type, message, {fieldErrors, statusCode})`, `type`, `statusCode`. <br>`AppException.network()`: İnternet yok, sunucu kapalı veya zaman aşımı. Token silinmez. <br>`AppException.server({statusCode})`: 5xx, okunamayan cevap veya beklenmeyen her durum. Teknik ayrıntı gösterilmez. <br>`AppException.fromResponse({statusCode, data, path})`: Backend'in hata cevabını (ErrorResponse: status, message, fieldErrors...) çevirir. `path` isteğin yoludur; 401'in giriş isteğinden mi geldiğini ayırmak için gerekir. <br>`message`: Ekranda gösterilebilir Türkçe mesaj. <br>`fieldErrors`: Yalnızca 400'de: alan adı → hata mesajı (form alanının altında gösterilir, NFR-03). |
| `initializeFormatters()` | Türkçe tarih verisini yükler. `main` içinde, ilk ekrandan önce çağrılır; testlerde de gerekir. |
| `formatDate(date)` | 16.12.2026 |
| `formatLongDate(date)` | 26 Aralık 2026 Cumartesi |
| `formatMonth(month)` | Aralık 2026 |
| `formatShortMonth(month)` | Ara |
| `formatDateTime(time)` | 16.12.2026 14:30. Backend zamanı UTC gönderir, telefonun saatine çevrilir. |
| `formatTime(time)` | 14:30 |
| `relativeTimeStep` | Göreli zamanın değişebildiği en kısa süre; açık ekran bu aralıkla yeniden yazar. |
| `formatRelativeTime(time, now)` | "20 dakika önce", "3 saat önce", "Dün 14:05", "Perşembe 14:05", "18.12.2026 14:05". Gün sınırları telefonun yerel saatine göredir. `now` testte sabitlenir. |
| `DateGroup` (enum) | Listelerin tarih bölümü. Üyeler: `today`, `yesterday`, `thisWeek`, `older`, `DateGroup(label)`, `label`. <br>`of(time, now)`: Hafta pazartesi başlar. |
| `formatMinutes(minutes)` | "45 dakika", "3 saat 5 dakika", "2 gün 3 saat". En çok iki birim yazılır. |
| `formatMoney(amount)` | 12.500,00 ₺ |
| `formatNumber(value)` | Düzenlenebilir sayı metni: 23,8 veya 27 (binlik ayırıcı ve gereksiz ",0" yok). |
| `formatApiDate(date)` | Backend'in beklediği tarih biçimi: 2026-12-16. Ekranda gösterilmez. |
| `FormSubmitProvider` | Bir formun gönderim durumu (docs/03 "Durum yönetimi", `isSubmitting`). Form alanlarını ve parolayı tutmaz; yalnızca gönderimin nasıl gittiğini bilir. Üyeler: `FormSubmitProvider({wakeNoticeAfter})`, `isSubmitting`, `isWaking`. <br>`wakeNoticeAfter`: Bu süreyi geçen gönderimde "Sunucu uyanıyor" mesajı gösterilir. <br>`error`: Son gönderimin hatası. <br>`fieldError(field)`: Backend'in bu alan için verdiği hata (NFR-03). <br>`submit(action)`: `action`'ı çalıştırır; başarılıysa true döner. Gönderim sürerken gelen ikinci çağrı yok sayılır (çift dokunma). <br>`clearError()`: Kullanıcı alanı düzeltmeye başlayınca eski hata kalkar. |
| `AsyncView` | Veri çeken her ekranın ortak Loading / Error / Empty / Data görünümü (docs/05, NFR-01). Ekran yalnızca durumu ve veriyi verir; dört durumun görünümü her ekranda aynıdır. Üyeler: `AsyncView({status, builder, error, onRetry, emptyIcon, emptyMessage, emptyHint, emptyIllustration, emptyAction, loading})`, `status`, `emptyIcon`, `emptyMessage`, `emptyIllustration`. <br>`builder`: Veri varken gösterilecek içerik. <br>`error`: Hata durumunda mesajı gösterilir (teknik ayrıntı yok, NFR-04). <br>`onRetry`: "Tekrar dene" düğmesi; verilmezse düğme gösterilmez. <br>`emptyHint`: Boş durumda ne yapılacağını söyleyen açıklama. <br>`loading`: Gelecek içeriğin biçiminde iskelet; verilmezse liste iskeleti. <br>`emptyAction`: Boş durumda isteğe bağlı işlem düğmesi (örnek: "Yeni talep"). |
| `StatusMessage` | Ortada çizim + mesaj + isteğe bağlı düğme. Boş ve hata durumları ile açılış ekranı bunu kullanır. Kaydırılabilir olduğu için yazı büyütüldüğünde veya ekran yatayken taşmaz. Üyeler: `StatusMessage({icon, message, hint, illustration, detail, action, isError})`, `message`, `detail`, `action`, `isError`. <br>`icon`: Çizimin ortasındaki ikon; `illustration` verilirse kullanılmaz. <br>`hint`: Mesajın altındaki açıklama: ne yapılabilir? <br>`illustration`: Verilmezse hata veya boş durum çizimi kullanılır. |
| `PageResult` | Sayfalı liste cevabı (backend `PageResponse`). `page` 0'dan başlar. Üyeler: `PageResult({content, page, size, totalElements, totalPages})`, `content`, `page`, `size`, `totalPages`, `hasNext`. <br>`totalElements`: Bütün sayfalardaki toplam kayıt sayısı. |

**Ayrıntı adları.** `main()` tarih dilini kurar, `SettingsStorage` ile temayı okur ve `runApp` ile uygulamayı açar; `tokenStorage` testte değiştirilebilir. Biçimler: para `#,##0.00 ¤`, uzun tarih `d MMMM y EEEE`, ay `MMMM y`; süre gün (`days`) ve saat (`hours`) olarak yazılır.

**İlk bakışta yanlış anlaşılabilecek adlar.** Kod değiştirilmedi; anlamları şudur:

| Ad | Gerçek anlamı |
|---|---|
| `canSeeAssetCosts` | Bir cihazın fiyat ve fatura bilgisini görme (`ADMIN`, `IT_STAFF`). Kurumun maliyet raporu ayrı bir yetkidir: `reportCosts`, yalnızca `ADMIN` |
| `closingNoteLimit`, `maxTicketNote` (`permissions.dart`) | Yetki değil, talep notunun uzunluk sınırıdır |
| `AssetListRequest`, `TicketListRequest` | HTTP isteği değil; başka ekrandan listeye "şu süzgeçle açıl" isteği |
| `DashboardProvider`, `dashboard_summary.dart` | Ana sayfanın (`HomeScreen`) durumu ve sayıları |
| `AssignmentFormScreen.giveBack` | İade formu (backend'de `/return`). `return` Dart'ta ayrılmış sözcüktür, ad olarak kullanılamaz |
| `AppNotification` | Bildirimler modülündeki kayıt; Flutter'ın `Notification` sınıfı değildir |
| `CardAction` / `ActionBar` | Kartın altındaki yazı düğmesi / detay ekranının altındaki işlem çubuğu |
| Backend `CatalogService` | Kategori, tedarikçi ve satın alma |
| Backend `InsightService` | Yaşam döngüsü, risk ve departman maliyeti; mobil yalnızca yaşam döngüsünü kullanır |

## 7. Kabul kriterleri ve test planı

- NFR-01: dört durum bütün listelerde vardır. NFR-04: hata metinleri Türkçe ve tek dosyadadır.

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/widgets/async_view_test.dart` | 6 | loading: yalnızca iskelet · data: içerik gösterilir · empty: açıklama mesajı gösterilir · error: Türkçe mesaj ve "Tekrar dene" onRetry'ı çağırır · error: onRetry yoksa düğme gösterilmez · 360 dp ve %130 yazı büyütmede taşma olmaz (NFR-05) |
| `test/core/app_exception_test.dart` | 10 | 400: validation, backend mesajı ve alan hataları · 401 giriş isteğinde: unauthorized, backend mesajı (oturum sonu değil) · 401 diğer isteklerde: sessionExpired, sabit mesaj · 403 parola değişimi zorunlu: mustChangePassword · 403 diğer: forbidden, sabit mesaj · 404: notFound, sabit mesaj · 409: conflict, backend mesajı · 5xx ve bilinmeyen kodlar: server, teknik ayrıntı yok · gövde okunamazsa yedek Türkçe mesaj kullanılır · network hatası sabit mesaj taşır |
| `test/core/formatters_test.dart` | 9 | T07 tarih ve saat Türkçe biçimdedir (FR-16) · T07 backend'in UTC zamanı telefonun saatine çevrilir (FR-16) · T07 para: binlik nokta, ondalık virgül, iki basamak (FR-16) · T07 backend tarihi (FR-17) · dakika, saat, dün, bu hafta, daha eski · gece yarısından sonra son bir saat dakikayla yazılır, bölüm dündür · pazartesi günü önceki hafta "Bu hafta" sayılmaz · yıl başında hafta bölünmez; gelecekteki zaman "Az önce" · yaz saatine geçilen günün ertesi yine "Dün" ayrımını bozmaz |
| `test/providers/form_submit_provider_test.dart` | 5 | T11 gönderim sürerken ikinci çağrı yok sayılır (FR-01) · uzun sürerse isWaking olur, bitince kalkar (FR-01) · alan hataları okunur, temizlenir (NFR-03) · beklenmeyen hata teknik ayrıntı göstermez (NFR-04) · ekran kapandıktan sonra gelen cevap hata vermez |
| `test/core/design_tokens_test.dart` | 13 | T01 tarayıcı sabit değeri gerçekten bulur · T01 NFR-11 ekran ve bileşenlerde sabit değer yok · T02 NFR-11 ölçüler docs/05 tablosuyla aynı · T02 NFR-11 yazı boyutları docs/05 tablosuyla aynı · T07 NFR-12 geçiş süreleri 200-350 ms · 300 ms · animasyonlar kapalıyken 0 · tema iki temada da Inter kullanır · …: Türkçe harfler ve ₺ fontta var · T24 FR-70 iki kaynağın lisansı da lisans sayfasındadır · lib/ içinde Flutter'ın Icons sınıfı kullanılmaz · listedeki her ikonun sabiti ve fontta karşılığı var · FR-70 sürüm pubspec.yaml ile aynı |

- Test kuralları ve türleri: `testing/testing.md`. Testler gerçek sunucuya gitmez.

## 8. Öz denetim listesi

- [ ] `lib/screens/` altında `dio` veya `ApiClient` içe aktarılıyor mu? (Beklenen: hayır)
- [ ] Ekranda sabit renk, `fontSize` veya `role == ...` var mı? (Beklenen: hayır)
- [ ] Yeni alan backend kaynağından doğrulandı mı?
- [ ] Commit ve test adında gereksinim numarası var mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Kurallar iki yerde yazılıp ayrışır | Ortak bölüm tek kaynaktan betikle yerleşir; CI farkı yakalar |
| Büyük ekran dosyası okunmaz olur | 300 satır kuralı; Adım 14, Parça 5'te beş dosya bölündü |

## 10. Sonuç ve sapmalar

- Kurallar `docs/03` ve `docs/05` ile Adım 3'te onaylandı, Adım 5'te koda geçti ve sonraki modüllerde korundu. Bu dosyanın kendisi yeniden düzenlemede yazıldı; o günlerde kurallar `CLAUDE.md` ve `docs/03`'ten okunuyordu.
- **Bilinen istisna:** `app_router.dart`, `permissions.dart`, `asset.dart`, `enums.dart` ve `app_colors.dart` tablo ve modeldir, 300 satır kuralı uygulanmaz.
