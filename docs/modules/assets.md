# Modül: Cihaz (Envanter) Yönetimi

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı (QR eki FR-62 dahil) · **Tarih:** 2026-12-25 · **Adım:** 8 ·
**Gereksinimler:** FR-13 - FR-21, FR-62, FR-12'nin filtreli kısmı ·
**İsterler:** R03, R05, R06, R07, R08, R14

API alanları ve kurallar `backend/` kaynak kodundan okundu (`AssetController`, `AssetDtos`, `AssetService`, `AssetValidation`,
`AssetQueryRepository`, `AssetSpecRepository`, `SqlPaging`, `InsightQueryRepository`, `SecurityConfig`,
`GlobalExceptionHandler`, `DatabaseErrorMapper`) ve `PermissionMatrixIntegrationTest` ile karşılaştırıldı.

**Görünüm notu (2026-12-26):** bu dosyadaki iş kuralları geçerlidir; renk, yükleme göstergesi ve bileşen görünümü
Adım 8.5'te `design-system.md`'ye göre değişir.

## Amaç ve kapsam

`ADMIN` ve `IT_STAFF` kurumdaki bütün cihazları bulur, ekler, günceller ve durumunu değiştirir. `EMPLOYEE` yalnızca o an
kendisine zimmetli cihazları görür; ekranın adı onda "Cihazlarım"dır.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-13, FR-15 | Bütün cihazların sayfalı listesi; arama, durum ve kategori filtresi | Z |
| FR-14 | "Cihazlarım" | Z |
| FR-16 | Cihaz detayı; `EMPLOYEE` fiyat ve maliyeti görmez | Z |
| FR-17, FR-18 | Ekleme ve düzenleme formu | Z |
| FR-19 | Durumu elle değiştirme; emekliye ayırma onayı | Z |
| FR-12 | Ana sayfadaki durum kartından filtreli listeye gitme (Adım 7'den kalan) | Z |
| FR-20 | Konum değiştirme (`ADMIN`) | Z |
| FR-21 | Yaşam döngüsü | Z |
| FR-62 | QR / barkod ile cihaz bulma | F |

FR-12, FR-20 ve FR-21 2026-12-25'te zorunlu oldu, ertelenmez.

**Silme yok, emekliye ayırma var.** Cihazın silme ucu yoktur ve veritabanı silmeyi reddeder (`02`, `04`); zimmet, bakım ve
arıza geçmişi kaybolmamalıdır. Onun yerine durum "Emekli" yapılır. Bu **geri alınamaz**, bu yüzden silme onayı gibi açık bir
onay istenir (NFR-08). Duyurudaki gerçek silme isteri (R03) yorum ve bildirim silmeyle karşılanır (FR-33, FR-44).

**Bu adımda yapılmayacaklar**

- Zimmet verme, iade, devir ve teslim onayı (Adım 10). Detayda cihazın sahibi yalnızca okunur.
- Bakım ve arıza işlemleri. Burada yalnızca yaşam döngüsünde görünürler; Adım 12'de detaya "Bakım" bölümü eklenir (`maintenance.md`).
- Satın alma kaydı seçme. Var olan bağ gösterilir ve düzenlemede korunur (iş kuralı 6).
- Kategori ve departman yönetimi (Adım 13), son görülen listenin çevrimdışı okunması (Adım 14a). Form taslağı (FR-64) kapsam dışıdır.
- Tedarikçi yönetimi; departmana veya kişiye göre filtre; sıralama seçimi. Gereksinimlerde yok.
- Fotoğraf, dışa aktarma, uygulamanın QR etiketi üretmesi.

## Veri modelleri

Tarihler `YYYY-MM-DD`, zamanlar ISO-8601'dir. Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur, varsayılan uydurulmaz.

**Enum'lar** (`models/enums.dart`)

| Enum | Backend değeri → ekrandaki ad |
|---|---|
| `AssetStatus` | `AVAILABLE` Müsait · `ASSIGNED` Zimmetli · `IN_MAINTENANCE` Bakımda · `FAULTY` Arızalı · `RETIRED` Emekli |
| `PhysicalCondition` | `NEW` Yeni · `GOOD` İyi · `FAIR` Orta · `POOR` Kötü · `DAMAGED` Hasarlı |
| `WarrantyState` | `ACTIVE` Garantili · `EXPIRING_SOON` Garantisi bitiyor (60 gün ve altı) · `EXPIRED` Garantisi bitti · `NO_WARRANTY` Garanti bilgisi yok |
| `SpecType` | `COMPUTER` · `PRINTER` · `NETWORK` · `MONITOR` · `NONE` (ekranda gösterilmez, hangi alanların çıkacağını belirler) |

**`AssetListItem`** (`models/asset.dart`): `assetId`, `assetTag`, `categoryId`, `categoryName`, `specType`, `brand`, `model`,
`serialNumber`?, `status`, `physicalCondition`, `departmentId`?, `departmentName`?, `holderEmployeeId`?, `holderName`?,
`location`? (hazır metin: "A Blok / 2 / 201"), `warrantyEndDate`?, `warrantyState`. (`?` = boş olabilir)

**`AssetDetail`** (aynı dosya), listedekilere ek olarak (hazır `location` metni yerine `currentLocation` gelir):

| Grup | Alanlar |
|---|---|
| Satın alma | `purchaseId`?, `invoiceNumber`?, `purchaseDate`?, `supplierId`?, `supplierName`?, `purchasePrice`? |
| Garanti | `warrantyStartDate`?, `warrantyDaysLeft`? (bitmişse eksi) |
| Zimmet | `activeAssignmentId`?, `assignedAt`?, `acknowledgedAt`? |
| Konum | `currentLocation`? → `AssetLocation`: `locationId`, `building`, `floor`?, `room`?, `validFrom`, `validTo`?, `changedById`, `changedByName`, `note`? |
| Diğer | `notes`?, `totalMaintenanceCost`?, `specs`, `createdAt`, `updatedAt` |

`EMPLOYEE` cevabında backend satın alma grubunun tamamını ve `totalMaintenanceCost`'u `null` gönderir. `notes` gizlenmez.

**`specs`** bir nesnedir; kayıt yoksa boş (`{}`) gelir:

| `specType` | Alanlar (ilki zorunlu) |
|---|---|
| `COMPUTER` | `computerKind`, `cpu`, `ramGb`, `storageGb`, `storageType`, `osName`, `osVersion` |
| `PRINTER` | `printerType`, `color`, `duplex`, `ipAddress` |
| `NETWORK` | `deviceType`, `portCount`, `ipAddress`, `macAddress`, `firmwareVersion` |
| `MONITOR` | `screenSizeInch`, `resolution`, `panelType` |

**Dikkat:** `screenSizeInch` istekte sayı, cevapta **metin** (`"27"`) olarak gelir; model ikisini de okur.

**Yardımcı modeller:** `AssetCategory` (`categoryId`, `name`, `specType`), `Department` (`departmentId`, `name`, `active`),
`AssetEvent` (`eventTime`, `eventType`, `actorName`?, `subject`?, `fromValue`?, `toValue`?, `note`?),
`PageResult<T>` (`content`, `page`, `size`, `totalElements`, `totalPages`).

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `assets` | Okuma, ekleme, güncelleme, durum |
| `computer_specs`, `printer_specs`, `network_device_specs`, `monitor_specs` | Kategoriye göre teknik özellik |
| `asset_location_history` | Güncel konum; yeni konum ekleme |
| `asset_categories`, `departments` | Seçim listeleri, yalnızca okuma |
| `assignments`, `employees` | Cihazın sahibi, yalnızca okuma |
| `purchases`, `suppliers` | Fatura ve tedarikçi bilgisi, yalnızca okuma |
| `audit_logs` | Değişikliği yapan, backend tarafından yazılır |

Yaşam döngüsü ayrıca `fault_records`, `maintenance_records`, `maintenance_status_history`, `warranty_service_records` ve
`support_tickets` tablolarını okur.

## Ekranlar ve davranışları

### 5. Cihaz listesi (`/assets`)

Satırda marka ve model (başlık), etiket ve kategori (alt satır), varsa sahibi veya ortak kullanan departman, sağda durum etiketi.
Satıra dokununca detay açılır.

**`ADMIN` ve `IT_STAFF`: "Cihazlar"**

- **Arama:** etiket, marka, model, seri numarası ve sahibinin adında arar. Yazma 400 ms durunca istek gider; geç gelen eski
  cevap yok sayılır.
- **Filtre:** durum (tek seçim) ve kategori (tek seçim); arama kutusunun altında. Etkin filtre görünür ve tek tek kaldırılır.
- **Sayfalama:** 20'şer kayıt, etikete göre sıralı. Liste sonuna yaklaşınca sonraki sayfa yüklenir. Arama veya filtre
  değişince ilk sayfaya dönülür. Araya yeni kayıt girince tekrar gelen cihaz, numarasına bakılarak bir kez gösterilir.
- **Toplam:** "{n} cihaz". Durum filtresi yokken "(emekliler dahil)" eklenir; ana sayfadaki "Toplam cihaz" emeklileri
  saymadığı için iki sayı farklıdır.
- **"Cihaz ekle"** düğmesi sağ alttadır.

**`EMPLOYEE`: "Cihazlarım"**

- Yalnızca o an kendisine zimmetli cihazlar. Backend tek liste döner; arama, filtre, sayfalama ve "Cihaz ekle" yoktur.

| Durum | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Loading | İlk yüklemede ortada gösterge; sonraki sayfada listenin altında | Ortada gösterge |
| Error | Mesaj ve "Tekrar dene"; sonraki sayfa hatası listenin altında, yüklenenler kalır | Mesaj ve "Tekrar dene" |
| Empty | Filtresiz: "Henüz cihaz yok" ve "Cihaz ekle". Aramada: "Aramanızla eşleşen kayıt yok" ve "Filtreleri temizle" | "Üzerinize zimmetli cihaz yok" |
| Yenileme | Aşağı çekerek; hata olursa eski liste kalır, SnackBar çıkar | Aynı |

### 6. Cihaz detayı (`/assets/:id`)

| Bölüm | İçerik | Kim görür? |
|---|---|---|
| Başlık | Marka, model, etiket, durum etiketi | Hepsi |
| Genel | Kategori, seri no, fiziksel durum, departman, notlar | Hepsi |
| Teknik özellik | Yalnızca dolu alanlar; hiç yoksa "Teknik özellik girilmemiş" | Hepsi |
| Zimmet | Sahibi, veriliş zamanı, teslim onayı var / bekliyor; "Zimmet detayını aç" (Adım 10) | Hepsi |
| Konum | Bina / kat / oda; yoksa "Konum girilmemiş" | Hepsi |
| Garanti | Başlangıç, bitiş, durum, kalan gün | Hepsi |
| Satın alma ve maliyet | Fiyat, fatura, tarih, tedarikçi, toplam bakım maliyeti | `ADMIN`, `IT_STAFF` |
| Yaşam döngüsü | Olaylar, en yeni üstte | `ADMIN`, `IT_STAFF` |

**İşlemler:** Düzenle ve Durum değiştir (`ADMIN`, `IT_STAFF`), Konum değiştir (`ADMIN`). `EMPLOYEE` bu düğmeleri görmez; onun tek düğmesi "Sorun bildir"dir (Adım 9), yeni talep
formunu cihaz seçili açar.
Adım 10'dan sonra çubuğun birincil düğmesi müsait ve kişisel cihazda "Zimmetle", zimmetli cihazda "İade al"dır; tablo `assignments.md`
"Diğer ekranlardaki bağlantılar" bölümündedir.

| Durum | Görünüm |
|---|---|
| Loading | Ortada gösterge. Yaşam döngüsü ayrı istektir, kendi bölümünde yüklenir |
| Error | Mesaj ve "Tekrar dene". 404: "Kayıt bulunamadı veya kaldırılmış." ve "Geri dön". Yaşam döngüsü hatası yalnızca kendi bölümünü etkiler |
| Empty | Kayıt ya vardır ya 404'tür; boş bölümler yukarıdaki metinleri gösterir |

**Durum değiştirme** (alttan açılan seçim)

| Şu anki durum | Seçilebilenler |
|---|---|
| Müsait | Arızalı, Emekli |
| Arızalı | Müsait, Emekli |
| Zimmetli | Kapalı: "Zimmetli cihazın durumu, iade alınınca değişir" |
| Bakımda | Kapalı: "Durum, bakım kaydı kapatılınca değişir" |
| Emekli | Kapalı: "Emekli cihazın durumu değiştirilemez" |

**Emekliye ayırma onayı** (silme onayının karşılığı): başlık "Cihaz emekliye ayrılsın mı?", metin "{etiket} bir daha zimmetlenemez
ve bu işlem geri alınamaz. Geçmiş kayıtları korunur.", düğmeler "Vazgeç" ve hata renginde "Emekliye ayır".

**Konum değiştirme:** `ADMIN` için küçük form; bina, kat, oda, not. Kutu ekrana yakın genişliktedir ("Yerleşim"
tablosundaki "Onay" satırı). Emekli cihazda kapalıdır.

### 7. Cihaz ekle / düzenle (`/assets/new`, `/assets/:id/edit`)

- Bölümler: Kimlik · Garanti ve fiyat · Teknik özellik · Notlar. Kategori seçilince o türün teknik alanları görünür;
  kategori değişirse önceki türün alanları temizlenir. `NONE` türünde bölüm hiç çıkmaz.
- Düzenlemede kategori ve durum salt okunurdur; backend bu uçta ikisini de değiştirmez.
- Kaydedince form kapanır, önceki ekran yenilenir ve "Kaydedildi" görünür. Eklemeden sonra yeni cihazın detayı açılır.
- Değişiklik varken geri basılırsa "Değişiklikler kaybolacak" onayı istenir.

| Durum | Görünüm |
|---|---|
| Loading | Kategori, departman ve (düzenlemede) cihaz yüklenirken ortada gösterge; gönderirken yalnızca düğme kilitli |
| Error | Yükleme: mesaj ve "Tekrar dene". Gönderme: girilenler korunur (bkz. "Hata yönetimi") |
| Empty | Kategori listesi boşsa "Önce kategori tanımlanmalı"; form açılmaz |

### 22. QR / barkod okutma (`/assets/scan`)

Cihaz listesinin üst çubuğundaki "QR / barkod okut" düğmesiyle açılır; üç rolde de vardır.

- **Kodun içeriği:** düz metin olarak cihazın demirbaş etiketi veya seri numarasıdır (örnek: `A-0001`). Adres (URL) gibi başka
  içerikler çözümlenmez, "bulunamadı" sayılır.
- **Akış:** kod okununca kamera durur ve cihaz aranır. Bulununca okutma ekranının yerine cihaz detayı açılır; geri tuşu listeye döner.
- **Elle yazma:** "Kodu elle yaz" her zaman vardır; etiketi yıpranmış cihaz ve kamerası olmayan telefon içindir.
- Uygulama arka plana geçince kamera kapanır.

| Durum | Görünüm |
|---|---|
| Loading | Kamera açılırken ve cihaz aranırken gösterge |
| Error | Kamera izni yok: "Kamera izni verilmedi. İzni telefonun ayarlarından açabilir veya kodu elle yazabilirsiniz." Kamera başka nedenle açılamazsa "Kamera açılamadı. Kodu elle yazabilirsiniz." İkisinde de "Kamerayı yeniden dene". Arama hatası: mesaj ve "Tekrar dene" |
| Empty | `ADMIN`, `IT_STAFF`: "Bu koda ait cihaz bulunamadı". `EMPLOYEE`: "Üzerinize zimmetli cihazlar arasında bu kod yok". İkisinde de okunan kod ve "Yeniden okut" |

### Yerleşim

| Ekran | 600 dp altı | 600 dp ve üstü |
|---|---|---|
| Liste | Alt menü, tek sütun | Yan ray; tek sütun, en fazla 720 dp, ortada |
| Detay | Bölümler alt alta | İki sütun: solda genel, teknik, garanti, satın alma; sağda zimmet, konum, yaşam döngüsü |
| Form | Tam genişlik | En fazla 560 dp, ortada |
| Onay | Ekrana yakın genişlik | En fazla 480 dp |
| QR okutma | Kamera tam genişlik, elle yazma altta | Kamera en fazla 560 dp, ortada |

Detay ve form menünün üstünde tam ekran açılır. Filtreler dar ekranda alt satıra geçer. 360 dp'de ve %130 yazıda taşma olmaz.

## İş kuralları

1. Liste ucu `can(role, assetListAll)` ile seçilir: evet ise `/assets`, hayır ise `/assets/my`. `EMPLOYEE` için `/assets` hiç çağrılmaz.
2. Yeni cihaz her zaman "Müsait" başlar; formda durum alanı yoktur.
3. "Zimmetli" ve "Bakımda" elle seçilemez, sistem atar. "Emekli" son durumdur.
4. Aktif zimmeti olan cihaz departmana (ortak kullanıma) verilemez. Kontrol `activeAssignmentId` ile yapılır, durumla değil:
   bakımdaki cihazın da sahibi olabilir. Bu cihazda departman alanı kapalıdır.
5. Seçim listesinde yalnızca aktif departmanlar vardır. Cihazın mevcut departmanı pasifse o da listede kalır.
6. **Güncelleme bütün alanların yerine geçer:** gönderilmeyen alan boşaltılır. Bu yüzden form, göstermediği `purchaseId`
   değerini de geri gönderir; yoksa düzenleme cihazın fatura bağını siler.
7. Teknik özelliklerin hiçbiri girilmemişse `specs` `null` gönderilir. Girilen varsa türün zorunlu alanı da istenir. Yazıcıda
   `color: false` da değer sayılır; yazıcı türü seçilmeden gönderilmez.
8. Var olan teknik özellik değiştirilir ama tamamen kaldırılamaz (bkz. "Bilinen kısıtlar").
9. Durum ve form işlemlerinden sonra detay ve liste yeniden yüklenir; ekranda tahmini değer gösterilmez.
10. Ana sayfadaki Müsait, Zimmetli, Bakımda ve Arızalı kartları listeyi o durumla açar; "Toplam cihaz" filtreleri temizler.
    Karta her dokunuşta önceki arama ve kategori filtresi de temizlenir, liste baştan açılır (etkin filtre görünsün diye).
11. Notlar alanının altında "Cihazın sahibi bu notu görebilir" yazar; backend notu `EMPLOYEE`'ye de gönderir.
12. **Kodla arama:** ayrı bir backend ucu yoktur. `ADMIN` ve `IT_STAFF` için `GET /assets?q={kod}&size=100`, `EMPLOYEE` için `/assets/my`
    çağrılır. Backend "içinde geçen" kayıtları döner, bu yüzden mobil yalnızca **tam eşleşeni** alır (büyük / küçük harf fark etmez;
    önce etiket, sonra seri numarası). `A-0001` kodu `A-00012` cihazını açmaz.
13. Boş veya 100 karakterden uzun kod için istek gönderilmez (seri numarasının sınırı 100).

**Bilinen kısıtlar**

- **Teknik özellikler tamamen silinemez.** Backend boş gelen `specs`'i "değiştirme" sayar ve eski kaydı korur. Form boş kaydetmeye
  izin verseydi kullanıcı sildiğini sanır, eski değerler ise kalırdı. Bu yüzden kayıtlı teknik özelliği olan cihazda türün
  zorunlu alanı istenmeye devam eder; diğer alanlar tek tek boşaltılabilir.
- **Çok kısa kod:** kodla arama en fazla 100 kayıt çeker. Yazılan kod 100'den fazla cihazda geçiyorsa (örnek: yalnızca "A") tam
  eşleşen kayıt bu sayfaya girmeyebilir. Gerçek etiket ve seri numaraları bundan uzundur.
- Cihaz değişince ana sayfadaki sayılar, ana sayfaya dönülünce kendiliğinden yenilenir (2026-12-27, `dashboard.md`).

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/assets` | `page` (0'dan), `size`, `q`, `status`, `categoryId` | 200, `PageResponse` | 400, 401, 403 |
| `GET /api/v1/assets/my` | yok | 200, liste (sayfasız) | 401 |
| `GET /api/v1/assets/{id}` | yok | 200, detay | 401, 403 (başkasının cihazı), 404 |
| `POST /api/v1/assets` | form alanları | 201, detay | 400, 401, 403, 409 |
| `PUT /api/v1/assets/{id}` | form alanları, `categoryId` yok | 200, detay | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/assets/{id}/status` | `{ "status": "FAULTY" }` | 200, detay | 400, 401, 403, 404, 409 |
| `POST /api/v1/assets/{id}/locations` | `building`, `floor`, `room`, `note` | 201, konum geçmişi | 400, 401, 403, 404, 409 |
| `GET /api/v1/assets/{id}/timeline` | yok | 200, olay listesi | 401, 403, 404 |
| `GET /api/v1/asset-categories` | yok | 200, liste | 401 |
| `GET /api/v1/departments?active=true` | `active` | 200, liste | 401 |

- `size` varsayılan 20, en fazla 100. Sıralama verilmezse etikete göredir.
- Backend'de olup kullanılmayanlar: `departmentId`, `holderId`, `sort` parametreleri; `PUT /{id}/specs` (aynı iş `PUT /{id}`
  ile yapılır); `GET /{id}/locations` (konum değişiklikleri yaşam döngüsünde vardır).
