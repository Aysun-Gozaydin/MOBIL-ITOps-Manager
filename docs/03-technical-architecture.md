# Teknik Mimari

> Flutter katmanları, durum yönetimi, API iletişimi ve kodlama standartları.

**Durum:** Onaylandı · **Tarih:** 2026-12-16 · **Karşıladığı isterler:** R07, R10, R12, R13, R17, R24
(bkz. `07-requirements-checklist.md`)

## Kararlar (2026-12-16)

| Konu | Karar | Neden |
|---|---|---|
| Durum yönetimi | `provider` + `ChangeNotifier` | Flutter dokümanlarında anlatılan en sade yöntem; az kavram, anlatması kolay |
| Navigasyon | `go_router` | Rotalar tek dosyada; oturum ve rol kontrolü tek `redirect` fonksiyonunda |
| HTTP | `dio` | Her isteğe token ekleme ve 401'i tek yerde yakalama (interceptor) hazır gelir |
| Görünüm | Material 3, indigo tohum renk, alt menü | Ayrıntı: `05-ui-ux-guidelines.md` |

## Katmanlı yapı (lib/ klasörleri)

Uygulama dört katmandan oluşur. Her katman yalnızca bir alttakini çağırır; ekran hiçbir zaman doğrudan HTTP isteği atmaz.

```mermaid
flowchart TD
    S["screens/ + widgets/<br/>Ekran: ne gösterilecek?"] --> P["providers/<br/>Durum: veri, yükleniyor, hata"]
    P --> R["repositories/<br/>Modülün API çağrıları, JSON → model"]
    R --> A["services/api_client.dart<br/>Dio, token, hata çevirme"]
    A --> B[("Spring Boot REST API")]
    M["models/"] -.-> P
    M -.-> R
    C["core/<br/>tema, router, yetki, hata sınıfı, ayarlar"] -.-> S
    C -.-> P
```

| Klasör | Görevi | Örnek dosyalar |
|---|---|---|
| `core/` | Uygulamanın tamamında kullanılan temel parçalar. İş mantığı içermez | `app_config.dart` (API adresi), `app_theme.dart`, `app_router.dart`, `permissions.dart`, `app_menu.dart`, `app_exception.dart`, `formatters.dart` |
| `models/` | Backend'den gelen verinin Dart sınıfları. `fromJson` / `toJson` elle yazılır | `user.dart`, `asset.dart`, `ticket.dart`, `page_result.dart`, `enums.dart` |
| `services/` | Modülden bağımsız teknik servisler | `api_client.dart`, `token_storage.dart`, `settings_storage.dart` |
| `repositories/` | Her modülün API uçları. Uç adresi yalnızca burada yazılır | `auth_repository.dart`, `asset_repository.dart`, `ticket_repository.dart` |
| `providers/` | Ekranın durumu: veriyi tutar, yükleniyor/hata bilgisini yönetir, değişince ekranı yeniler | `auth_provider.dart`, `asset_list_provider.dart`, `ticket_detail_provider.dart` |
| `screens/` | Ekranlar. Modül başına bir alt klasör | `screens/auth/login_screen.dart`, `screens/assets/asset_list_screen.dart` |
| `widgets/` | Birden çok ekranda kullanılan bileşenler | `async_view.dart` (Loading/Error/Empty), `status_chip.dart`, `confirm_dialog.dart`, `app_scaffold.dart` |

`main.dart` yalnızca servisleri oluşturur, genel provider'ları ağaca ekler ve `MaterialApp.router`'ı başlatır.

