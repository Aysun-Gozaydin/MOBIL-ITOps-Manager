# Prompt: Ekran 17 · Raporlar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/reports`, `ReportsScreen`; dört sekme, dokuz grafik |
| Roller | `ADMIN`: dört sekme · `IT_STAFF`: maliyet dışındaki üç sekme |
| Gereksinimler | FR-46, FR-47 · NFR-01, NFR-05, NFR-10 · R14, R16 |
| Dokümanlar | [`docs/modules/reporting.md`](../../modules/reporting.md) |
| Dosyalar | `lib/screens/reports/reports_screen.dart`, `lib/screens/reports/widgets/report_tab.dart`, `lib/screens/reports/widgets/report_kpis.dart`, `lib/screens/reports/widgets/inventory_report_tab.dart`, `lib/screens/reports/widgets/ticket_report_tab.dart`, `lib/screens/reports/widgets/maintenance_report_tab.dart`, `lib/screens/reports/widgets/cost_report_tab.dart` |
| Commit'ler | `36ccc85`, `d2bb99c`, `8cc16e9`, `0e866ba` |
| Günlük | Kayıt 16 |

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

<!-- ortak: modules/reporting/module-context.md -->
### Raporların veri kaynağı

Modül hiçbir tabloya yazmaz. Backend sayıları `ReportQueryRepository` içindeki SQL ile üretir: `assets`, `asset_categories`, `assignments`, `departments`, `support_tickets`, `maintenance_records`, `warranty_service_records`, `purchases`;
görünümler `v_department_asset_distribution`, `v_maintenance_schedule`, `v_maintenance_due_by_interval`; fonksiyon `fn_asset_total_maintenance_cost`. Alan adları SQL sütunlarının camelCase halidir.

### Raporların API örnekleri

Aynı sırayla `/reports/inventory`, `/reports/tickets`, `/reports/maintenance` ve `/reports/costs` (yalnızca `ADMIN`); her diziden bir satır ve yalnızca okunan alanlar:

```json
[{"assetStatus": [{"status": "ASSIGNED", "count": 62}], "categories": [{"category": "Yazıcı", "count": 19}],
  "departmentDistribution": [{"departmentName": "Muhasebe", "usageType": "PERSONAL", "assetCount": 30}]},
 {"byCategory": [{"category": "HARDWARE", "total": 66, "open": 12, "resolved": 54, "avgResolutionHours": 30.5}], "trend": [{"month": "2026-12", "opened": 21, "resolved": 9}]},
 {"schedule": [{"maintenanceId": 1, "status": "PLANNED", "overdue": true, "daysUntil": -3}], "due": [{"daysOverdue": 12, "hasPendingPlan": false}]},
 {"byCategory": [{"category": "Yazıcı", "purchaseValue": 120000, "maintenanceCost": 28700}],
  "topMaintenanceCost": [{"assetId": 18, "assetTag": "YZ-0018", "brand": "HP", "model": "LaserJet", "maintenanceCost": 20450}]}]
```

`usageType` üç değerlidir: `PERSONAL` (zimmetli), `SHARED` (departmanın ortak cihazı), `UNASSIGNED`.