- `EMPLOYEE` olmayan bir cihaz numarası isterse de 403 alır; kaydın var olup olmadığı belli olmaz.

**Yaşam döngüsü olayları:** `CREATED` Kaydedildi · `ASSIGNED` Zimmetlendi · `RETURNED` İade alındı · `TRANSFERRED` Devredildi ·
`LOCATION` Konum değişti · `FAULT` Arıza bildirildi · `FAULT_CLOSED` Arıza kapandı · `MAINTENANCE` Bakım durumu değişti ·
`WARRANTY_SENT` Garantiye gönderildi · `WARRANTY_RETURNED` Garantiden döndü · `TICKET` Talep açıldı. `fromValue` ve `toValue`
olaya göre farklı enum'lardır; Türkçe karşılığıyla gösterilir, ham değer yazılmaz:

| Olay | Değerin adı | Backend değeri → ekrandaki ad |
|---|---|---|
| `ASSIGNED`, `RETURNED`, `TRANSFERRED` | Fiziksel durum | `PhysicalCondition` ile aynı |
| `FAULT` | Önem | `LOW` Düşük · `MEDIUM` Orta · `HIGH` Yüksek · `CRITICAL` Kritik |
| `FAULT_CLOSED` | Durum | `OPEN` Açık · `INVESTIGATING` İnceleniyor · `RESOLVED` Çözüldü · `UNRESOLVED` Çözülemedi |
| `MAINTENANCE` | Durum | `PLANNED` Planlandı · `IN_PROGRESS` Devam ediyor · `WAITING` Beklemede · `COMPLETED` Tamamlandı · `CANCELLED` İptal edildi |
| `WARRANTY_RETURNED` | Sonuç | `SENT` Gönderildi · `COMPLETED` Tamamlandı · `REJECTED` Reddedildi |
| `TICKET` | Durum | `OPEN` Açık · `IN_PROGRESS` İşlemde · `WAITING` Beklemede · `RESOLVED` Çözüldü · `CLOSED` Kapalı |

