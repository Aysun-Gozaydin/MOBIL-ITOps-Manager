# Modül: Raporlar

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 12 · **Gereksinimler:** FR-46, FR-47 · **İsterler:** R05, R07, R08, R09, R13, R14, R17, R28

Aynı adımın bakım kısmı ve ister tablosu: `maintenance.md`.

Alanlar `ReportController`, `ReportService`, `ReportQueryRepository`, `database/03_views.sql` ve `04_functions.sql`'den okundu; `PermissionMatrixIntegrationTest` ve
`ReportIntegrationTest` ile karşılaştırıldı. Sayılar 2026-12-28'de canlı sunucudan yalnızca okunarak alındı.

## Amaç ve kapsam

Yönetici ve BT personeli cihazların, taleplerin ve bakımların genel durumunu grafikten görür. Yönetici ayrıca bakım maliyetini görür.

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-46 | Cihaz, talep ve bakım sekmeleri: yedi grafik | Z |
| FR-47 | "Maliyet" sekmesi: iki grafik; yalnızca `ADMIN` | Z |

**Yapılmayacaklar:** dışa aktarma, tarih aralığı seçme (backend parametresi yok), garanti listesi, personel iş yükü grafiği, son işlemler (denetim kaydı Adım 13'te).
Backend'de karşılığı olmayan hiçbir seri çizilmez.

## Veri modelleri

Rapor uçları DTO değil `Map` döner; adlar SQL sütunlarının camelCase halidir. Modeller `models/reports.dart` içindedir. Zorunlu sayı eksikse hata olur, 0 yazılmaz.

| Model | Kaynak | Okunan alanlar |
|---|---|---|
| `InventoryReport` | `/reports/inventory` | `assetStatus[]{status, count}`, `categories[]{category, count}`, `departmentDistribution[]{departmentName, usageType, assetCount}` |
| `TicketReport` | `/reports/tickets` | `trend[]{month, opened, resolved}`, `byCategory[]{category, total, open, resolved, avgResolutionHours?}` |
| `MaintenanceReport` | `/reports/maintenance` | `schedule[]{status, overdue, daysUntil}`, `due[]{daysOverdue, hasPendingPlan}` |
| `CostReport` | `/reports/costs` | `byCategory[]{category, purchaseValue, maintenanceCost}`, `topMaintenanceCost[]{assetId, assetTag, brand, model, maintenanceCost}` |

Cevaptaki `warranty`, `workload`, `open`, `repeatedFaults` ve `departmentAssetValue` okunmaz.

## Kullanılan tablolar

Modül yalnızca okur: `assets`, `asset_categories`, `assignments`, `employees`, `departments`, `support_tickets`, `maintenance_records`, `warranty_service_records`,
`purchases`; view'lar `v_department_asset_distribution`, `v_maintenance_schedule`, `v_maintenance_due_by_interval`; fonksiyonlar `fn_asset_total_maintenance_cost`,
`fn_ticket_resolution_time`.

## Ekranlar ve davranışları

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

## İş kuralları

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

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/reports/inventory` | yok | 200 | 401, 403 |
| `GET /api/v1/reports/tickets` | yok | 200 | 401, 403 |
| `GET /api/v1/reports/maintenance` | yok | 200 | 401, 403 |
| `GET /api/v1/reports/costs` | yok | 200 | 401, 403 (`IT_STAFF`, `EMPLOYEE`) |

Sayfalama yoktur. Kullanılmayanlar: `/warranty`, `/asset-risk`, `/department-costs`, `/recent-activity`.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Cihaz, talep, bakım raporu | `reportOverview` | ✔ | ✔ | ✖ 403 |
| **R** Maliyet raporu | `reportCosts` | ✔ | ✖ 403 | ✖ 403 |

Dört uç `PermissionMatrixIntegrationTest`'te (FR-46, FR-47 satırları) üç rolle deneniyor.

## Hata yönetimi ve validasyon

Giriş alanı yoktur. 401'de giriş ekranı açılır. 403, ağ hatası ve 5xx sekmenin içinde gösterilir; yenilemede hata olursa eski grafikler kalır ve SnackBar çıkar.

## Diğer modüllerle ilişkiler

- **Ana sayfa:** aynı `ReportRepository` kullanılır, dört yeni metot eklenir. Ana sayfanın isteği değişmez.
- **Cihazlar:** Ç9 cihaz detayını açar. **Bakım:** Ç6'nın "Geciken" sayısı ana sayfa kartıyla aynıdır.
- **Tasarım sistemi:** grafik renkleri `AppColors` tarafında tek yerde tanımlanır (`design-system.md` "Adım 12'de denetlenir" notu burada karşılanır).
- **Yardım (FR-69):** "Geciken bakım ile süresi geçen bakım neden farklı?" (`ADMIN`, `IT_STAFF`), "Maliyet raporuna hangi tutarlar girer?" (`ADMIN`).

## Test senaryoları

**Kabul kriterleri**

| No | Kriter | Gereksinim |
|---|---|---|
| K13 | Dokuz grafiğin her değeri backend cevabıyla aynıdır | FR-46, FR-47, R09 |
| K14 | "Maliyet" yalnızca `ADMIN`'de vardır; `IT_STAFF`'ta istek gitmez | FR-47, R14 |
| K15 | Her değer dokunmadan yazıyla okunur; Ç4'ün değerleri dokununca ve tabloda da görünür | FR-46, NFR-10 |
| K16 | Grafik renkleri iki temada kontrast ve renk körlüğü ölçütünü geçer | NFR-10, NFR-11 |
| K17 | Sekmeler birbirinden bağımsız yüklenir; dört ekran durumu | NFR-01 |
| K18 | 360, 800 dp, yatay ve %130 yazıda taşma yok | NFR-05, NFR-10 |

**Otomatik testler**

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T14 | Birim | Dört model: canlı cevabın biçimindeki örnek, eksik alan, boş liste, `null` ortalama | K13 |
| T15 | Birim | Hesaplar: özet toplamları, Ç3 gruplaması, Ç6 ve Ç7 sayımı, 0 gün, 100 satır notu | K13 |
| T16 | Birim | Repository: dört yol; `IT_STAFF` ile `/costs` çağrılmaz | K14 |
| T17 | Ekran | Sekmeler role göre; istek ilk açılışta bir kez; bir sekmenin hatası diğerini etkilemez; yenileme | K14, K17 |
| T18 | Ekran | Özet kutuları (ek istek yok), dokuz grafiğin adları ve değerleri, açıklamalar, ekran okuyucu metni, Ç4'te dokunma ve tablo, Ç9'dan cihaz detayı | K13, K15 |
| T19 | Birim | Grafik renklerinin gerçek kart yüzeyine kontrastı en az 3:1, iki temada | K16 |
| T20 | Ekran | 360, 640 × 360, 800 dp, %130 yazı, animasyon kapalı | K18 |
| G15 | Golden | Raporlar: Cihazlar, Talepler ve Bakım; telefon, açık ve koyu (6 görüntü) | K15, K16 |
| G16 | Golden | Raporlar: Maliyet; telefon ve tablet, açık ve koyu (4 görüntü) | K16, K18 |

**Emülatörde** (E0 - E5, E8, E9 `maintenance.md`'de)

| No | Senaryo | Kriter |
|---|---|---|
| E6 | `IT_STAFF`: üç sekme; değerler API cevabıyla betikte karşılaştırılır; "Maliyet" yok; Ç4'te dokunma ve tablo | K13 - K15 |
| E7 | `ADMIN`: "Maliyet" değerleri API ile aynı; Ç9'dan cihaz detayı; toplamlar E0'dakiyle aynı (B1 ve B2 raporu bozmadı) | K13, K14 |

Raporlar kalıcı kayıt oluşturmaz.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/reports.dart` | Dört model ve hesaplar |
| `repositories/report_repository.dart` | Dört yeni uç |
| `providers/report_provider.dart` | Tek sekmenin yüklenmesi; dört sekme aynı sınıfı kullanır |
| `screens/reports/reports_screen.dart`, `widgets/` | Sekmeler ve kartlar |
| `widgets/charts/bar_rows.dart`, `month_columns.dart`, `chart_legend.dart` | `fl_chart` yalnızca bu klasörde kullanılır |
| `core/app_colors.dart` | Grafik renkleri |

- **Yeni paket:** `fl_chart` 1.3.2 (`03`'te planlıydı). MIT lisanslı, Flutter 3.27.4 ve üstünü ister; yanında `equatable` gelir. Ağ isteği ve izin istemez.