**Bağımlılık kuralı:** `screens` → `providers` → `repositories` → `services`. Ters yönde çağrı yoktur
(örneğin repository bir provider'ı bilmez). `models` ve `core` her katmandan kullanılabilir.

## Bir isteğin ekrandan backend'e yolculuğu

Örnek: `IT_STAFF` cihaz listesini açar (FR-13).

```mermaid
sequenceDiagram
    actor U as Kullanıcı
    participant S as AssetListScreen
    participant P as AssetListProvider
    participant R as AssetRepository
    participant A as ApiClient (Dio)
    participant B as Backend

    U->>S: "Cihazlar" sekmesine dokunur
    S->>P: load()
    P->>P: status = loading, notifyListeners()
    S-->>U: Yükleniyor göstergesi
    P->>R: fetchAssets(page: 0, query, status)
    R->>A: GET /api/v1/assets?page=0
    A->>A: Interceptor: Authorization: Bearer <token>
    A->>B: HTTPS isteği
    alt 200 OK
        B-->>A: JSON (PageResponse)
        A-->>R: Response
        R-->>P: PageResult<Asset>
        P->>P: status = data veya empty, notifyListeners()
        S-->>U: Liste veya "Henüz cihaz yok"
    else Hata (401, 403, 409, internet yok...)
        B-->>A: ErrorResponse JSON / bağlantı hatası
        A-->>R: AppException fırlatılır
        R-->>P: AppException
        P->>P: status = error, error = e, notifyListeners()
        S-->>U: Türkçe hata mesajı + "Tekrar dene"
    end
```

Adımlar kısaca:

1. **Ekran** kullanıcı hareketini provider'a iletir (`provider.load()`), kendisi veri çekmez.
2. **Provider** durumu "yükleniyor" yapar ve repository'yi çağırır.
3. **Repository** hangi uca hangi parametreyle gidileceğini bilir, gelen JSON'u modele çevirir.
4. **ApiClient** token'ı ekler, isteği gönderir; hatayı tek tip `AppException`'a çevirir.
5. Sonuç provider'da saklanır, `notifyListeners()` ekranı yeniden çizdirir.

## Durum yönetimi

`provider` paketi ve `ChangeNotifier` sınıfı kullanılır.

**İki tür provider var:**

| Tür | Ömrü | Nerede oluşturulur? | Örnekler |
|---|---|---|---|
| Genel | Uygulama açık kaldıkça | `main.dart`, `MultiProvider` | `AuthProvider` (oturumdaki kullanıcı, rol), `SettingsProvider` (tema), `NotificationBadgeProvider` (okunmamış sayısı, FR-42) |
| Ekran | Ekran açık kaldıkça | Ekranın kendisinde `ChangeNotifierProvider` | `AssetListProvider`, `TicketDetailProvider`, `FormSubmitProvider` (bütün formlar) |

**Her veri çeken provider'ın ortak alanları:**

| Alan | Anlamı |
|---|---|
| `status` | `ViewStatus` değeri: `loading`, `error`, `empty`, `data` |
| `error` | Son hata (`AppException`); ekranda mesajı gösterilir |
| veri alanı | Örnek: `List<Asset> items`, `Ticket? ticket` |
| `load()` / `refresh()` | Veriyi çeker; "Tekrar dene" ve aşağı çekerek yenileme (NFR-02) bunu çağırır |
| `isSubmitting` | Form gönderilirken düğmeyi kilitlemek için (çift gönderimi önler) |

Ekran bu alanları ortak `AsyncView` widget'ına verir; Loading/Error/Empty gösterimi her ekranda aynı olur (NFR-01).

**Kurallar:**

- Ekranda `setState` yalnızca o ekrana özel küçük görsel durumlar için kullanılır (örnek: parola gizle/göster).
  Backend'den gelen veri her zaman provider'da tutulur.
- Bir işlem başka bir ekranın verisini değiştiriyorsa (örnek: talep çözüldü), geri dönülen liste `refresh()` edilir. Repository'ler
  değişikliği `changes` ile haber verir. Başka modülün verisini de değiştiren işlemde (zimmet ve bakım cihazın durumunu değiştirir) ilgili ekranlar iki
  bildirimi `Listenable.merge` ile birlikte dinler.
- **Sayfalı listeler** `PagedListProvider`'dan türer (Adım 9): ilk sayfa, sonraki sayfa, yenileme, tekrar eden kayıt ve geç gelen eski
  cevabın atılması tek yerdedir. Alt sınıf yalnızca isteği ve filtrelerini tanımlar. Cihaz, talep, zimmet ve bildirim, bakım ve
  denetim kaydı (Adım 13) listeleri kullanır. Kullanıcı, kategori ve departman uçları sayfasızdır; kullanmaz. Satırı listeden silinen ekranda (bildirim, Adım 11) sonraki sayfanın numarası, sunucuda hâlâ listede
  olan yüklenmiş kayıt sayısından bulunur; yoksa sıra kayar ve bir kayıt atlanır.
- `context.watch` yalnızca `build` içinde, `context.read` yalnızca olaylarda (`onPressed`) kullanılır.

## API istemcisi

`services/api_client.dart` içinde tek bir `Dio` nesnesi bulunur; bütün repository'ler bunu kullanır.

| Ayar | Değer |
|---|---|
| Ana adres | `--dart-define=API_BASE_URL=...` ile verilir, `core/app_config.dart` okur. Adres kodda sabit yazılmaz |
| Geliştirme adresi | Android emülatörü: `http://10.0.2.2:8080`. HTTP yalnızca release dışındaki sürümlerde (debug, profile) kabul edilir |
| Yayın adresi | `https://mobil-itops-manager.onrender.com` (`config/cloud.json`), yalnızca `https://` (NFR-06) |
| Zaman aşımı | Normal istek: bağlanma 10 sn, cevap 20 sn. Uyanma kontrolü, giriş ve kayıt için ayrı kural: aşağıdaki "Sunucunun uyanması" |
| Ön ek | Bütün uçlar `/api/v1/...` |
| Token | Interceptor her isteğe `Authorization: Bearer <token>` ekler (giriş ve kayıt hariç) |
| Sayfalama | Liste uçları `PageResponse` döner: `content`, `page`, `size`, `totalElements`, `totalPages`. Mobilde `PageResult<T>` modeline çevrilir; liste sonuna gelince sonraki sayfa yüklenir |

### Backend'in hata biçimi

Backend bütün hataları aynı JSON biçiminde döner (`GlobalExceptionHandler`, `SecurityConfig`; 2026-12-16'da kaynak koddan okundu):

```json
{
  "timestamp": "2026-12-16T10:00:00Z",
  "status": 409,
  "error": "Conflict",
  "message": "Bu seri numarası başka bir cihaza kayıtlı",
  "path": "/api/v1/assets"
}
```

`message` zaten Türkçe ve kullanıcıya gösterilebilir. `fieldErrors` yalnızca 400 doğrulama hatalarında gelir
(örnek: `"fieldErrors": { "brand": "Marka zorunludur" }`); diğer hatalarda cevapta bulunmaz.

### Bulut ortamı ve veritabanı bağlantısı

Backend Render'da, veritabanı Neon'da (PostgreSQL 18). Backend'in veritabanı adresi (`DB_URL`) şu biçimdedir; gerçek sunucu
adı, kullanıcı adı ve parola yalnızca Render'ın ortam değişkenlerindedir:

```
jdbc:postgresql://<neon-sunucu>/neondb?sslmode=verify-full&sslfactory=org.postgresql.ssl.DefaultJavaSSLFactory&channelBinding=require
```

| Parça | Neden |
|---|---|
| Doğrudan adres (`-pooler` yok) | Uygulamanın kendi bağlantı havuzu (HikariCP) var; araya ikinci bir havuz girmez |
| `sslmode=verify-full` + `DefaultJavaSSLFactory` | Şifreli bağlantı, sunucu sertifikası ve adı doğrulanır (araya girme saldırısına karşı) |
| `channelBinding=require` | Parola doğrulaması (SCRAM) TLS bağlantısına bağlanır; pgjdbc'nin yazımı budur |

2026-12-18'de pgjdbc 42.7.7 ile denendi: bu adresle bağlandı; `sslmode=disable` ile Neon bağlantıyı reddetti.

### Sunucunun uyanması (Render ücretsiz plan)

Render ücretsiz sunucuyu 15 dakika istek gelmezse uyutur; ilk istekte açılması Render'a göre "yaklaşık 1 dakika" sürer,
Spring Boot'un kendi açılışıyla bu süre 1 dakikayı geçebilir. Bu yüzden:

1. Uygulama açılırken (token kontrolünden önce) `GET /api/health` çağrılır.
2. 5 sn içinde cevap gelmezse ekranda "Sunucu uyanıyor, bu bir dakika kadar sürebilir" mesajı ve ilerleme göstergesi çıkar.
3. Bu kontrolde cevap süresi **120 sn**'ye kadar beklenir (normal isteklerin 20 sn'lik sınırı burada uygulanmaz).
4. 120 sn içinde de cevap gelmezse `network` hatası gösterilir ("Tekrar dene").

**İstisna, giriş ve kayıt (2026-12-25):** Kullanıcı giriş ekranında 15 dakikadan uzun beklerse sunucu yeniden uyuyabilir. Bu
yüzden `POST /auth/login` ve `POST /auth/register` de 120 sn'ye kadar beklenir; 5 sn'yi geçerse aynı "Sunucu uyanıyor" mesajı
formda gösterilir. Diğer isteklerde 20 sn sınırı sürer. Ayrıntı: `modules/auth.md`.

**Ölçüm (2026-12-22, `curl`, `GET /api/health`):** servis birkaç gün kullanılmamışken (Render ve Neon ikisi de uykuda)
ilk istek **75,7 sn**'de 200 döndü; hemen ardından uyanık istek **0,7 sn**. İlk tahmin olan 90 sn ölçülen sürenin üstünde
ama pay dar (Neon'un uyanması ve yavaş mobil ağ eklenebilir), bu yüzden sınır **120 sn** yapıldı. Ölçüm tek seferliktir;
gerçek telefonda denenmedi.

**İki sağlık ucu:**

| Uç | Veritabanı | Kullanan | Neden |
|---|---|---|---|
| `GET /api/health/live` | Gitmez | Render'ın sağlık kontrolü (Health Check Path) | Render bu uca bakarak deploy'u "Live" yapar ve sorunlu sunucuyu yeniden başlatır. Neon'un yavaş uyanması veya kısa bir kesintisi, sağlam uygulamanın yeniden başlatılmasına ya da deploy'un bitmemesine yol açmamalı |
| `GET /api/health` | Gider | Mobil uygulamanın uyanma kontrolü (yukarıdaki 1. madde) | Uygulama yalnızca sunucunun değil, veritabanının da cevap verdiğini bilmeli |

İkisi de tokensız çağrılır ve kullanıcı verisi döndürmez (`06`).

**Uyanık tutma (2027-01-01):** asıl çözüm dış izleme servisidir, GitHub işi yedektir.

| | Asıl: cron-job.org, "Sunucu uyanık" | Yedek: `.github/workflows/keep-awake.yml` |
|---|---|---|
| İstek | `GET /api/health/live` | Aynı |
| Sıklık | 5 dakikada bir, gece gündüz | 10 dakikada bir, 06.07 - 21.57 (Türkiye); GitHub'ın başlattığı kadar |
| Bitiş | **15 Ocak 2027**; proje sahibi o gün kapatır | **15 Ocak 2027**; betik sonrasında istek atmaz |
| Durum | 2027-01-01'de proje sahibinin hesabıyla kuruldu | **Güvenilir çalışmadı:** 31 Aralık 12.33 - 1 Ocak 19.00 (Türkiye) arasında zamanlanmış yalnızca üç çalışma başladı (20.29, 01.50, 13.54) |

**Neden 15 Ocak?** Proje 3 Ocak'ta zip olarak teslim edilir; 3 - 13 Ocak arasında hoca haber vermeden gösterim isteyebilir. İki gün güvenlik payıdır. Kesinti olursa ilk açılış 1 - 2 dakika sürebilir, uygulama bekler.
Sistem her gün `zsh tool/system_check.sh` ile denetlenir.

**Neon kotası: sorun ve çözüm**

`/api/health/live` veritabanına gitmez, ama uyanık backend'in bağlantı havuzu (HikariCP 6.3.3, `minimum-idle=1`) son bağlantıyı hiç bırakmaz ve düzenli yoklar. 2027-01-01'de bulutta ölçüldü: bağlantı 103 saniyede bir kullanıldı. Neon ücretsiz planda
5 dakika boş kalınca uyur; bu yoklama yüzünden uyuyamaz. Çözüm kodda değil, Render ortam değişkenlerindedir (ortam değişkeni `application.properties`'ten önceliklidir):

| Render değişkeni | Değer | Etkisi |
|---|---|---|
| `SPRING_DATASOURCE_HIKARI_MINIMUMIDLE` | `0` | Havuz son bağlantıyı da bırakabilir |
| `SPRING_DATASOURCE_HIKARI_IDLETIMEOUT` | `120000` | 2 dakika kullanılmayan bağlantı kapanır (ölçümle en geç 2,5 dakikada) |

- **Yerel deneme (2027-01-01):** aynı jar geçici bir veritabanıyla açıldı, 10 saniyede bir `/api/health/live` çağrıldı. 143. saniyede açık bağlantı 0 oldu; sonraki `/api/health` yeni bağlantı açıp 0,11 saniyede 200 döndü.
- **Kullanıcıya etkisi:** Neon uyumuşsa ilk istek, veritabanının uyanması (Neon'a göre birkaç yüz milisaniye, nadiren birkaç saniye) ve yeni şifreli bağlantı kadar uzar. Bulutta 1,7 saniye ölçüldü; uygulamanın istek sınırı 20, açılış sınırı 120 saniyedir.
- **Bulutta doğrulandı (2027-01-01):** proje sahibi değişkenleri 19.53'te ekledi. Sağlık ucu 200, üç hesap girdi. Son kullanımdan 200 saniye sonra açık bağlantı 0'dı; sunucu uyanık kalırken Neon uyudu (uyanma saati 18.33.29'dan 20.05.15'e geçti).
  Uyuyan veritabanına ilk istek 1,7 saniyede, ikincisi 0,26 saniyede 200 döndü. CU-saat tasarrufunun kendisi Neon panelinden izlenir.

| Ocak hesabı (1 - 15 Ocak) | Render (sınır 750 saat) | Neon (sınır 100 CU-saat) |
|---|---|---|
| Değişkenler yokken, gece gündüz açık | 360 saat | En az 90; **kabul edilmez** |
| Değişkenlerle, gece gündüz açık, günde 4 saat kullanım | 360 saat | 6 (1 Ocak) + 14 gün × 4 saat × 0,25 = **yaklaşık 20** |
| Yedek yol: değişken yok, cron-job.org yalnızca 08.00 - 23.00 | En çok 231 saat | 6 + 14 × 15,25 saat × 0,25 = **yaklaşık 59**; ortalama boyut 0,30 CU olsa 70 |

0,25 CU en düşük boyuttur; proje yük altında 2 CU'ya kadar büyüyebilir. Kota dolarsa Neon veritabanını ay sonuna kadar durdurur.

**Kullanımı izleme:** `console.neon.tech` → proje → **Usage** (veya **Billing**) → *Compute*, CU-saat. 2 - 5 Ocak'ta her gün, sonra iki günde bir ve gösterimden hemen sonra bakılır.

| Gün sonunda | Değişkenlerle beklenen en çok | Bu sayıyı geçerse |
|---|---|---|
| 3 Ocak | 10 | `zsh tool/system_check.sh neon` çalıştırılır; bağlantı bırakılmıyorsa yedek yola geçilir |
| 7 Ocak | 20 | Aynısı |
| 11 Ocak | 30 | Aynısı |
| 15 Ocak | 40 | İş zaten kapanır |

Hangi gün olursa olsun 70'i geçerse cron-job.org işi durdurulur; sunucu yalnızca gerektiğinde `tool/demo.sh` ile uyandırılır.

Kaynaklar: [HikariCP 6.3.3 ayarları](https://github.com/brettwooldridge/HikariCP/tree/HikariCP-6.3.3), [Spring Boot ortam değişkenleri](https://docs.spring.io/spring-boot/reference/features/external-config.html), [Neon planları](https://neon.com/docs/introduction/plans),
[Neon'da dayanıklı bağlantı](https://neon.com/guides/building-resilient-applications-with-postgres).

### Hataların ele alınması

`ApiClient` her hatayı tek bir sınıfa çevirir: `AppException` (`type`, `message`, `fieldErrors`). Ekranlar Dio'yu
veya HTTP kodlarını bilmez, yalnızca `AppException.type`'a bakar.

| Durum | `type` | Uygulamanın davranışı | İlgili |
|---|---|---|---|
| İnternet yok, sunucu kapalı, zaman aşımı | `network` | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." + "Tekrar dene". **Token silinmez** | NFR-01, AC-14 |
| 400 doğrulama | `validation` | `fieldErrors` ilgili form alanının altında gösterilir; yoksa `message` SnackBar'da | NFR-03, AC-10 |
| 401, giriş ekranında | `unauthorized` | Backend'in mesajı gösterilir ("e-posta veya parola hatalı"); hangi bilginin yanlış olduğu söylenmez | FR-01, AC-01 |
| 401, diğer bütün istekler | `sessionExpired` | Interceptor token'ı siler, `AuthProvider` oturumu kapatır, router giriş ekranına yönlendirir: "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | FR-07, AC-04 |
| 403, parola değişimi zorunlu | `mustChangePassword` | Parola değiştirme ekranına yönlendirilir | FR-04 |
| 403, diğer | `forbidden` | "Bu işlem için yetkiniz yok." SnackBar; kullanıcı aynı ekranda kalır, uygulama kapanmaz | AC-06, AC-07 |
| 404 | `notFound` | Detay ekranında "Kayıt bulunamadı veya kaldırılmış." + geri dön | |
| 409 | `conflict` | Backend'in mesajı diyalogda gösterilir (örnek: "Cihaz zaten zimmetli"). Veri başkası tarafından değişmiş olabileceği için ekran `refresh()` edilir. **Formda** ekran yenilenmez, form açık kalır ve girilenler korunur | AC-08, AC-13 |
| 5xx, bilinmeyen | `server` | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." Teknik ayrıntı gösterilmez | NFR-04 |

**Ham durum adı:** Backend mesajı ham değer (`AVAILABLE`, `DAMAGED`) içeriyorsa kullanıcıya gösterilmez; mobil kendi Türkçe cümlesini yazar.
Hangi mesajın çevrildiği modül dokümanındadır (ilk örnek: `modules/assignments.md`, "Sunucudan gelen hatalar").

**401 ayrımı:** Backend, hatalı giriş için de 401 döner. Bu yüzden interceptor, istek `/auth/login` ise oturum kapatma
işlemini çalıştırmaz.

**403 ayrımı:** Parola değişimi zorunluyken backend 403 ile "Devam etmeden önce parolanızı değiştirmelisiniz" der.
Normalde buna hiç düşülmez, çünkü girişte `mustChangePassword` alanı okunup kullanıcı doğrudan parola ekranına gönderilir
(FR-04). Yine de interceptor bu mesajı tanır ve aynı yönlendirmeyi yapar.

Hata mesajları `core/app_exception.dart` içinde tek yerde tanımlanır; ekranlarda ayrı ayrı yazılmaz.

## Oturum ve token saklama

| Konu | Karar |
|---|---|
| Token nerede? | `flutter_secure_storage` (Android Keystore / iOS Keychain). Anahtar: `access_token` |
| Ne saklanmaz? | Parola hiçbir yerde saklanmaz. Rol ve kullanıcı bilgisi diske yazılmaz, her açılışta `/auth/me`'den alınır |
| Tema tercihi | `shared_preferences` (gizli bilgi değil); telefona aittir, çıkışta silinmez (FR-54) |
| Tanıtım görüldü mü? | `shared_preferences`, anahtar `intro_seen`. Kullanıcı bilgisi değildir, çıkışta silinmez (FR-68) |
| Tema | `shared_preferences`, anahtar `theme_mode`: `light`, `dark`, `system`. Telefona aittir, çıkışta silinmez (FR-54) |
| Token log'a yazılır mı? | Hayır. Dio log'u açıksa `Authorization` başlığı gizlenir |
| Oturum süresi | 8 saat (Adım 4a'da backend'de ayarlandı). Refresh token yok |

**Uygulama açılışı (FR-06):**

```mermaid
flowchart TD
    A[Uygulama açılır] --> B{Güvenli depoda token var mı?}
    B -- Hayır --> L[Giriş ekranı]
    B -- Evet --> C["GET /api/v1/auth/me"]
    C -- 200 --> D{mustChangePassword?}
    D -- Evet --> P[Parola değiştirme]
    D -- Hayır --> H[Role göre ana sayfa]
    C -- 401 --> X[Token silinir] --> L
    C -- İnternet yok --> E["Hata ekranı + Tekrar dene<br/>(token silinmez)"]
```

**Giriş:** `POST /auth/login` → token güvenli depoya yazılır → `/auth/me` ile kullanıcı alınır → `AuthProvider`
güncellenir → router role göre yönlendirir.

**Çıkış (FR-08):** `POST /auth/logout` çağrılır (cevap beklenmeden veya hata alınsa bile) → token silinir → ekran
provider'ları ve bildirim sayısı temizlenir → giriş ekranı.

## Telefonda saklanan veriler (FR-63)

2026-12-25'te eklendi. Verinin asıl kaynağı her zaman backend'dir; telefondaki kopya yalnızca okunur.

**Form taslağı (FR-64) kapsam dışıdır** (karar 2026-12-31): kodda yoktur, gerekçesi `02`'dedir. Tasarımı burada duruyordu, kaldırıldı.

| Konu | Son görülen listeler (FR-63) |
|---|---|
| Ne saklanır? | Cihaz, zimmet, talep, bakım ve bildirim listesinin ilk açılıştaki halinin ilk sayfası (en çok 20 satır), toplam ve alındığı zaman. Bakım 2026-12-29'da eklendi (kullanıcı kararı) |
| Ne saklanmaz? | Kullanıcı listesi, denetim kaydı, raporlar, cihaz fiyatı, bakım maliyeti, seri numarası, konum, not ve açıklamalar |
| Ne zaman yazılır? | Liste başarıyla geldiğinde |
| Ne zaman kullanılır? | Yalnızca `network` hatasında. 401, 403 ve 5xx'te kullanılmaz; 403'te kopya silinir |
| Ne zaman silinir? | Çıkışta, oturum bitince, kullanıcı veya rolü değişince |

- Anahtar kullanıcı numarasını **ve rolünü** içerir; başka kullanıcının veya eski rolün kopyası gösterilmez.
- Kopya ancak `/auth/me` oturumu doğruladıktan sonra okunur ve yazılır (`ListCache.open`). Çıkıştan sonra gelen geç cevap yazılmaz.
- Hangi alanların yazılacağı modeldeki `toCacheJson` içinde tek tek sayılır: yalnızca satırda görünenler ve okumak için zorunlu olanlar. Backend'e yeni alan eklenirse kendiliğinden saklanmaz.
- Android yedeği kapalıdır (`allowBackup="false"`): kopyalar Google hesabına yedeklenmez.
- Yazma işlemleri sıraya alınmaz: internet yoksa düğme kapalıdır.

**Davranış ayrıntıları (onaylandı, 2026-12-28)**

- "Filtresiz" liste, ekranın ilk açılıştaki halidir: zimmette yönetici ve BT için "Aktif", bakımda "Açık" süzgeci. Başka filtre veya arama varken kopya kullanılmaz, bugünkü hata ekranı çıkar.
- Liste zaten ekrandayken internet kesilirse satırlar yerinde kalır, şerit onların alındığı zamanı yazar. Kesinti, uygulamanın herhangi bir isteğinin
  sunucuya ulaşamamasından anlaşılır (`ApiClient.isConnected`): açık listelerin hepsi şeridi gösterir. Sonraki bir istek cevap alınca listeler kendini yeniler, kullanıcının kaydırdığı yer
  korunur. Cihazlar veya Talepler sekmesine dokununca okunmamış bildirim
  sayısı sorulduğu için açık duran sekmeye dönünce de kesinti fark edilir; liste yeniden yüklenmez. İnternet ayrıca yoklanmaz, bağlantı durumunu dinleyen paket eklenmedi.
- Çevrimdışıyken listenin tamamı elde yoksa toplam yerine kaç kaydın gösterildiği yazar: "20 / 245 kayıt gösteriliyor".
- Kopya gösterilirken satırlar açılabilir; detay saklanmadığı için orada bugünkü hata ekranı görünür. Satır kaydırma işlemleri, satır menüsü, "Tümünü okundu yap" ve ekleme düğmesi kapalıdır.
- **Arama ve filtreler çevrimdışıyken kapalıdır** (karar 2026-12-29). Saklanan satırlarda aranmaz: kopya en çok 20 satırdır ve seri numarası gibi alanlar saklanmaz, "bulunamadı" cevabı yanlış
  olurdu. Aranan alanları yazan ipucunun yerine "Arama ve filtreler internet gelince açılır." yazar. Arama veya filtre etkinken internet kesilirse "Arama ve filtreyi sıfırla" listenin saklanan
  ilk haline döndürür; bildirimlerde bunu "Tümü" yapar.
  Cihaz listesindeki QR simgesi de soluktur, dokununca "QR okutma internet gelince açılır." der: okutulan kod sunucuda aranır.
- Aşağı çekince veya şeritteki "Yenile" ile liste sunucudan yeniden istenir; gelince şerit kalkar.
- Okunamayan veya eski sürümden kalan kopya silinir ve yok sayılır; uygulama bu yüzden hata vermez.

- **Bilinen sınır:** Uygulama internetsiz **sıfırdan** açılırsa oturum doğrulanamaz ve bugünkü gibi hata ekranı çıkar. Liste,
  uygulama açıkken internet kesilirse okunur. Bu bilinçli bir karardır (FR-63): doğrulanmamış oturumda saklı veri gösterilirse,
  oturumu kapanmış ya da rolü değişmiş bir kullanıcı eski ve yetkisiz veriyi görebilir.

## Tek merkezi yetki dosyası

Hangi rolün neyi yapabildiği yalnızca `lib/core/permissions.dart` içinde tanımlanır (R17). Ekranlarda
`role == 'ADMIN'` gibi yetki kontrolü yazılmaz. Yetki kararı olmayan iki kullanım serbesttir: metnin role göre seçilmesi (ana sayfa özeti, Yardım soruları)
ve hedef kullanıcının rolüne göre uyarı (`user_action_bar.dart`).

| Parça | Görevi |
|---|---|
| `enum AppAction` | Bütün işlemler: `assetListAll`, `assetCreate`, `assetChangeLocation`, `ticketAssign`, `commentDelete`, `userChangeRole`, `reportCosts`... |
| `can(role, action)` | Rol bu işlemi yapabilir mi? İçindeki tablo `06-authentication-authorization.md` ile birebir aynıdır |
| Sahiplik yardımcıları | "Kendi" kuralları için: örnek `canDeleteComment(user, comment, ticket)` (yazan kişi veya `ADMIN`, talep kapalı değilse) |
| Menü tanımı | Alt menü ve "Diğer" sayfasındaki bölümler (`AppSection`); yetki isteyen her bölüm bir `AppAction`'a bağlıdır (`05-ui-ux-guidelines.md`). Bölümün adı, ikonu ve rotası `core/app_menu.dart` içindedir |

Bu dosya üç yerde kullanılır:

1. **Router (`app_router.dart`):** Her rota gereken `AppAction`'ı belirtir. `redirect` fonksiyonu sırasıyla bakar:
   oturum yoksa → `/login`; parola değişimi zorunluysa → `/change-password`; `can()` hayır diyorsa → `/home` (R13).
   Alt rotalar kendi yetkisini ister (`/assets/new` → `assetCreate`, `/assets/:id/edit` → `assetUpdate`).
2. **Menü:** Yalnızca `can()` evet dediği öğeler gösterilir (FR-09).
3. **Düğmeler:** Örnek `if (can(role, AppAction.assetCreate))` "Ekle" düğmesini gösterir.

Kaydın durumuna bağlı kurallar (örnek: kapalı talepte yorum yazılamaz, zimmetli cihazın durumu elle değişmez) da aynı
dosyadaki yardımcılarda tutulur. **Son karar her zaman backend'indir;** mobildeki kontrol yalnızca kullanıcının
yapamayacağı işlemi görmemesi içindir.

## Kodlama standartları ve isimlendirme

| Öğe | Kural | Örnek |
|---|---|---|
| Dosya | `snake_case.dart` | `asset_list_screen.dart` |
| Sınıf, enum | `PascalCase` | `AssetListScreen`, `ViewStatus` |
| Değişken, fonksiyon, enum değeri | `camelCase` | `loadAssets()`, `ViewStatus.empty` |
| Özel (private) üye | `_` ile başlar | `_apiClient` |
| Ekran | `XxxScreen`, dosyası `screens/<modül>/` altında | `TicketDetailScreen` |
| Provider | `XxxProvider` | `TicketDetailProvider` |
| Repository | `XxxRepository`, modül başına bir tane | `TicketRepository` |
| Model | Tekil isim, backend DTO'suna yakın | `Ticket`, `TicketComment` |
| Rota adresi | Küçük harf, çoğul kaynak, kimlik `:id` | `/tickets/:id` |

**Genel kurallar:**

- Kod, sınıf ve değişken isimleri İngilizce; yorumlar ve ekrandaki metinler Türkçe.
- Backend enum'ları (`AVAILABLE`, `OPEN`...) Dart enum'una çevrilir; ekrandaki Türkçe karşılığı `label` ile verilir.
  Ekranda ham değer (`IN_PROGRESS`) gösterilmez.
- Tarih ve para birimi `core/formatters.dart` ile Türkçe biçimlendirilir (`16.12.2026 14:30`, `12.500,00 ₺`).
- Bir widget dosyası 300 satırı geçerse parçalara ayrılır (`screens/<modül>/widgets/`).
- Sabit değerler (boşluk, köşe yarıçapı) `core/app_theme.dart` içindedir; ekranda rastgele sayı yazılmaz.
- Commit öncesi `dart format .` ve `flutter analyze` hatasız olmalı (`flutter_lints` kuralları).
- Commit mesajı ve test adı ilgili FR numarasını içerir (örnek: `FR-13 cihaz listesi eklendi`) (R22).
- Gizli bilgi (token, parola, sunucu parolası) koda, log'a ve repoya yazılmaz.

**Otomatik kontrol:** aşağıdaki "Sürekli entegrasyon" bölümü.
`integration_test` orada çalışmaz: emülatör ve demo parolası ister, parola repoya yazılmaz. Yerelde çalıştırılır.

**Test:** Modeller (`fromJson`) ve `permissions.dart` için birim testi; provider'lar için sahte (fake) repository ile
birim testi; önemli ekranlar için widget testi. Testler `test/` altında `lib/` ile aynı klasör yapısındadır.

## Sürekli entegrasyon

**Durum:** Uygulandı (2026-12-26). Prompt: `prompts/base/ci.md` · **İsterler:** R23, R24

GitHub Actions, her push ve pull request'te kodu temiz bir Linux makinesinde baştan kurup denetler. Böylece "benim bilgisayarımda
çalışıyor" durumu ayıklanır ve sonucu herkes görür. Tanım: `.github/workflows/ci.yml`. Sonucu README'deki rozet gösterir.

| | Mobil işi | Backend işi |
|---|---|---|
| Ortam | Ubuntu 24.04, Flutter **3.47.5** (sabit) | Ubuntu 24.04, Java **25** (Temurin), Maven |
| Veritabanı | Yok; testler sahte HTTP cevabı kullanır | PostgreSQL **18** konteyneri, `itops_mobile_test` |
| Adımlar | `flutter pub get --enforce-lockfile` → `dart format` kontrolü → `flutter analyze` → `flutter test` | Şemayı yükle (`database/01` - `05`) → `mvn test` |
| Test sayısı (2027-01-01) | 1619 (`golden` etiketli 192 test hariç) | 252 |

**Kararlar**

- **İki iş paralel çalışır** ve klasör süzgeci yoktur: her push'ta ikisi de koşar. Yalnızca doküman değişse bile sonuç tam olur.
- **Golden testleri atlanır** (`--exclude-tags golden`). Yazılar Linux'ta birkaç piksel farklı çizilir; gerekçe:
  `modules/design-system.md` "Golden testleri". Bu testler Mac'te çalıştırılır. Başka hiçbir test atlanmaz.
- **PostgreSQL 18**, buluttaki Neon sürümüyle aynıdır.
- **Gizli bilgi yoktur.** Veritabanı parolası, yalnızca o çalışma boyunca yaşayan konteynere özgü bir metindir. `JWT_SECRET` her
  çalışmada rastgele üretilir. GitHub'a secret tanımlanmaz; Neon ve Render adresi dosyada geçmez.
- **Yetki en azdır:** iş akışı repoyu yalnızca okuyabilir (`contents: read`).
- **Hazır action'lar commit kimliğiyle sabitlenir**, yanında sürümü yazar. Etiket sonradan başka koda taşınabilir, commit taşınamaz.
- Aynı dala yeni push gelince eski çalışma iptal edilir.
- **Render:** Render yalnızca `backend/` klasörü değişince deploy eder (servisin Root Directory ayarı `backend`); "After CI Checks Pass"
  ayarı açıktır. `3baca88` ile doğrulandı (2026-12-28): CI sürerken ve backend işi bittiğinde (13.42.16) deploy yoktu; mobil iş 13.44.32'de bitti,
  Render "Deploy started" için 13.44, "Deploy live" için 13.46 gösterdi. Render saniyeyi göstermediği için sıra dakika hassasiyetiyle bilinir.
  Sonra `GET /api/health` 200 döndü. CI kırmızıyken deploy'un durduğu denenmedi. **Birden çok commit'li push'ta son commit `backend/`'e dokunmalıdır:** 2026-12-31'de backend değişikliği
  ortadaki commit'te kalan push deploy başlatmadı, son commit'i `backend/`'e dokunan push başlattı (gözlem; Render API'sinde atlanan push için kayıt yok). Ayarın adımları `README.md` "Bulut kurulumu"ndadır. Testler push'tan önce yerelde de çalıştırılır.
- **Paket deposu sınırı:** Maven Central, GitHub makinelerinin ortak adresini bazen geçici olarak engeller (HTTP 429). Bu durumda
  testler hiç başlamaz; kalan iş yeniden çalıştırılır (`gh run rerun <no> --failed`). Paketler önbelleğe alındığı için seyrektir.

## Kullanılacak paketler

Sürümler `flutter pub add` ile o günkü kararlı sürüm alınarak `pubspec.yaml`'a yazıldı. Flutter'ın proje şablonundan gelen `cupertino_icons` kodda
kullanılmıyordu, kaldırıldı (2026-12-28).

| Paket | Neden gerekli? | Karşıladığı |
|---|---|---|
| `provider` | Durum yönetimi | R07, R17 |
| `go_router` | Rotalar, rota koruması, adresle ekran açma (bildirimden ilgili kayda gitme) | R06, R13, FR-45 |
| `dio` | HTTP istekleri; token ekleme ve hata yakalama için interceptor | R09, R10 |
| `flutter_secure_storage` | Token'ı Keystore/Keychain'de saklama | R12, NFR-06 |
| `shared_preferences` | Tanıtımın görüldüğü bilgisi (Adım 8.5'te bununla eklendi), tema tercihi ve son görülen listeler. Gizli bilgi yazılmaz. Birkaç küçük JSON metni için yeterli; yerel veritabanı (`sqflite`, `hive`) eklenmez | FR-68, FR-54, FR-63 |
| `mobile_scanner` | Kamerayla QR ve barkod okuma. 7.5.1 incelendi (2026-12-25): Android 6.0 (API 23) ve üstü ister, bizim sınırımız API 24; kamera iznini kendi bildirir. Okuyucu uygulamanın içinde gelir, uygulamayı 3-10 MB büyütür | FR-62 |
| `flutter_localizations` (Flutter SDK) | Hazır widget metinlerinin Türkçesi ("Back" yerine "Geri") | NFR-04 |
| `intl` | Türkçe tarih ve para biçimi | NFR-04 |
| `fl_chart` | Raporlardaki grafikler. 1.3.2 incelendi (2026-12-28): MIT lisanslı, Flutter 3.27.4 ve üstünü ister, yanında `equatable` gelir. Ekran okuyucuya bilgi vermez; ad ve değerler bu yüzden normal yazıyla yazılır (`modules/reporting.md`) | FR-46, FR-47 |
| `flutter_lints` (geliştirme, mevcut) | Kod standartlarının otomatik kontrolü | R23 |
| `flutter_test` (geliştirme, mevcut) | Birim ve widget testleri | R23 |
| `integration_test` (geliştirme, Flutter SDK) | Emülatörde üç rolün uçtan uca senaryosu | R18, R23 |

**Bilerek eklenmeyenler:** Kod üreten paketler (`json_serializable`, `freezed`) eklenmez; `fromJson` elle yazılır, böylece
her satır anlatılabilir. Bağlantı kontrolü için ayrı paket eklenmez; internet yokluğu Dio'nun bağlantı hatasından anlaşılır.

**Tasarım sistemi için eklenmeyenler (2026-12-26):**

| Paket türü | Yerine |
|---|---|
| İskelet yükleme (`shimmer`) | Tek `AnimationController` ile kendi bileşenimiz |
| Font (`google_fonts`) | Varsayılan olarak ağdan indirir; Inter dosyaları `assets/fonts/` altına konur |
| Tanıtım sayfaları, zaman çizelgesi | `PageView` ve kendi `AppTimeline` bileşenimiz |
| Çizim ve animasyon (`flutter_svg`, `lottie`) | `CustomPainter` ve Material Symbols |
| Sürüm bilgisi (`package_info_plus`) | Sabit değer; testi `pubspec.yaml` ile karşılaştırır |
| İkon seti (`material_symbols_icons`, 35 MB indirme) | Material Symbols Rounded'ın yalnızca kullanılan ikonları (18 KB); `tool/build_icon_font.sh` üretir |

Pakete girmeyen dış kaynaklar **Inter 4.1** (SIL OFL 1.1) ve **Material Symbols Rounded** (Apache 2.0) fontlarıdır. Lisans metinleri
dosyalarla birlikte durur ve Hakkında ekranında gösterilir. İkon betiği yalnızca geliştirme sırasında Python ister; uygulamanın
derlenmesi için gerekmez.