`MAINTENANCE` olayının konusu bakım türüdür: `PREVENTIVE` Önleyici bakım · `CORRECTIVE` Düzeltici bakım.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Bütün cihazlar | `assetListAll` | ✔ | ✔ | ✖ 403 |
| **R** Kendi cihazları | `assetListOwn` | ✔ | ✔ | ✔ |
| **R** Detay | `assetView` | ✔ | ✔ | Kendi, fiyatsız; başkasınınki 403 |
| **C** Ekleme | `assetCreate` | ✔ | ✔ | ✖ 403 |
| **U** Güncelleme | `assetUpdate` | ✔ | ✔ | ✖ 403 |
| **U** Durum, emekliye ayırma | `assetChangeStatus` | ✔ | ✔ | ✖ 403 |
| **U** Konum | `assetChangeLocation` | ✔ | ✖ 403 | ✖ 403 |
| **R** Yaşam döngüsü | `assetTimeline` | ✔ | ✔ | ✖ 403 |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Yetki üç yerde uygulanır:

1. **Ekran:** düğme `can()` ile gösterilir veya gizlenir.
2. **Rota:** `/assets/new` `assetCreate`, `/assets/:id/edit` `assetUpdate`, `/assets/scan` `assetView` ister; yetkisi olmayan `/home`'a yönlenir (R13).
3. **Backend:** düğme gizli olsa da istek elle gönderilirse `SecurityConfig` 403 döner. Tablodaki sekiz satırın her biri
   `PermissionMatrixIntegrationTest`'te üç rolle deneniyor. Başkasının cihazını istemek `AssetIntegrationTest`'te,
   silme ucunun olmadığı `AssetWebMvcTest`'te deneniyor.