### Rapor modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/reports.dart` |
| Repository | `lib/repositories/report_repository.dart` |
| Provider | `lib/providers/report_provider.dart` |
| Ekran | `lib/screens/reports/reports_screen.dart` ve `widgets/` (dört sekme, özet kutuları) |
| Grafik | `lib/widgets/charts/` (`fl_chart` yalnızca burada kullanılır) |
| Backend | `ReportController`, `ReportQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#17. Raporlar -->
### 17. Raporlar (`/reports`)

Üstte kaydırılabilir sekmeler: **Cihazlar · Talepler · Bakım · Maliyet**. "Maliyet" yalnızca `reportCosts` yetkisi olan rolde vardır. Her sekme kendi isteğini ilk
açıldığında atar, sekme değişince yeniden istemez; aşağı çekince yalnızca açık sekme yenilenir.

**Grafikler** (canlıdaki değerlerle)

| No | Sekme | Başlık | Tür | Veri | Canlıda |
|---|---|---|---|---|---|
| Ç1 | Cihazlar | Cihaz durumu | Yatay çubuk, durum renkleri | `inventory.assetStatus` | Zimmetli 62 · Müsait 60 · Emekli 13 · Arızalı 9 · Bakımda 7 |
| Ç2 | Cihazlar | Kategoriye göre cihaz ("Emekli hariç") | Yatay çubuk | `inventory.categories` | 7 kategori, en çok Dizüstü Bilgisayar 55 |
| Ç3 | Cihazlar | Birime göre cihaz | Yığılmış yatay çubuk: Kişisel, Ortak | `inventory.departmentDistribution` | 10 birim. Altında "Zimmetli olmayan: 44 cihaz" |
| Ç4 | Talepler | Son 6 ayda talepler | İkili sütun: Açılan, Çözülen | `tickets.trend` | Aralık: 21 açılan, 9 çözülen; ay sürüyor |
| Ç5 | Talepler | Kategoriye göre talepler | Yığılmış yatay çubuk: Açık, Çözülen | `tickets.byCategory` | Donanım 66 · Yazılım 51 · Ağ 21 · Diğer 21. Satırda ortalama çözüm süresi |
| Ç6 | Bakım | Açık bakımlar | Yatay çubuk, durum renkleri | `maintenance.schedule` telefonda sayılır | Geciken 9 · Planlandı 10 · Devam ediyor 4 · Beklemede 3 |
| Ç7 | Bakım | Periyodik bakım ihtiyacı | Yatay çubuk | `maintenance.due` telefonda sayılır | Süresi geçti, planı yok 37 · Süresi geçti, planlı 18 · Süresi gelmedi 52 |
| Ç8 | Maliyet | Kategoriye göre bakım maliyeti | Yatay çubuk, ₺ | `costs.byCategory` | En çok Yazıcı 28.700 ₺ |
| Ç9 | Maliyet | En çok bakım maliyeti olan 10 cihaz | Yatay çubuk, ₺ | `costs.topMaintenanceCost` | YZ-0018 20.450 ₺. Satıra dokununca cihaz detayı |

**Özet kutuları** (2026-12-28; düz metin satırının yerine): her sekmenin üstünde, ana sayfadaki istatistik kartının dilinde (ikon kutusu, sayı, başlık) 2-3
küçük kutu. Değerler sekmenin kendi cevabındaki satırlardan hesaplanır, **ek istek yoktur**. Dokunulmaz, bu yüzden oku yoktur.

| Sekme | Kutular |
|---|---|
| Cihazlar | Toplam ("Emekli dahil"; ana sayfadaki "Toplam cihaz" emeklileri saymaz) · Müsait · Arızalı |
| Talepler | Toplam talep · Açık talep |
| Bakım | Geciken · Yaklaşan (30 gün içinde; ana sayfadaki kartla aynı tanım, en eski 100 açık bakıma göre) |
| Maliyet | Bakım maliyeti · Satın alma değeri |

Durum sayan kutunun ikonu durum etiketinin tonundadır; Arızalı ve Geciken 0'dan büyükse sayı uyarı rengindedir. Dar kutuya sığmayan tutar taşmak yerine küçülür.

**Grafik kuralları**

- **Yatay çubuk:** solda ad, sağda değer, ortada çubuk. Ad ve değer normal yazıdır, her zaman görünür ve telefonun yazı boyutuyla büyür; `fl_chart` yalnızca çubukları
  çizer. Uzun adlar iki satıra iner. Çubuklar 0'dan başlar; değeri 0 olan satır da yazılır.
- **Ç4:** aya dokununca (bütün sütun dokunma alanıdır) grafiğin altında "Aralık 2026: 21 açılan, 9 çözülen" yazar. "Tablo olarak göster" aynı on iki sayıyı tabloyla verir. Süren ay "Ara (sürüyor)" yazar.
- **İki serili grafiklerde** renk kutulu açıklama her zaman vardır; çubukların arasında 2 dp boşluk bulunur. Yığılmış çubuğun satırında iki sayı da yazılıdır:
  "1 kişisel · 14 ortak" (satırın altında; sağda toplam). Yazı %115'ten büyükse ad ile değer üstte, çubuk altta durur.
- **Renk tek başına bilgi taşımaz:** her değerin adı ve sayısı yazar.
- **Ekran okuyucu:** `fl_chart` erişilebilirlik bilgisi vermez; çizimi gizlenir, her satır "Dizüstü Bilgisayar, 55 cihaz" diye okunur.
- Telefonda animasyonlar kapalıysa grafik animasyonsuz çizilir.

**Renkler**

| Kullanım | Açık | Koyu |
|---|---|---|
| Tek seri, birinci seri | `#AD1457` | `#E0628F` |
| İkinci seri | `#0F56A8` | `#3D8BD9` |
| Ç1, Ç6 | Durum etiketlerinin tonları | Aynı |

