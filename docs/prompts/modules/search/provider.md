# Prompt: Genel arama · Durum yönetimi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `SearchProvider` ve `SearchGroup` |
| Gereksinimler | FR-71 · NFR-01, NFR-08 |
| Dokümanlar | [`docs/modules/search.md`](../../../modules/search.md) |
| Dosyalar | `lib/providers/search_provider.dart` |
| Commit'ler | `49a9145` |
| Günlük | Kayıt 17 |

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

<!-- ortak: modules/search/module-context.md -->
### Aramanın verisi

Yeni tablo ve yeni uç yoktur. Dört liste ucu aynı metinle çağrılır; sonuçlar `assets`, `support_tickets`, `assignments` ve `maintenance_records` tablolarından gelir, hiçbirine yazılmaz.

### Aramanın API örnekleri

`GET /assets?q=LT-0136&size=5&page=0` ve aynı parametrelerle `/tickets`, `/assignments`, `/maintenance`. Dördü de aynı sayfa biçimini döner; satırların alanları kendi modülünün modelidir (`AssetListItem`, `TicketItem`, `Assignment`, `MaintenanceItem`):

```json
{"content": [{"assetId": 285, "assetTag": "LT-0136"}], "page": 0, "size": 5, "totalElements": 1, "totalPages": 1}
```

`EMPLOYEE` `/assets`, `/assignments` ve `/maintenance` uçlarında 403 alır.

### Aramanın dosyaları

| Katman | Dosyalar |
|---|---|
| Provider | `lib/providers/search_provider.dart` |
| Ekran | `lib/screens/search/search_screen.dart`, `lib/screens/search/widgets/search_group_card.dart` |
| Kullanılan | Dört modülün repository'leri ve liste satırları |
| Backend | `AssetQueryRepository`, `TicketQueryRepository`, `AssignmentQueryRepository`, `MaintenanceQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/search.md#İş kuralları -->
### İş kuralları

1. En az 2 karakterde, yazma durduktan 400 ms sonra aranır (cihaz listesiyle aynı süre).
2. Dört istek birlikte gider (`size=5`); her grup kendi cevabı gelince görünür.
3. Yeni arama başlayınca eskisinin geç gelen cevabı gösterilmez.
4. Metin baştaki ve sondaki boşluktan arındırılır; aynı metin yeniden aranmaz.
5. Sonuçlar kapalı talepleri, geçmiş zimmetleri ve emekli cihazları da içerir; durum etiketi ayırt eder.

**Bilinen kısıtlar**

- Kullanıcı, kategori ve departman uçları `q` almaz; genel aramada çıkmazlar.
- Arama alanları uçlara göre farklıdır. "monitör" talep başlıklarında bulunur ama "Monitör" kategorisindeki cihazları getirmez, çünkü cihaz araması
  kategori adına bakmaz (canlıda 11 talep, 0 cihaz). Bakım, cihaz modelinde aramaz. Kutunun altındaki yazı bu yüzden kategori demez.
<!-- /ortak -->

## 1. Rol ve bağlam

Dört bağımsız isteğin tek ekranda yönetildiği yer burasıdır.

### Akış

- **Önce:** dört repository.
- **Üretir:** `SearchProvider`, `SearchGroup`.
- **Sonra:** ekranlar bu durumu dinler (`screens/`).

## 2. Amaç

Yavaş veya hatalı bir uç diğer sonuçları bekletmesin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/search.md` | "İş kuralları" |

### Veri

- Sonuçlar yalnızca bellektedir.

### API

- En az 2 karakter; 400 ms bekleme; aynı metin yeniden aranmaz.

## 4. Kısıtlar

- Provider ekran (`BuildContext`) ve HTTP bilmez; rol kararını `permissions.dart` verir.
- Kapandıktan sonra gelen cevap hata vermez, geç gelen eski cevap yok sayılır.
- Dördü de ağ hatasıysa tek hata görünür (`networkError`).

### Roller ve yetkiler

- Yalnızca `/search` rotasında oluşur: `ADMIN`, `IT_STAFF`.

### Güvenlik

- Yazılan metin saklanmaz.

## 5. Adımlar ve onay noktaları

1. `setQuery`, gecikme ve en az uzunluk.
2. Grup başına durum, toplam ve kayıtlar.
3. `retry(group)`, `retryAll()`.
4. Modüllerin `changes` bildirimiyle yenileme.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- `status` (`ViewStatus`) ekranın dört durumunu belirler: `loading` iskelet, `error` mesaj ve "Tekrar dene", `empty` açıklama, `data` içerik.
- Yazma sürerken yalnızca ilgili düğme kilitlenir; yenileme hatasında eski veri kalır.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `SearchGroup` | Genel aramada bir kayıt türünün sonucu: ilk kayıtlar, toplam ve kendi durumu. Üyeler: `status`, `error`, `items`, `total`. |
| `SearchProvider` | Genel aramanın durumu (FR-71): dört liste ucu birlikte aranır, her grup kendi cevabıyla dolar. Üyeler: `SearchProvider({assetRepo, ticketRepo, assignmentRepo, maintenanceRepo, now})`, `minLength`, `assets`, `tickets`, `assignments`, `maintenance`, `isEmpty`, `setQuery(text)`, `retryAll()`, `retry(group)`, `Future`. <br>`groupSize`: Grup başına gösterilen kayıt. <br>`query`: Sonuçları gösterilen metin; aranacak kadar uzun metin yoksa boş. <br>`networkError`: Bağlantı yoksa dört ayrı mesaj yerine tek hata gösterilir. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/search/search_screen_test.dart` | 19 | dört istek birlikte, metin kırpılmış, size=5 (FR-71) · 400 ms beklenir, aynı metin yeniden aranmaz (FR-71) · tek karakter aranmaz, önceki sonuç kalkar (FR-71) · geç gelen eski cevap gösterilmez (FR-71) · metin silindikten sonra gelen cevap sonuç göstermez (FR-71) · gruplar, toplam, ilk 5 kayıt; "Tümünü gör" yalnızca 5'ten çoksa (FR-71) · … dp: etiketler yazının altında, yan yana ve aynı hizada başlar (NFR-05) · …: satır kendi detayını açar, dönünce sonuç durur (FR-71, AC-28) · sonucu olmayan grup gizlenir; hepsi boşsa mesaj (FR-71, NFR-01) · tek grubun hatası diğerlerini etkilemez, yalnızca o yeniden denenir (FR-71, NFR-01) · dördü de ağ hatasıysa tek hata; "Tekrar dene" hepsini ister, metin kalır (NFR-01) · rol düşmüşse yetki mesajı (R13) · beklerken grup başına iskelet (NFR-01) · …: arama, yazmaya hazır açılır (FR-72, AC-29) · EMPLOYEE /search adresinde ana sayfada kalır, istek gitmez (FR-72, R13) · … listesi aynı metinle ve süzgeçsiz açılır (FR-71) · açık sekmenin eski süzgeci kalkar (FR-71) · yatayda çentik payı kutuyu ve sonuçları birlikte kaydırır (NFR-05) · ve 1 test daha |

## 8. Öz denetim listesi

- [ ] Geç gelen cevap yeni metnin altında görünüyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Dört istek aynı anda başarısız olur | Ortak hata ve "Tekrar dene" |

## 10. Sonuç ve sapmalar

- Adım 13'te yazıldı. Kayıt değişince yenilemenin ayrı testi yoktur.