## Hata yönetimi ve validasyon

**Form kuralları** (backend ile aynı kural ve mesaj; tek fark IP kontrolüdür. Hata alanın altında, NFR-03)

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Etiket `assetTag` | ✔ | Boş olamaz | "Demirbaş etiketi zorunludur" |
| | | En fazla 30, tekil | "Etiket en fazla 30 karakter" |
| Kategori `categoryId` | ✔ (eklemede) | Seçilmeli | "Kategori zorunludur" |
| Marka `brand` | ✔ | Boş olamaz, en fazla 100 | "Marka zorunludur" / "Marka en fazla 100 karakter" |
| Model `model` | ✔ | Boş olamaz, en fazla 100 | "Model zorunludur" / "Model en fazla 100 karakter" |
| Seri no `serialNumber` | | En fazla 100, tekil | "Seri numarası en fazla 100 karakter" |
| Departman `departmentId` | | Aktif departman | Listeden seçilir |
| Fiziksel durum `physicalCondition` | ✔ | Eklemede hazır seçili: İyi (backend varsayılanı) | "Fiziksel durum zorunludur" |
| Fiyat `purchasePrice` | | 0 veya üstü | "Fiyat negatif olamaz" |
| | | 10 basamak, 2 ondalık | "Fiyat en fazla 10 basamak ve 2 ondalık olabilir" |
| Garanti `warrantyStartDate`, `warrantyEndDate` | | İkisi birlikte veya ikisi de boş | "Garanti başlangıç ve bitiş tarihi birlikte girilmeli veya ikisi de boş bırakılmalı" |
| | | Bitiş başlangıçtan önce olamaz | "Garanti bitiş tarihi başlangıç tarihinden önce olamaz" |
| Notlar `notes` | | Backend'de sınır yok | |

