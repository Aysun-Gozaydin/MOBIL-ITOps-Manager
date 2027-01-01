# Prompt: Genel arama · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Genel aramanın dört isteği |
| Gereksinimler | FR-71 · R07, R08 |
| Dokümanlar | [`docs/modules/search.md`](../../../modules/search.md) |
| Dosyalar | `lib/repositories/asset_repository.dart`, `lib/repositories/ticket_repository.dart`, `lib/repositories/assignment_repository.dart`, `lib/repositories/maintenance_repository.dart` |
| Commit'ler | `55025e7`, `fd22aed`, `c30a1b0`, `ba25dc7`, `02bbfb9`, `50ddb37`, `a9d1a46`, `e1c2f34`, `6b25196`, `49a9145` |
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

<!-- ortak: docs/modules/search.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/assets`, `/tickets`, `/assignments`, `/maintenance` | `q`, `size=5`, `page=0` | 200, `PageResponse` | 401, 403 |

Canlıda "MOB-TEST-002": 1 cihaz, 1 talep, 3 zimmet, 2 bakım (2026-12-28).
<!-- /ortak -->

<!-- ortak: docs/modules/search.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

| Kod | Davranış |
|---|---|
| Ağ, 5xx | Yukarıdaki grup hatası; yazılan metin kalır |
| 401 | Giriş ekranı |
| 403 | Rol bu sırada düşmüş: "Bu işlem için yetkiniz yok" |
<!-- /ortak -->

## 1. Rol ve bağlam

Yeni repository ve yeni backend ucu **yazılmadı**; var olan liste metotları küçük sayfayla çağrılır.

### Akış

- **Önce:** dört repository.
- **Üretir:** yeni dosya yok; dört liste metodunun arama kullanımı.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Arama, listeyle aynı sonucu versin; "Tümünü gör" açılınca sayı değişmesin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/search.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- Dört tablo okunur.

### API

- `fetchAssets`, `fetchTickets`, `fetchAssignments`, `fetchPage`: hepsi `query` ve `size: 5` ile, başka süzgeç olmadan.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.

### Roller ve yetkiler

- Dört uçtan üçü `EMPLOYEE`'ye 403'tür; ekran bu yüzden iki role açıktır.

### Güvenlik

- Metin URL parametresi olarak kodlanır; SQL'de bağlı parametreyle kullanılır.

## 5. Adımlar ve onay noktaları

1. Liste metotlarının varsayılan süzgeç eklemediğinin doğrulanması.
2. Sayfa boyutu 5.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssetRepository` | Cihaz uçları (`/api/v1/assets`) ve kategori seçim listesi. Silme yoktur: backend'de ucu bulunmaz, cihaz emekliye ayrılır (FR-19). Üyeler: `AssetRepository(_api)`, `pageSize`. <br>`maxPageSize`: Backend'in izin verdiği en büyük sayfa. <br>`maxCodeLength`: Seri numarasının sınırı; daha uzun kod hiçbir cihaza ait olamaz. <br>`changes`: Bir cihaz eklenince veya değişince haber verir; açık olan liste kendini yeniler (iş kuralı 9). <br>`fetchAssets({page, size, query, status, categoryId})`: Bütün cihazlar; yalnızca ADMIN ve IT_STAFF (FR-13, FR-15). Boş filtre gönderilmez. <br>`fetchMyAssets()`: Oturumdaki kullanıcıya zimmetli cihazlar; sayfasız (FR-14). <br>`findByCode(code, {inAllAssets})`: Etiketi veya seri numarası `code` olan cihaz; yoksa null (FR-62, iş kuralı 12 ve 13). Backend "içinde geçen" kayıtları döner, tam eşleşen burada seçilir. <br>`fetchAsset(id)`: Cihaz detayı; EMPLOYEE başkasının cihazında 403 alır (FR-16). <br>`createAsset(categoryId, input)`: Yeni cihaz her zaman "Müsait" başlar (FR-17). <br>`updateAsset(id, input)`: Bütün alanların yerine geçer; kategori ve durum burada değişmez (FR-18). <br>`changeStatus(id, status)`: Elle durum değiştirme: Müsait, Arızalı veya Emekli (FR-19). <br>`addLocation(id, {building, floor, room, note})`: Yeni konum; öncekinin bitişini backend yazar (FR-20). Yalnızca ADMIN. <br>`fetchTimeline(id)`: Yaşam döngüsü olayları, en yeni üstte; ADMIN ve IT_STAFF (FR-21). |
| `TicketRepository` | Destek talebi uçları (`/api/v1/tickets`). Talep silinmez, kapatılır; yalnızca yorum silinir. Üyeler: `TicketRepository(_api)`, `pageSize`, `createTicket(input)`, `fetchWorkload()`. <br>`changes`: Talep eklenince veya değişince haber verir; açık olan liste kendini yeniler (iş kuralı 12). <br>`fetchTickets({page, size, query, open, status, priority, mine, unassigned})`: Backend EMPLOYEE'ye yalnızca kendi taleplerini döner (FR-28, FR-29). Boş filtre gönderilmez. `open`: çözülmemişler (açık, işlemde, beklemede). <br>`fetchTicket(id)`: Talep detayı; EMPLOYEE başkasının talebinde 403 alır (FR-31). <br>`classify(id, {priority, category, type})`: Yalnızca verilen alan değişir (FR-34). <br>`assign(id, employeeId)`: `employeeId` null ise atama kaldırılır; yalnızca açık talepte olur (FR-35). <br>`changeStatus(id, status, {note})`: Çözerken ve kapatırken `note` zorunludur (FR-36). <br>`addComment(id, body)`: Yorum listeyi değiştirmez, `changes` haber vermez. <br>`deleteComment(id, commentId)`: Cevabı boştur (204); detay yeniden istenir (FR-33). |
| `AssignmentRepository` | Zimmet uçları (`/api/v1/assignments`). Zimmet silinmez; karşılığı iadedir. Üyeler: `AssignmentRepository(_api)`, `pageSize`, `assign(input)`, `returnAsset(id, input)`. <br>`changes`: Zimmet eklenince veya değişince haber verir. Zimmet cihazın durumunu da değiştirdiği için cihaz ekranları da bunu dinler (iş kuralı 11). <br>`fetchAssignments({page, size, query, active, employeeId})`: Bütün zimmetler; yalnızca ADMIN ve IT_STAFF (FR-22). Boş filtre gönderilmez. `active`: true aktif, false geçmiş, null hepsi. <br>`fetchMine()`: Oturumdaki kullanıcının zimmetleri, sayfasız; aktifler önce (FR-23). <br>`fetchAssignment(id)`: EMPLOYEE başkasının zimmetinde 403 alır (FR-23). <br>`fetchAssetHistory(assetId)`: Cihazı bugüne kadar kullananlar; yalnızca ADMIN ve IT_STAFF (FR-23). <br>`acknowledge(id)`: Teslimi yalnızca cihazı alan kişi onaylar (FR-25). <br>`transfer(id, input)`: Eski zimmeti kapatır ve yeni sahibinin **yeni** zimmetini döner (FR-27). |
| `MaintenanceRepository` | Bakım uçları (`/api/v1/maintenance`); yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır. Bakım silinmez; yanlış plan iptal edilir. Üyeler: `MaintenanceRepository(_api)`, `pageSize`, `fetchDetail(id)`, `update(id, input)`. <br>`changes`: Bakım eklenince veya değişince haber verir. Bakım cihazın durumunu da değiştirdiği için cihaz ekranları da bunu dinler (iş kuralı 12). <br>`fetchPage({page, size, filters, now})`: `now` gün süzgeçleri içindir; testte sabitlenir. <br>`plan(input)`: Kayıt "Planlandı" olarak açılır (FR-38). <br>`changeStatus(id, status)`: Cihazın durumunu da backend değiştirir (FR-39). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/asset_repository_test.dart` | 17 | tam eşleşen alınır, önce etiket sonra seri no · içinde geçen kayıt açılmaz · boş ve 100 karakterden uzun kodda istek gitmez · EMPLOYEE için yalnızca kendi cihazlarına bakılır · T02 konum: boşluklar atılır, boş alan null gider (FR-20) · T02 yaşam döngüsü (FR-21) · T02 liste: boş arama ve filtre gönderilmez (FR-13) · T02 liste: arama, durum, kategori ve sayfa birlikte (FR-15) · T02 kendi cihazlarım /assets/my ucundan gelir (FR-14) · T02 detay (FR-16) · T02 ekleme: kategori gider, metinler kırpılır (FR-17) · T02 güncelleme bütün düzenlenebilir alanları ve purchaseId'yi taşır (FR-18) · T02 değer girilmemiş teknik özellik null gider (FR-17) · T02 yazıcı türü seçilince işaretsiz kutular da gider (FR-17) · T02 durum değiştirme (FR-19) · T02 okunamayan cevap server hatası olur (NFR-04) · T02 403, 404 ve 409 kendi türüyle döner (FR-16, FR-17) |
| `test/repositories/ticket_repository_test.dart` | 8 | T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider (FR-28, FR-29) · T02 talep açma: öncelik yalnızca verilirse gövdededir (FR-30) · T02 sınıflandırma yalnızca değişen alanı gönderir (FR-34) · T02 atama; kaldırmada null açıkça gider (FR-35) · T02 durum ve not (FR-36) · T02 detay ve iş yükü (FR-31, FR-35) · T02 yorum yazma ve silme listeyi yenilemez (FR-32, FR-33) · T02 okunamayan cevap server hatası olur, liste yine yenilenir (NFR-04) |
| `test/repositories/assignment_repository_test.dart` | 8 | T02 liste: boş filtre gönderilmez, dolu filtreler birlikte gider (FR-22) · T02 kendi zimmetleri, detay ve cihaz geçmişi (FR-23) · T02 zimmetleme: durum her zaman gider, boş not null olur (FR-24) · T02 teslim onayı gövdesizdir (FR-25) · T02 iade: açıklama yalnızca "Hasarlı" ise gider (FR-26) · T02 devir tek istektir ve yeni zimmeti döner (FR-27) · T02 reddedilen istek değişiklik bildirmez; okunamayan cevap bildirir (FR-24, NFR-04) · T02 çalışan listesi yalnızca aktifleri ister (FR-24, FR-27) |
| `test/repositories/maintenance_repository_test.dart` | 5 | T02 liste: sayfa ve süzgeçler; haber vermez (FR-37) · T02 detay (FR-37) · T02 planlama gövdesi; boş metin null gider (FR-38) · T02 güncelleme yedi alanın hepsini gönderir (FR-40) · T02 durum değiştirme; reddedilirse haber verilmez (FR-39) |

## 8. Öz denetim listesi

- [ ] Emekli cihaz ve kapalı talep de bulunuyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Uçların aradığı alanlar farklıdır | Tablo dokümandadır; kutunun altındaki yazı kategori demez |

## 10. Sonuç ve sapmalar

- Bulutta dört toplam API ile karşılaştırıldı (E8).