Renk çiftleri kart yüzeyinde hesapla denetlendi: renk körlüğünde ayrım (ΔE) açıkta 13,9, koyuda 11,3 (hedef en az 8); yüzeye kontrast ikisinde de 3:1'in üstünde.
Koyuda modülün vurgu rengi `#FFB0C9` kullanılmaz: `#A6C8FF` ile yan yana ayırt edilemiyor (ΔE 7,3). Koyu yüzey `#2A292F` varsayıldı; kodda gerçek yüzeyle
testte yeniden ölçülür.

| Durum | Görünüm |
|---|---|
| Loading | Grafik kartı biçiminde iskelet |
| Error | Sekmenin içinde çizim, mesaj, "Tekrar dene"; diğer sekmeler etkilenmez |
| Empty | Bir grafiğin bütün değerleri 0 ise kartta "Gösterilecek veri yok"; sekmenin tamamı boşsa boş durum çizimi |

**Yerleşim:** 360 dp'de tek sütun, 800 dp'de iki sütun (`05`). Yatayda ve %130 yazıda taşma olmaz.
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#İş kuralları -->
### İş kuralları

1. `IT_STAFF` için "Maliyet" sekmesi yoktur ve `/reports/costs` isteği **hiç gitmez**. Gitse de backend 403 döner (canlıda görüldü).
2. Grafiklerde yalnızca cevaptaki sayılar vardır; eksik seri tahminle doldurulmaz.
3. **Benzer sayılar farklı şeyleri sayar**, bu yüzden kartın altında açıklaması yazar:
   - "Geciken" (9): planlanmış, tarihi geçmiş bakım. "Süresi geçti" (55 = 37 + 18): kategorisinin bakım aralığı dolmuş cihaz; planı olmayabilir.
   - Ç1 emekli cihazları da sayar (151), Ç2 saymaz (138).
4. Maliyet, tamamlanmış ve garanti dışı bakımlar ile ücretli servis kayıtlarının toplamıdır; emekli cihazlar dahildir.
5. `daysOverdue` 0'dan büyükse süre geçmiştir; bugün dolan "gelmedi" sayılır.
6. `schedule` en fazla 100 satır döner. 100 satır gelirse Ç6'nın altında "En eski 100 açık bakıma göre" yazar (canlıda 26).
7. Hiç çözülen talebi olmayan kategoride ortalama süre boş gelir, satırda yazılmaz.
8. Rapor sayfası açılışta ve aşağı çekince yenilenir; kendiliğinden yenilenmez.

**Bilinen kısıtlar**

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Tamamlanan bakımların aylık veya türe göre sayısını veren uç yok | Çizilmez. Toplam, bakım listesinin "Tamamlandı" süzgecinde görünür (74) |
| 2 | Rapor uçlarında tarih aralığı yok | Seçici konmaz |
| 3 | Aylar sunucu saatine (UTC) göre bölünür | Ay sınırındaki birkaç saatlik kayıt komşu ayda sayılabilir |
| 4 | `Map` cevabının tipi derleme zamanında denetlenmez | Model eksik alanda hata verir, testi vardır |
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Cihaz, talep, bakım raporu | `reportOverview` | ✔ | ✔ | ✖ 403 |
| **R** Maliyet raporu | `reportCosts` | ✔ | ✖ 403 | ✖ 403 |

Dört uç `PermissionMatrixIntegrationTest`'te (FR-46, FR-47 satırları) üç rolle deneniyor.
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

Giriş alanı yoktur. 401'de giriş ekranı açılır. 403, ağ hatası ve 5xx sekmenin içinde gösterilir; yenilemede hata olursa eski grafikler kalır ve SnackBar çıkar.
<!-- /ortak -->

## 1. Rol ve bağlam

Her sekme kendi `ReportProvider`'ını kullanır. Grafikler `lib/widgets/charts/` bileşenleriyle çizilir; `fl_chart` ekranda doğrudan kullanılmaz.

### Akış