**Teknik özellik kuralları**

| Alan | Kural | Mesaj |
|---|---|---|
| `computerKind` | Bilgisayarda zorunlu: `LAPTOP` Dizüstü, `DESKTOP` Masaüstü, `SERVER` Sunucu | "Bilgisayar türü zorunludur" * |
| `printerType` | Yazıcıda zorunlu: `LASER` Lazer, `INKJET` Mürekkep püskürtmeli, `DOT_MATRIX` Nokta vuruşlu, `MULTIFUNCTION` Çok işlevli | "Yazıcı türü zorunludur" * |
| `deviceType` | Ağ cihazında zorunlu: `SWITCH` Anahtar, `ROUTER` Yönlendirici, `ACCESS_POINT` Erişim noktası, `FIREWALL` Güvenlik duvarı | "Ağ cihazı türü zorunludur" * |
| `screenSizeInch` | Monitörde zorunlu | "Ekran boyutu zorunludur" * |
| | En az 0,1 | "Ekran boyutu pozitif olmalı" |
| | 3 basamak, 1 ondalık | "Ekran boyutu en fazla 3 basamak ve 1 ondalık" |
| `ramGb`, `storageGb`, `portCount` | Pozitif tam sayı | "RAM pozitif olmalı", "Depolama pozitif olmalı", "Port sayısı pozitif olmalı" |
| `storageType`, `panelType` | `HDD`, `SSD`, `NVME`; `IPS`, `VA`, `TN`, `OLED` | Listeden seçilir |
| `cpu` | En fazla 100 | "İşlemci en fazla 100 karakter" |
| `osName`, `osVersion`, `firmwareVersion` | En fazla 50 | "İşletim sistemi...", "Sürüm...", "Firmware en fazla 50 karakter" |
| `resolution` | En fazla 20 | "Çözünürlük en fazla 20 karakter" |
| `ipAddress` | Gerçek bir IPv4 veya IPv6 adresi. **Mobil backend'den sıkıdır:** backend'in deseni yalnızca karakterlere baktığı için "abc" gibi değerleri de geçirir | "Geçersiz IP adresi" |
| `macAddress` | `00:1A:2B:3C:4D:5E` veya `-` ile | "Geçersiz MAC adresi" |

\* Backend mesajında alanın İngilizce adı da vardır ("(computerKind)"); mobil, kontrolü önceden yapıp sade halini gösterir.

**Konum:** bina zorunlu, en fazla 100 ("Bina zorunludur"); kat 20, oda 50, not 255 karakter.

Ondalık ayırıcı olarak virgül ve nokta kabul edilir, backend'e sayı gider. Sayıya çevrilemeyen girişte "Geçerli bir sayı girin"
yazar. Etiket, marka, model ve seri numarasının başındaki ve sonundaki boşluk atılır.

**Sunucudan gelen hatalar**

| Kod | Ne zaman? | Kullanıcının gördüğü mesaj | Gösterim |
|---|---|---|---|
| 400, `fieldErrors` dolu | Alan kuralı | Backend'in alan mesajı | Alanın altında. Teknik özellikler `specs.ramGb` gibi adla gelir |
| 400, yalnızca `message` | Garanti, kategori veya özellik kuralı | Backend mesajı | SnackBar |
| 401 | Oturum bitti | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| 403 | Yetki yok, cihaz artık kendisinde değil | "Bu işlem için yetkiniz yok." | Detayda hata görünümü, işlemde SnackBar |
| 404 | Cihaz yok | "Kayıt bulunamadı veya kaldırılmış." | Detayda hata görünümü ve "Geri dön" |
| 409, form | Etiket kullanılıyor | "Bu demirbaş etiketi başka bir cihazda kullanılıyor" | Diyalog; form açık kalır, girilenler korunur |
| | Seri no kullanılıyor | "Bu seri numarası başka bir cihaza kayıtlı" | Aynı |
| | Zimmetli cihaza departman | "Zimmetli cihaz ortak kullanıma (departmana) verilemez; önce iade alınmalı" | Aynı |
| | Pasif departman | "Pasif departman ortak cihaz sahibi yapılamaz" | Aynı |
| 409, durum veya konum | Cihaz o sırada zimmetlendi, bakıma alındı veya emekli edildi | Backend mesajı (örnek: "Zimmetli cihazın durumu elle değiştirilemez; önce iade alınmalı") | Diyalog; ardından detay yenilenir |
| Ağ hatası, zaman aşımı | | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." | Ekranda "Tekrar dene"; formda SnackBar, girilenler korunur |
| 5xx, okunamayan cevap | | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." | Aynı |