- **Önce:** `ReportRepository`, grafik bileşenleri, rapor renkleri.
- **Üretir:** `/reports`.
- **Sonra:** maliyet grafiğinin satırı cihaz detayını açar.

## 2. Amaç

Yönetici ve BT ekibi durumu sayıya bakarak anlasın; her değer grafik olmadan da okunsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/reporting.md` | "17. Raporlar", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- Yalnızca okur. Bakım sekmesindeki sayımlar, gelen satırlardan telefonda yapılır; en fazla 100 açık bakım satırı gelir.

### API

- `GET /reports/inventory`, `/tickets`, `/maintenance`, `/costs`; sekme ilk açıldığında bir kez.
- `/reports/costs` `IT_STAFF`'a 403'tür; sekme olmadığı için istek gitmez.

## 4. Kısıtlar

- Elle yazılmış grafik verisi bulunmaz.
- Renk tek başına bilgi taşımaz.
- Özet kutuları ek istek atmaz.

### Roller ve yetkiler

- `reportOverview`: `ADMIN`, `IT_STAFF`. `reportCosts`: yalnızca `ADMIN`.
- `EMPLOYEE` menüde görmez, adresten ana sayfaya döner, istekte 403 alır.

### Güvenlik

- Maliyet verisi, sekmeyi gizlemenin yanında backend'de de kapalıdır.

## 5. Adımlar ve onay noktaları

1. Sekmeler ve sekme başına durum (`ReportTab`).
2. Özet kutuları.
3. Cihazlar ve Talepler sekmeleri; aya dokununca değer, "Tablo olarak göster".
4. Bakım ve Maliyet sekmeleri.
5. Dar ekran, büyük yazı ve animasyonsuz görünüm.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "17. Raporlar" bölümündedir. Form yoktur.
- Bir sekmenin hatası diğerlerini etkilemez.
- Ekran okuyucu her satırı ad ve değeriyle okur; çizim gizlenir.

**Kodda geçen diğer metinler** ({…}: değişken): "Kayıtlar eklendikçe grafikler burada oluşur." · "Emekli cihazlar dahildir." · "Emekli hariç." · "Zimmetli olmayan: {…} cihaz. Emekli hariç." · "{…}, {…} kişisel, {…} ortak cihaz" · "Çözülen, kapatılan talepleri de sayar. Süre, çözüm süresidir." · "{…}, {…} talep, ${detail(c, " · "Grafik olarak göster" · "{…}${m == widget.trend.last ? " · "Tarihi geçmiş plan" · "Geciken: planlanmış, tarihi geçmiş bakım." · "En eski {…} açık bakıma göre." · "Süresi geçti: kategorisinin bakım aralığı dolmuş cihaz; planı olmayabilir. Emekli hariç." · "Tamamlanmış, garanti dışı bakımlar ve ücretli servis kayıtları. Emekli cihazlar dahil." · "Cihaz detayı için satıra dokunun."

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `ReportsScreen` | Ekran 17: gerçek verili raporlar (FR-46, FR-47). Her sekme verisini ilk açıldığında ister. |
| `ReportTab` | Raporlar ekranının bir sekmesi: verisini kendisi yükler ve yeniler. Sekme değişince durumu korunur, yeniden istek atılmaz (K17). Üyeler: `ReportTab({fetch, isEmpty, kpis, cards})`, `fetch`, `isEmpty`, `cards`. <br>`kpis`: Grafiklerin üstündeki özet kutuları; değerleri aynı cevaptan gelir. |
| `ChartCard` | Grafik kartı: başlık, kapsam notu, grafik. Bütün değerler 0 ise bunu yazar. Üyeler: `ChartCard({title, isEmpty, chart, notes, footer})`, `title`, `isEmpty`, `chart`, `footer`. <br>`notes`: Grafiğin neyi saydığı; altında yazar (iş kuralı 3). |
| `ReportKpi` | Sekmenin üstündeki özet kutusu. Ana sayfadaki `StatCard` ile aynı dildedir: ikon kutusu, sayı, başlık. Dokunulmaz, bu yüzden oku yoktur. Üyeler: `ReportKpi({icon, title, count, note, tone, isAlert})`, `ReportKpi.money({icon, title, amount, note})`, `icon`, `title`, `count`, `amount`, `note`. <br>`tone`: Bir durumu sayan kutuda ikon, durum etiketinin rengindedir; yoksa modül renginde. <br>`isAlert`: Sorun bildiren sayı; 0'dan büyükse uyarı rengi alır. |
| `ReportKpiRow` | Kutular tek satırda, eşit en ve boyda. Üyeler: `ReportKpiRow({children})`, `children`. |
| `InventoryReportTab` | "Cihazlar" sekmesi: durum, kategori ve birim dağılımı (Ç1 - Ç3, FR-46). |
| `TicketReportTab` | "Talepler" sekmesi: altı aylık gidiş ve kategoriler (Ç4, Ç5, FR-46). |
| `MaintenanceReportTab` | "Bakım" sekmesi: açık bakımlar ve periyodik bakım ihtiyacı (Ç6, Ç7, FR-46). |
| `CostReportTab` | "Maliyet" sekmesi (Ç8, Ç9, FR-47). Yalnızca `reportCosts` yetkisi olan rolde kurulur; diğer rollerde istek hiç gitmez (iş kuralı 1). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/reports/reports_screen_test.dart` | 19 | sekme ilk açılışta bir kez istenir, geri dönünce yeniden istenmez · bir sekmenin hatası diğerini etkilemez, "Tekrar dene" yalnızca onu ister · yüklenirken iskelet görünür · hiç kayıt yoksa boş durum çizimi ve "Yenile" · aşağı çekince yalnızca açık sekme yenilenir; hatada eski grafikler kalır (NFR-02) · T18 özet kutuları: Cihazlar ve Talepler; değerler sekmenin tek isteğinden gelir (FR-46, K13) · Ç1 - Ç3: her ad ve değer yazıyla ve ekran okuyucuda; sıfır olan satır da yazılır · çubukların uzunluğu değerle orantılı, ölçek ortaktır · Ç5: açık, çözülen ve ortalama süre; süresi olmayan yazılmaz · Ç4: aya dokununca değerleri yazar; tablo aynı on iki sayıyı verir · yalnızca bir grafiğin değerleri 0 ise kartında yazar · IT_STAFF: "Maliyet" yok ve isteği hiç gitmez · ADMIN: "Maliyet" var, isteği sekme açılınca gider · Ç6, Ç7: sayılar ve kapsam notları · Ç6: 100 satır gelirse sınır yazar · Ç8, Ç9: tutarlar; satır cihaz detayını açar · … × …, yazı ×…: taşma yok · tablette iki sütun, telefonda tek sütun · animasyonlar kapalıyken grafik beklemeden çizilir (NFR-12) |
| `test/models/reports_test.dart` | 11 | cihaz raporu cevaptaki değerleri taşır · talep raporu: ay ayın ilk günüdür, ortalama süre boş gelebilir · maliyet raporu bakım maliyetine göre sıralanır · boş listeler hata değildir · ….… eksikse 0 yazılmaz, hata olur · cihaz: toplam emeklileri sayar; birimler toplanıp sıralanır · cevapta olmayan durum 0 sayılır · talep: toplam ve açık, kategorilerin toplamıdır · bakım: geciken plan "Planlandı" içinde sayılmaz; bugün dolan süre geçmiş sayılmaz · 100 satır gelirse liste kesilmiş sayılır · maliyet: toplamlar kategorilerin toplamıdır |

- Golden: `rapor-{cihazlar,talepler,bakim,maliyet}-*.png`. Backend: `ReportIntegrationTest`.
- Emülatör: E6, E7; değerler API ile aynı.

## 8. Öz denetim listesi

- [ ] `IT_STAFF`'ta maliyet isteği gidiyor mu? (Beklenen: hayır)
- [ ] Her değer yazıyla da görünüyor mu?
- [ ] Yatay çubuk doğru adın yanında mı?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| `fl_chart` büyük yazıda taşar | Ad ve değer Flutter yazısıdır |
| 100 satır sınırı sayıyı eksiltir | `isTruncated` ile belirtilir |

## 10. Sonuç ve sapmalar

- Emülatörde iki rolle denendi: bakım maliyeti 106.050 ₺, satın alma 4.398.400,50 ₺, API ile aynı (E7).
- Değer, grafik kutusu yerine altta normal yazıyla çıkar; kutu yazı boyutuyla büyümüyordu.
- `IT_STAFF`'ta maliyet isteğinin gitmediği testlidir; emülatörde ağ trafiği izlenmedi.