Kaydetme zaman aşımına uğrarsa kayıt sunucuda oluşmuş olabilir. İkinci gönderimde etiket tekil olduğu için çift kayıt oluşmaz,
409 gelir.

## Diğer modüllerle ilişkiler

- **Ana sayfa (Adım 7):** durum kartları listeyi filtreli açar; `ComingSoonScreen` bu bölümden kalkar.
- **Tasarım sistemi (Adım 8.5):** yaşam döngüsü ortak `AppTimeline` bileşenine taşınır; `AssetEvent` → `TimelineEntry` çevirisi cihaz
  modülünde kalır. Olaylar, sıra, metinler ve ayrı yükleme davranışı değişmez. Talep ve bakım geçmişi aynı bileşeni kullanır.
- **Talepler (Adım 9):** `EMPLOYEE` talep açarken kendi cihazını `/assets/my` listesinden seçer.
- **Zimmet (Adım 10):** detaya "Zimmetle", "İade al" ve zimmet detayına geçiş eklenir. Zimmet cihazın durumunu değiştirdiği için cihaz listesi,
  detayı ve yaşam döngüsü zimmet değişikliğini de dinler.
- **Bildirimler (Adım 11):** bildirimden `/assets/:id` açılır.
- **Bakım (Adım 12):** bakım başlayınca ve bitince durum değişir. Detayın "Bakım" bölümü cihazın bakım kayıtlarını ve bakım planlama formunu açar.
- Bu adımda yazılan `PageResult`, `StatusChip`, onay diyaloğu ve `formatters.dart` sonraki modüllerde de kullanılır.

## Test senaryoları

**Kabul kriterleri.** `02`'de yalnızca cihazlara ait bir AC yoktur; AC-14 (internetsiz liste) burada da denenir. Modülün kendi kriterleri:

| No | Kriter | Gereksinim |
|---|---|---|
| K1 | `ADMIN` ve `IT_STAFF` bütün cihazları sayfa sayfa görür; arama ve iki filtre birlikte çalışır | FR-13, FR-15 |
| K2 | `EMPLOYEE` yalnızca kendi cihazlarını görür; ekleme, düzenleme ve durum düğmesi yoktur | FR-14, R14 |
| K3 | `EMPLOYEE` detayında fiyat, fatura ve maliyet görünmez | FR-16 |
| K4 | Geçerli formla cihaz eklenir; kullanılan etiket reddedilir ve girilenler kaybolmaz | FR-17 |
| K5 | Düzenleme kaydedilir; değiştirilmeyen alanlar ve fatura bağı korunur | FR-18 |
| K6 | Durum yalnızca izin verilen geçişlerle değişir; emekliye ayırma onay ister ve geri alınamaz | FR-19, NFR-08 |
| K7 | Konumu yalnızca `ADMIN` değiştirir; yaşam döngüsünde görünür | FR-20, FR-21 |
| K8 | Dört ekran durumu, 360 ve 800 dp'de taşmasız çalışır | NFR-01, NFR-05 |
| K9 | Okutulan veya elle yazılan kodla doğru cihaz açılır; `EMPLOYEE` yalnızca kendi cihazını bulur; kamera izni yoksa ekran kullanılabilir kalır | FR-62, AC-16 |

**Otomatik testler** (sahte HTTP cevabı veya sahte repository; yalnızca `test/` altında)

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T01 | Birim | Modeller: tam cevap, boş alanlar, eksik zorunlu alan, bilinmeyen enum, metin gelen `screenSizeInch` | K1, K3 |
| T02 | Birim | Repository: yol, parametre ve gövde; boş `q` ve filtre gönderilmez; güncelleme gövdesi bütün düzenlenebilir alanları ve `purchaseId`'yi içerir; boş `specs` `null` | K1, K5 |
| T03 | Birim | Form kuralları: her alanın sınırı ve bir fazlası, garanti çifti, ondalık virgül, IP, MAC | K4 |
| T04 | Birim | Durum geçişleri: 5 durumun seçenekleri; `EMPLOYEE` için hiçbiri | K6 |
| T05 | Birim | Liste: sonraki sayfa, son sayfa, tekrar eden kayıt, filtrede başa dönme, geç gelen eski cevap | K1 |
| T06 | Birim | Rota: `/assets/new`, `/assets/5`, `/assets/5/edit` × 3 rol | K2 |
| T07 | Birim | Tarih ve para biçimi | K3 |
| T08 | Ekran | Liste: dört durum, arama boş sonucu, sonraki sayfa hatası, yenileme hatası; detaydan dönünce klavye açılmaz | K8 |
| T09 | Ekran | "Cihazlarım": yalnızca `/assets/my` çağrılır; arama, filtre ve ekleme yok | K2 |
| T10 | Ekran | Detay: üç rolün bölümleri ve düğmeleri; 403 ve 404; yaşam döngüsü hatası sayfayı bozmaz; konum formunda bina boşken istek gitmez; konum düğmesi emekli cihazda ve `IT_STAFF`'ta yoktur | K2, K3, K7 |
| T11 | Ekran | Form: kategoriye göre alanlar, alan hatası, 409'da girilenlerin kalması, çift dokunma, kaydetmeden çıkma onayı | K4, K5 |
| T12 | Ekran | Emekliye ayırma: "Vazgeç" istek göndermez, onay bir istek gönderir; 409'da detay yenilenir | K6 |
| T13 | Ekran | Ana sayfa kartından filtreli liste; filtre elle değiştirildikten sonra aynı karta yeniden dokununca kartın filtresi yine uygulanır; liste kaydırılmışken karta dokununca baştan açılır | FR-12 |
| T14 | Ekran | 360, 599, 600 ve 800 dp; 360 dp'de %130 yazı; konum kutusunun genişliği | K8 |
| T15 | Birim | Kodla arama: tam eşleşme, "içinde geçen" kaydın atlanması, büyük / küçük harf, seri numarası, boş ve uzun kodda istek gitmemesi; `EMPLOYEE`'de yalnızca `/assets/my` | K9 |
| T16 | Ekran | Okutma: sahte okuyucuyla bulundu, bulunamadı, arama hatası, izin yok, elle yazma; art arda gelen aynı kod tek istek gönderir | K9 |
| T17 | Birim | Rota: `/assets/scan` × 3 rol; "scan" cihaz numarası sanılmaz | K9 |

**Emülatörde, bulut backend'iyle** (parolaları kullanıcı girer)

| No | Senaryo | Kriter |
|---|---|---|
| E1 | `ADMIN`: liste, sonraki sayfa, arama, filtre, ana sayfa kartından geçiş | K1 |
| E2 | `IT_STAFF`: `MOB-TEST-001` etiketli cihazı ekleme; aynı etiketle ikinci deneme | K4 |
| E3 | `IT_STAFF`: E2'deki cihazı düzenleme; faturalı bir cihazda aynı değerlerle kaydedip fatura bağının kaldığını görme | K5 |
| E4 | `ADMIN`: test cihazının konumunu değiştirme, yaşam döngüsünde görme | K7 |
| E5 | `IT_STAFF`: test cihazı Arızalı → Müsait → Emekli; sonra durumun kapalı olması | K6 |
| E6 | `EMPLOYEE`: "Cihazlarım" ve detay; fiyat ve yönetim düğmesi yok | K2, K3 |
| E7 | İnternet kapalıyken liste, sonra "Tekrar dene" | AC-14 |
| E8 | 800 dp ve yatay ekran | K8 |
| E9 | `ADMIN`: emülatörün sanal kamerasına konan `A-0001` QR görselini okutma; kayıtlı olmayan kod | K9, AC-16 |
| E10 | `EMPLOYEE`: kendi cihazının ve başkasının cihazının kodunu elle yazma; kamera iznini reddetme | K9 |

**Dikkat:** Cihaz silinemediği için E2'deki test cihazı bulut veritabanında "Emekli" olarak **kalıcı** durur. Bu yüzden tek test
cihazı açılır; demo cihazların değeri değiştirilmez.

**Gerçek ortamda denenemeyebilecekler:** boş cihaz listesi, iki kişinin aynı anda işlem yapması (409) ve `EMPLOYEE`'nin
başkasının cihazını istemesi (ekran bu cihazlara götürmez). Bunlar otomatik testle denenir. Gerçek kâğıt etiket ve
loş ışık, gerçek telefon olmadan denenemez.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/asset.dart`, `models/asset_category.dart`, `models/department.dart`, `models/asset_event.dart`, `models/page_result.dart` | Yukarıdaki modeller |
| `models/enums.dart` | Yeni enum'lar ve Türkçe adları |
| `core/formatters.dart` | Tarih ve para biçimi |
| `core/permissions.dart` | Alt rotaların yetkisi; duruma göre seçilebilen durumlar |
| `core/app_router.dart` | `/assets/new`, `/assets/scan`, `/assets/:id`, `/assets/:id/edit` |
| `repositories/asset_repository.dart` | Cihaz uçları ve kategori listesi |
| `repositories/department_repository.dart` | Departman listesi |
| `providers/asset_list_provider.dart`, `asset_detail_provider.dart`, `asset_form_provider.dart` | Ekranların durumu |
| `providers/asset_scan_provider.dart` | Kodla arama ve okutma ekranının durumu |
| `screens/assets/` | Dört ekran ve `widgets/` altında parçaları |
| `widgets/status_chip.dart`, `widgets/confirm_dialog.dart` | Ortak durum etiketi ve onay diyaloğu |

- Yeni paketler `intl` ve `mobile_scanner` (gerekçeleri `03`'te).
- Kod beş parçada yazılır, her biri kendi testleri ve commit'iyle: (1) modeller, repository, biçimlendirme; (2) liste ve detay;
  (3) form ve durum değiştirme; (4) konum, yaşam döngüsü ve ana sayfa kartları; (5) QR / barkod okutma.
