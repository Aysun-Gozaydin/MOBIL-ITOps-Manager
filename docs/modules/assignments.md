# Modül: Zimmet İşlemleri

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-27 · **Adım:** 10 · **Gereksinimler:** FR-22 - FR-27, FR-12 ve FR-74'ün zimmet kısmı ·
**İsterler:** R03, R05, R06, R07, R08, R13, R14, R17, R27

API alanları ve kurallar `backend/` kaynak kodundan okundu (`AssignmentController`, `AssignmentDtos`, `AssignmentService`,
`AssignmentQueryRepository`, `EmployeeController`, `EmployeeRepository`, `AssetQueryRepository`, `SqlPaging`, `SecurityConfig`,
`DatabaseErrorMapper`, `database/01_schema.sql`, `03_views.sql`, `04_functions.sql`, `05_triggers.sql`), `PermissionMatrixIntegrationTest` ve
`AssignmentIntegrationTest` ile karşılaştırıldı. Sayılar 2026-12-27'de canlı sunucudan yalnızca okunarak alındı.

## Amaç ve kapsam

`ADMIN` ve `IT_STAFF` cihazı bir çalışana zimmetler, başka çalışana devreder veya iade alır. Cihazı alan kişi teslim aldığını onaylar.
Hangi cihazın ne zaman kimde olduğu geçmişten okunur. Ekranın adı `EMPLOYEE`'de "Zimmetlerim"dir.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-22 | Sayfalı zimmet listesi, arama, aktif / geçmiş filtresi | Z |
| FR-23 | `EMPLOYEE`: kendi aktif ve geçmiş zimmetleri; zimmet detayı | Z |
| FR-24 | Zimmetleme formu | Z |
| FR-25 | Teslim onayı | Z |
| FR-26 | İade; hasarlıysa açıklama, istenirse cihazı "Arızalı" yapma | Z |
| FR-27 | Devir | Z |
| FR-12 | Ana sayfadaki teslim onayı uyarısı ve yeni "Aktif zimmet" kartı gerçek listeyi açar | Z |
| FR-74 | "Zimmetle" hızlı işlemi | F |
| Bağlantı | Cihaz detayında "Zimmetle", "İade al" ve zimmet detayına geçiş (`design-system.md` P7) | F |
| FR-69 | Yardım'a zimmet soruları | F |

**İlerleyen isterler**

| İster | Bu adımın katkısı |
|---|---|
| R03 | Zimmet ekleme, okuma ve güncelleme (onay, iade, devir). Gerçek silme yoktur; o ister yorum ve bildirimle karşılanır |
| R05 | Üç yeni ekran (8, 9, 10): toplam 18 |
| R06 | Ana sayfa → liste → detay → form ve cihaz detayı ↔ zimmet detayı akışı |
| R07, R08 | Üç ekranın dört durumu; 360 dp, 800 dp, yatay, %130 yazı |
| R13, R14, R17 | Dört alt rota ve işlem düğmeleri merkezi yetki dosyasından |
| R27 | Çifte zimmetin mobilden denenip reddedildiğinin görülmesi (AC-08) |

R02, R09, R20 - R24 ve R29 - R33 her modülde olduğu gibi ilerler.

**Zimmet silme yoktur.** Backend'de ucu yoktur, veritabanı da reddeder. Karşılığı iadedir; iade edilen kayıt bir daha değişmez.

**Bu adımda yapılmayacaklar**

- Zimmet alanlarını düzenleme (veritabanı izin vermez), teslim tutanağı çıktısı, toplu zimmet, zimmetten vazgeçme.
- `ADMIN` ve `IT_STAFF` için "onay bekleyen" filtresi: backend'de parametresi yoktur ("Bilinen kısıtlar" 1).
- Bildirimler ekranı (Adım 11), çevrimdışı liste (FR-63, Adım 14a), genel arama (FR-71, Adım 13).
- Form taslağı: FR-64 cihaz, talep ve bakım formlarını kapsar, zimmeti kapsamaz.

## Veri modelleri

Zamanlar ISO-8601'dir. Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

**`Assignment`** (`models/assignment.dart`, backend `AssignmentItem`). Liste, detay ve bütün işlemler **aynı** nesneyi döner.

| Grup | Alanlar |
|---|---|
| Cihaz | `assignmentId`, `assetId`, `assetTag`, `categoryName`, `brand`, `model`, `assetStatus`, `serialNumber`? |
| Kişi | `employeeId`, `employeeName`, `departmentName`, `employeeTitle`? |
| Teslim | `assignedAt`, `assignedByName`, `deliveryCondition`, `notes`?, `acknowledgedAt`? |
| İade | `returnedAt`?, `returnedByName`?, `returnType`?, `returnCondition`?, `damageDescription`? |

`assetStatus` cihazın **bugünkü** durumudur, zimmetin durumu değildir: eski bir zimmette cihaz artık başkasında olabilir.

**`AssignmentState`** (mobil; backend'de böyle bir alan yoktur, tarihlerden çıkarılır)

| Durum | Koşul | Etiket |
|---|---|---|
| `pending` | `returnedAt` ve `acknowledgedAt` boş | Teslim bekliyor |
| `received` | `returnedAt` boş, `acknowledgedAt` dolu | Teslim alındı |
| `returned` | `returnedAt` dolu, `returnType = RETURN` | İade edildi |
| `transferred` | `returnedAt` dolu, `returnType = TRANSFER` | Devredildi |

İlk ikisi **aktif** zimmettir.

**`ReturnType`** (`enums.dart`, yeni): `RETURN`, `TRANSFER`. `PhysicalCondition` hazır: Yeni, İyi, Orta, Kötü, Hasarlı.

**`EmployeeOption`** (`models/employee.dart`, backend `EmployeeResponse`): `employeeId`, `firstName`, `lastName`, `departmentName`, `jobTitle`?.
Cevaptaki e-posta ve telefon bu ekranda gerekmez, okunmaz.

**`OrgSummary`**'ye iki sayı eklenir: `activeAssignments`, `pendingAcknowledgements`. Aynı cevapta zaten gelir, yeni istek yoktur.

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `assignments` | Okuma, ekleme, onay, iade |
| `assets`, `asset_categories` | Seçilecek cihaz; durum ve fiziksel durum trigger ile değişir |
| `employees`, `departments` | Zimmetlenecek kişi, veren ve iade alan |
| `notifications`, `audit_logs` | Backend yazar: yeni sahibine "Size cihaz zimmetlendi" bildirimi, işlem kaydı |

Liste `v_active_assignments` view'ını da kullanır.

## Ekranlar ve davranışları

Bileşenler `design-system.md`'dendir; modül rengi `AppModule.assignments` (koyu yeşil).

### Etiketler

| Durum | Ton | İkon |
|---|---|---|
| Teslim bekliyor | Turuncu | `assignment_late` |
| Teslim alındı | Yeşil | `check_circle` |
| İade edildi | Gri | `assignment_return` |
| Devredildi | Gri | `swap_horiz` |

`StatusChip.assignment` ile gösterilir. Dört ikon da fontta vardır, yeni ikon gerekmez.

### 8. Zimmet listesi (`/assignments`)

**Satır** (`AppListRow`): solda durum ikonlu zimmet kutusu (`ModuleBadge`, Hero), marka ve model (en çok iki satır), altında "{etiket} · {çalışan}" ve
"{tarih} tarihinde verildi"; geçmişte "{veriliş} - {iade}". Durum etiketi tablette sağda, telefonda altta: uzun etiket yanda model adını ve tarihi kesiyordu. `EMPLOYEE`'de çalışan adı yazılmaz.

Kutuda cihaz türünün ikonu **yoktur**: zimmet cevabında `specType` bulunmaz, kategori adından tür tahmin edilmez.

| Konu | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Kaynak | `GET /assignments`, 20'şer kayıt | `GET /assignments/my`, tek liste |
| İlk açılış | "Aktif" filtresi seçili (çip olarak görünür, kaldırılınca hepsi) | Filtresiz; aktifler üstte |
| Arama | Etiket, marka, model, çalışan adı; 400 ms gecikme. Seri no **aranmaz** | Yok |
| Filtre paneli (`showAppSheet`) | Durum: Aktif → `active=true`, Geçmiş → `active=false`. Kişi: Bana zimmetli → `employeeId={ben}` | Durum: Onay bekleyen, Aktif, Geçmiş. İstek göndermez, gelen liste süzülür |
| Sıra | Backend'in: en yeni veriliş üstte | Backend'in: önce aktifler, sonra en yeni |
| `ModuleFab` | "Zimmetle" | Yok |
| Üst yazı | "{n} zimmet" | Aynı |

| Durum | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Loading | `SkeletonList`; sonraki sayfada listenin altında gösterge | `SkeletonList` |
| Error | Çizim, mesaj, "Tekrar dene"; sonraki sayfa hatası listenin altında | Aynı |
| Empty | Filtresiz: "Henüz zimmet yok" ve "Zimmetle". Filtreli: "Aramanızla eşleşen zimmet yok" ve "Filtreleri temizle" ("Geri al" ile) | "Üzerinize zimmetli cihaz yok", "Size bir cihaz verildiğinde burada görünür." Filtreli: "Bu durumda zimmetiniz yok" ve "Filtreleri temizle" (arama olmadığı için) |
| Yenileme | Aşağı çekerek; hata olursa eski liste kalır | Aynı |

"Filtreleri temizle" ilk açılıştaki "Aktif" filtresini de kaldırır.

### 9. Zimmet detayı (`/assignments/:id`)

| Bölüm | İçerik | Kim görür? |
|---|---|---|
| Başlık (`GradientHeader`) | Durum ikonu, marka ve model, "{etiket} · {kategori}", durum etiketi | Hepsi |
| Cihaz | Etiket, kategori, seri no. "Cihaz detayını aç" | Hepsi. Bağlantı `EMPLOYEE`'de yalnızca **aktif** zimmette vardır: iade edilen cihaz ona 403 döner |
| Kişi | Avatar, ad, birim, unvan | Hepsi |
| Teslim | Veriliş zamanı, veren, teslim durumu, not, teslim onayı zamanı veya "Bekliyor" | Hepsi |
| İade | İade zamanı, alan, türü, durumu, hasar açıklaması. Yalnızca geçmiş zimmette | Hepsi |
| Zimmet akışı (`AppTimeline`) | "Zimmetlendi", "Teslim onaylandı", "İade alındı" / "Devredildi"; en yeni üstte. Bu kaydın tarihlerinden kurulur, istek yoktur | Hepsi |
| Cihazın zimmet geçmişi (`AppTimeline`) | `GET /assets/{id}/assignments`: cihazı bugüne kadar kullananlar, en yeni üstte; bakılan kayıt "Şu an baktığınız kayıt" diye işaretli. Kendi yükleme, hata ve "Tekrar dene" durumu vardır | `ADMIN`, `IT_STAFF` |

Onaylanmadan iade edilen kayıtta onay satırı "Onaylanmadı" yazar; akışta o adım görünmez.

**İşlem çubuğu** (`ActionBar`)

| Zimmet | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Teslim bekliyor, **bana** zimmetli | Birincil "Teslim aldım", ikincil "İşlemler" (İade al, Devret) | Birincil "Teslim aldım" |
| Aktif, diğer | Birincil "İade al", ikincil "Devret" | Çubuk yok |
| Aktif, cihaz "Bakımda" veya "Arızalı" | Birincil "İade al"; "Devret" yok, "Cihaz" bölümünde "Bakımdaki cihaz devredilemez" veya "Arızalı cihaz devredilemez" (iş kuralı 5) | Aynı kural: yalnızca onay |
| İade edildi, Devredildi | Düğme yok: "Kapanan zimmet değiştirilemez" | Çubuk yok |

**Teslim onayı:** `showConfirmDialog`: "Cihazı teslim aldınız mı?", "{marka model} ({etiket}) cihazını aldığınızı onaylıyorsunuz. Onay geri alınamaz.",
"Vazgeç" / "Teslim aldım". Bu sorudan önce istek gitmez (test: T10). Sonuç: `showSuccessMessage` "Teslim onaylandı".

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonDetail`; ikon kutusu listeden Hero ile gelir |
| Error | Mesaj ve "Tekrar dene". 403 ve 404'te "Geri dön" |
| Empty | Kayıt ya vardır ya 404'tür; boş alanın satırı yazılmaz |

### 10. Zimmet formu (`/assignments/new`, `/assignments/:id/return`, `/assignments/:id/transfer`)

Tek ekran, üç kip (`05`). Kayıt gerektiren iki kipte üstte cihaz ve şimdiki sahibi salt okunur görünür.

| Alan | Zimmetle | İade al | Devret |
|---|---|---|---|
| Cihaz | Panelden seçilir. `?assetId=` ile gelirse seçilidir | Salt okunur | Salt okunur |
| Çalışan | Panelden seçilir | Salt okunur | Yeni çalışan, panelden |
| Fiziksel durum | Cihazın bugünkü durumu hazır seçili | **Boş gelir**, seçilmesi zorunlu | **Boş gelir**, seçilmesi zorunlu |
| Hasar açıklaması | Yok | Yalnızca "Hasarlı" seçilince görünür, zorunlu | Aynı |
| Cihazı "Arızalı" yap | Yok | Anahtar, kapalı gelir. Cihaz "Zimmetli" değilse görünmez (iş kuralı 6) | Yok |
| Not | İsteğe bağlı | Yok (backend'de alanı yok) | Yok |
| Uyarı | "Çalışana bildirim gider ve teslim onayı beklenir." | "İade edilen kayıt bir daha değiştirilemez." | "Eski zimmet kapanır, yeni sahibinden teslim onayı beklenir." |
| Düğme | "Zimmetle" | "İade al" | "Devret" |

Uyarı ve adı açık düğme onay yerine geçer; üstüne ikinci bir onay kutusu açılmaz (taleplerle aynı).

**Cihaz paneli:** `GET /assets?status=AVAILABLE&size=100&q=` (panelde sonraki sayfa yoktur, pasif satırlar ilk 20'yi doldurmasın); arama kutusu, iskelet, hata ve "Tekrar dene". Ortak kullanımdaki cihaz listede **pasif**
görünür: "Ortak kullanımda, zimmetlenemez". Boşsa "Müsait cihaz yok" veya "Aramanızla eşleşen müsait cihaz yok".

**Çalışan paneli:** `GET /employees?active=true` bir kez istenir; arama telefonda yapılır (ad, birim, unvan; Türkçe harf ve büyük-küçük harf farkı
gözetilmez). Satırda avatar, ad, "{birim} · {unvan}". Devirde şimdiki sahibi pasiftir: "Cihaz zaten bu çalışanda".

**Kaydedince**

| Kip | Sonuç |
|---|---|
| Zimmetle | Formun yerine yeni zimmetin detayı açılır: "Zimmet oluşturuldu: {etiket}" |
| İade al | Form kapanır, detay güncel kaydı gösterir: "İade alındı. Cihaz: {cevaptaki cihaz durumu}" |
| Devret | Form kapanır, eski detayın yerine **yeni** zimmetin detayı açılır: "Cihaz devredildi" |

| Durum | Görünüm |
|---|---|
| Loading | "Zimmetle" hemen açılır. İade ve devirde kayıt yüklenene kadar `SkeletonDetail`. Gönderirken yalnızca düğme kilitli |
| Error | Alan hatası alanın altında; diğerleri "Hata yönetimi"nde. Girilenler korunur |
| Empty | Yalnızca panellerde (yukarıda) |

Kayıt zaten kapanmışsa iade ve devir formu açılmaz: "Bu zimmet zaten kapanmış" ve "Geri dön". Değişiklik varken geri basılırsa "Değişiklikler
kaybolacak" onayı istenir.

### Diğer ekranlardaki bağlantılar

| Yer | Ne değişir? |
|---|---|
| Ana sayfa, `EMPLOYEE` | "{n} cihaz teslim onayınızı bekliyor" → `/assignments?filter=pending`. "Cihazlarım" kartı aynı kalır (`/assets`) |
| Ana sayfa, `ADMIN`, `IT_STAFF` | "Cihazlar"dan sonra yeni "Zimmet" bölümü: "Aktif zimmet" kartı (`activeAssignments`); açıklaması "Bakımdaki cihazlar dahil" ("Zimmetli" kartıyla farkı), onay bekleyen varsa altında "{n} teslim onayı bekliyor". Dokununca aktif liste. "Tümünü gör ›" filtresiz liste |
| Ana sayfa, "Zimmetli" kartı | **Değişmez**, cihaz listesini açar (iş kuralı 9) |
| Ana sayfa, "Müsait" kartı | Açıklaması "Zimmete hazır" yerine "Boştaki ve ortak cihazlar": 60 müsait cihazın 25'i ortak kullanımda |
| Hızlı işlemler | "Zimmetle" (`assignmentCreate`) → `/assignments/new` |
| Cihaz detayı, "Zimmet" bölümü | Aktif zimmet varsa "Zimmet detayını aç" (üç rol) |
| Cihaz detayı, çubuk (`ADMIN`, `IT_STAFF`) | Aşağıdaki tablo |

| Cihaz | Birincil | İkincil |
|---|---|---|
| Müsait, kişisel | "Zimmetle" (cihaz seçili) | "İşlemler": Düzenle, Durumu değiştir |
| Müsait, ortak kullanımda | "Durumu değiştir" (bugünkü gibi) | "Düzenle" |
| Zimmetli | "İade al" | "Düzenle". Durum kilidinin nedeni "Zimmet" bölümünde yazar |
| Arızalı, Bakımda, Emekli | Bugünkü gibi | "Düzenle" |

`EMPLOYEE`'nin cihaz detayındaki "Sorun bildir" çubuğu değişmez.

### Yerleşim

| Ekran | 600 dp altı | 600 dp ve üstü |
|---|---|---|
| Liste | Tek sütun, tam ekran | Tek sütun, en fazla 720 dp |
| Detay | Bölümler alt alta: cihaz, kişi, teslim, iade, akış, geçmiş | İki sütun: solda cihaz, kişi, teslim, iade; sağda akış, geçmiş |
| Form ve paneller | Tam genişlik | En fazla 560 dp, ortada |

360 dp'de, yatayda ve %130 yazıda taşma olmaz. Klavye açılınca hasar açıklaması ve not alanı görünür kalır.

## İş kuralları

1. **Akış** (veritabanı uygular; `ADMIN` ve `IT_STAFF` aynıdır):

   | İşlem | Zimmet | Cihazın durumu | Cihazın fiziksel durumu |
   |---|---|---|---|
   | Zimmetle | Yeni kayıt, "Teslim bekliyor" | Müsait → Zimmetli | Teslim durumu olur |
   | Teslim onayı | "Teslim alındı" | Değişmez | Değişmez |
   | İade al | "İade edildi" | Zimmetli → Müsait; Bakımda ve Arızalı aynen kalır | İade durumu olur |
   | İade al + "Arızalı" yap | "İade edildi" | Zimmetli → Müsait → Arızalı | İade durumu olur |
   | Devret | Eski "Devredildi", yeni "Teslim bekliyor" | Zimmetli kalır | Devir durumu olur |

2. Yalnızca **Müsait** ve **ortak kullanımda olmayan** (`departmentId` boş) cihaz, yalnızca **aktif** çalışana zimmetlenir. Bir cihazın aynı anda
   tek aktif zimmeti olur.
3. **Teslimi yalnızca cihazı alan kişi onaylar.** `ADMIN` başkasının yerine onaylayamaz (403). `ADMIN` ve `IT_STAFF` kendilerine zimmetli
   cihazı onaylar. Karşılaştırma `employeeId` ile yapılır. Onay beklemek iade ve deviri engellemez. İkinci onay isteği hata vermez, aynı kaydı döner.
4. Hasarlı iade cihazı kendiliğinden "Arızalı" yapmaz, cihaz "Müsait" olur. "Arızalı" yapmak yetkilinin ayrı seçimidir.
5. **Devir yalnızca cihaz "Zimmetli" iken olur.** Bakımdaki cihazın da sahibi olabilir (canlıda 65 aktif zimmetin 3'ü); devir istenirse backend
   409 döner. Düğme bu yüzden gösterilmez. İade her durumda alınabilir.
6. "Arızalı yap" yalnızca iadeden sonra cihaz Müsait olduysa uygulanır; bakımdaki cihazda backend bunu **sessizce atlar**. Anahtar bu yüzden
   yalnızca "Zimmetli" cihazda görünür, sonuç mesajı da isteğe göre değil cevaptaki `assetStatus`'a göre yazılır.
7. Fiziksel durum her istekte gönderilir. Gönderilmezse backend "İyi" yazar ve hasar kaydı kaybolur.
8. "Hasarlı" seçiminden vazgeçilirse yazılmış açıklama gönderilmez.
9. **İki sayı aynı değildir:** "Zimmetli" kartı durumu Zimmetli olan cihazları (62), "Aktif zimmet" kartı açık zimmetleri (65) sayar; fark sahibi olan
   bakımdaki cihazlardır. Her kart kendi saydığı listeyi açar, sayı ile listenin toplamı aynı çıkar.
10. "Geri al" yoktur: iade ve onay geri alınamaz, zimmet yeni sahibine bildirim gönderir.
11. Her işlem güncel kaydı döner, ekranda o gösterilir. `AssignmentRepository.changes` zimmet listesini, cihaz listesini, açık cihaz detayını ve
    ana sayfayı yeniler; zimmet, cihazın da durumunu değiştirdiği için cihaz ekranları da bunu dinler.
12. Notun ve açıklamanın başındaki ve sonundaki boşluk atılır; boş not `null` gider.

**Bilinen kısıtlar**

Backend'de bulunan uyumsuzluklar (backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Onay bekleyen sayısı var (`pendingAcknowledgements`) ama listede süzen parametre yok | Yönetim tarafında filtre sunulmaz; sayı kartın açıklamasında, durum satırın etiketinde görünür |
| 2 | Bakımdaki cihaz devredilemez, mesajı da yanıltıcıdır ("yalnızca AVAILABLE...") | "Devret" gösterilmez, nedeni yazılır (iş kuralı 5) |
| 3 | `markFaulty` bakımdaki cihazda sessizce atlanır | Anahtar gizlenir, sonuç cevaptan okunur (iş kuralı 6) |
| 4 | Müsait cihaz listesi ortak kullanımdakileri de içerir, süzen parametre yok | Panelde pasif gösterilir |
| 5 | İki hata mesajında ham durum adı var ("AVAILABLE", "DAMAGED") | Mobil kendi cümlesini yazar ("Sunucudan gelen hatalar") |
| 6 | Zimmet cevabında cihaz türü (`specType`) yok | Satırda zimmet durumunun ikonu |
| 7 | Zimmet bildirimi cihaz numarasını taşır, zimmet numarasını taşımaz | Adım 11: bildirim cihaz detayını açar, oradan zimmet detayına geçilir |
| 8 | Eski sahibine iade veya devir bildirimi gitmez | Kendi listesinde görür; ekran bildirim gittiğini söylemez |

Diğerleri:

- Hesabı olmayan veya kapalı çalışana da zimmet yapılabilir (canlıda 55 aktif çalışanın 2'si); o kişi teslimi onaylayamaz, kayıt "Teslim bekliyor"
  kalır. Çalışan listesi hesabın olup olmadığını söylemez.
- `EMPLOYEE` zimmeti reddedemez; yanlışlık varsa talep açar.

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/assignments` | `page`, `size`, `q`, `active`, `employeeId` | 200, `PageResponse` | 401, 403 |
| `GET /api/v1/assignments/my` | yok | 200, liste | 401 |
| `GET /api/v1/assignments/{id}` | yok | 200, zimmet | 401, 403 (başkasının), 404 |
| `POST /api/v1/assignments` | `assetId`, `employeeId`, `deliveryCondition`, `notes` | 201, zimmet | 400, 401, 403, 404, 409 |
| `POST /api/v1/assignments/{id}/acknowledge` | gövde yok | 200, zimmet | 401, 403, 404, 409 |
| `POST /api/v1/assignments/{id}/return` | `returnCondition`, `damageDescription`, `markFaulty` | 200, zimmet | 400, 401, 403, 404, 409 |
| `POST /api/v1/assignments/{id}/transfer` | `newEmployeeId`, `condition`, `damageDescription` | 201, **yeni** zimmet | 400, 401, 403, 404, 409 |
| `GET /api/v1/assets/{id}/assignments` | yok | 200, liste | 401, 403, 404 |
| `GET /api/v1/employees?active=true` | | 200, liste (sayfasız; soyadı, ad sırası) | 401, 403 |
| `GET /api/v1/assets?status=AVAILABLE&q=`, `GET /api/v1/assets/{id}` | Cihaz seçimi | 200 | `assets.md` |

- `size` varsayılan 20, en fazla 100. Kullanılmayanlar: `assetId` ve `sort` parametreleri, `GET /employees/{id}/assignments`.
- Durum alanının adı üç uçta farklıdır: `deliveryCondition`, `returnCondition`, `condition`.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Bütün zimmetler | `assignmentListAll` | ✔ | ✔ | ✖ 403 |
| **R** Kendi zimmetleri | `assignmentListOwn` | ✔ | ✔ | ✔ |
| **R** Zimmet detayı | `assignmentView` | ✔ | ✔ | Kendi; başkasınınki 403 |
| **R** Cihazın zimmet geçmişi | `assignmentListAll` | ✔ | ✔ | ✖ 403 |
| **R** Çalışan seçimi | `assignmentCreate` | ✔ | ✔ | ✖ 403 |
| **C** Zimmetle | `assignmentCreate` | ✔ | ✔ | ✖ 403 |
| **U** Teslimi onayla | `assignmentAcknowledge` | Yalnızca kendi | Yalnızca kendi | Yalnızca kendi |
| **U** İade al | `assignmentReturn` | ✔ | ✔ | ✖ 403 |
| **U** Devret | `assignmentTransfer` | ✔ | ✔ | ✖ 403 |
| **D** Zimmet silme | yok | ✖ | ✖ | ✖ |

İşlemlerin hepsi `permissions.dart`'ta hazırdır. Eklenecek yardımcılar: `canAcknowledge(user, assignment)`, `canReturn(role, assignment)`,
`canTransfer(role, assignment)`, `canAssignAsset(role, status, departmentId)`. Yetki üç yerde uygulanır:

1. **Ekran:** düğme, filtre ve bölümler bu yardımcılarla gösterilir. `EMPLOYEE`'de bütün zimmetler, cihaz geçmişi ve çalışan uçları **hiç çağrılmaz**.
2. **Rota:** `/assignments/new` `assignmentCreate`, `/:id` `assignmentView`, `/:id/return` `assignmentReturn`, `/:id/transfer` `assignmentTransfer` ister (R13).
3. **Backend:** `SecurityConfig` rolü, `AssignmentService` "kendi" kuralını uygular.

**Backend testleri:** yedi zimmet satırı `PermissionMatrixIntegrationTest`'te üç rolle, "kendi" kuralları `AssignmentIntegrationTest`'te deneniyor.
`GET /assets/{id}/assignments` için `EMPLOYEE` reddini deneyen backend testi **yoktur**; canlıda 403 döndüğü görüldü (2026-12-27). Satır, Adım 13'te
`PermissionMatrixIntegrationTest`'e eklendi (2026-12-28).

## Hata yönetimi ve validasyon

**Form kuralları** (hata alanın altında, NFR-03)

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Cihaz `assetId` | ✔ | Müsait ve kişisel | "Cihaz zorunludur" |
| Çalışan `employeeId` | ✔ | Aktif | "Çalışan zorunludur" |
| Yeni çalışan `newEmployeeId` | ✔ | Aktif, şimdiki sahibi değil | "Yeni çalışan zorunludur" |
| Teslim durumu `deliveryCondition` | Hazır seçili | Listeden | Yok |
| İade durumu `returnCondition` | ✔ | Listeden | "İade fiziksel durumu zorunludur" |
| Devir durumu `condition` | ✔ (mobil kuralı, iş kuralı 7) | Listeden | "Fiziksel durum zorunludur" |
| Hasar açıklaması `damageDescription` | "Hasarlı" ise ✔ | Boş olamaz, en fazla 500 | "Hasar açıklaması zorunludur" / "Hasar açıklaması en fazla 500 karakter" |
| Not `notes` | | En fazla 255 | "Not en fazla 255 karakter" |

**Sunucudan gelen hatalar**

| Kod | Ne zaman? | Kullanıcının gördüğü mesaj | Gösterim |
|---|---|---|---|
| 400, `fieldErrors` dolu | Alan kuralı | Backend'in alan mesajı | Alanın altında |
| 400, devir | Aynı çalışan | "Cihaz zaten bu çalışanda" | SnackBar |
| 401 | Oturum bitti | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| 403, detay | Başkasının zimmeti | "Bu işlem için yetkiniz yok." | Hata görünümü, "Geri dön" |
| 404 | Zimmet, cihaz veya çalışan yok | "Kayıt bulunamadı veya kaldırılmış." | Detayda hata görünümü; formda SnackBar |
| 409, zimmetle veya devret | Cihaz artık müsait değil (AC-08) | "Bu cihaz artık zimmetlenemez; durumu değişmiş. Listeden yeniden seçin." Mobilin cümlesi; devirde "Bu cihaz şu anda devredilemez; durumu değişmiş." | Diyalog. Zimmetlemede cihaz seçimi temizlenir, diğer alanlar kalır |
| 409, zimmetle | Çifte zimmet, ortak cihaz, pasif çalışan | Backend mesajı ("Bu cihazın zaten aktif bir zimmeti var (çift zimmet engellendi)", "Ortak kullanım (departmana ait) cihaz kişiye zimmetlenemez", "Pasif çalışana zimmet yapılamaz") | Diyalog; girilenler kalır |
| 409, iade | Zaten kapanmış | "Bu zimmet zaten iade edilmiş veya bulunamadı" | Diyalog; form kapanır, detay yenilenir |
| 409, devir | Zaten kapanmış | "Bu zimmet zaten iade edilmiş; devredilemez" | Aynı |
| 409, onay | Bu sırada iade alınmış | "İade edilmiş zimmet onaylanamaz" | Diyalog; detay yenilenir |
| Ağ hatası | | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." | Ekranda "Tekrar dene"; formda SnackBar |
| 5xx | | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." | Aynı |

Ham durum adı içeren mesaj (`AVAILABLE`) metninden tanınır ve mobilin cümlesiyle değiştirilir; tanınmayan 409 mesajı olduğu gibi gösterilir.

**Cevabı gelmeyen istek.** Talepten farklı olarak çift kayıt oluşmaz: ikinci zimmet, iade veya devir isteği 409, ikinci onay 200 döner. Yine de ilk istek
kaydedilmiş olabileceği için formda ağ hatasına "İşlem kaydedilmiş olabilir; yeniden denemeden önce zimmet listesini kontrol edin." eklenir.

## Diğer modüllerle ilişkiler

- **Ana sayfa (Adım 7, 8.5):** uyarı, yeni kart ve hızlı işlem bağlanır. `ComingSoonScreen` bu bölümden kalkar. Sayılar, zimmet değişip ana sayfaya
  dönülünce yenilenir (`dashboard.md` "Kendiliğinden yenileme").
- **Cihazlar (Adım 8):** detay çubuğu ve "Zimmet" bölümü değişir; cihazın yaşam döngüsü zimmet olaylarını zaten gösterir. Cihaz seçme paneli talep
  modülünden ortak `widgets/` altına taşınır.
- **Tasarım sistemi:** `StatusChip.assignment` ve kartın son satırındaki işlem için `CardAction` eklenir; cihaz detayı da onu kullanır.
- **Yardım (FR-69):** dört soru: "Teslim onayı ne işe yarar?" (hepsi), "Bana ait olmayan bir cihaz üzerimde görünüyor, ne yapmalıyım?" (`EMPLOYEE`),
  "Bir cihazı neden zimmetleyemiyorum?" ve "Bakımdaki cihazı neden devredemiyorum?" (`ADMIN`, `IT_STAFF`).
- **Bildirimler (Adım 11):** "Size cihaz zimmetlendi" bildirimi cihaz detayını açar (kısıt 7).
- **Bakım (Adım 12):** sahibi olan cihaz bakıma alınabilir; zimmet açık kalır, bakım bitince cihaz "Zimmetli"ye döner. `MOB-TEST-002` orada kullanılır.
- **Kullanıcılar (Adım 13):** hesabı kapatmak zimmeti etkilemez; backend yalnızca çalışan kaydının pasife alınmasını engeller. **Genel arama (Adım 13)** ve **çevrimdışı liste (Adım 14a)** bu listeyi kullanır.

## Test senaryoları

**Kabul kriterleri** (`02`'den AC-08 ve AC-09 burada denenir)

| No | Kriter | Gereksinim |
|---|---|---|
| K1 | `ADMIN` ve `IT_STAFF` zimmetleri sayfa sayfa görür; "Aktif" ile açılır; arama ve filtreler birlikte çalışır | FR-22 |
| K2 | `EMPLOYEE` yalnızca kendi aktif ve geçmiş zimmetlerini görür; yönetim düğmeleri yoktur, yönetim uçları çağrılmaz | FR-23, R14 |
| K3 | Detay teslim ve iade bilgisini, akışı ve (yetkili rolde) cihazın zimmet geçmişini gösterir | FR-23 |
| K4 | Müsait cihaz aktif çalışana zimmetlenir, cihaz "Zimmetli" olur; ortak cihaz ve pasif çalışan seçilemez | FR-24 |
| K5 | Zimmetli cihazın ikinci zimmeti reddedilir, anlaşılır mesaj çıkar, diğer girilenler kalır | FR-24, AC-08, R27 |
| K6 | Teslimi yalnızca cihazı alan kişi, onay sorusundan sonra onaylar | FR-25, NFR-08 |
| K7 | İade durumu seçilmeden, hasarlıda açıklama yazılmadan istek gitmez; iadeden sonra cihaz "Müsait" olur ve geçmişte görünür | FR-26, AC-09 |
| K8 | "Arızalı yap" yalnızca "Zimmetli" cihazda sunulur; mesaj cihazın gerçek durumunu yazar | FR-26 |
| K9 | Devir tek istektir: eski kayıt "Devredildi", yenisi "Teslim bekliyor"; bakımdaki cihazda sunulmaz | FR-27, R27 |
| K10 | Kartların sayısı açtığı listenin toplamıyla aynıdır; uyarı onay bekleyenleri açar ve onaydan sonra kendiliğinden kalkar | FR-12, FR-25 |
| K11 | "Zimmetle" hızlı işlemi ve cihaz detayının çubuğu rol ve durum tablosuyla aynıdır | FR-74, R14 |
| K12 | Dört ekran durumu; 360, 800 dp, yatay ve %130 yazıda taşma yok | NFR-01, NFR-05, NFR-10 |
| K13 | Ağ hatasında girilenler kaybolmaz, "kaydedilmiş olabilir" uyarısı çıkar; ham durum adı hiçbir mesajda görünmez | NFR-04 |

**Otomatik testler** (sahte HTTP cevabı; yalnızca `test/` altında)

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T01 | Birim | Modeller: aktif, onaylı, iade, devir; eksik zorunlu alan; bilinmeyen enum; `AssignmentState`'in dört değeri; `OrgSummary`'nin iki yeni sayısı | K3 |
| T02 | Birim | Repository: dokuz ucun yolu, metodu, parametresi ve gövdesi; üç farklı durum alanı adı; boş not `null`; "Hasarlı" değilse açıklama gitmez | K1, K4, K7, K9 |
| T03 | Birim | Kurallar: onay (sahibi, başkası, `ADMIN` başkasınınki, onaylı, kapalı), iade, devir (beş cihaz durumu), zimmetlenebilir cihaz (durum × ortak) × 3 rol | K2, K4, K6, K8, K9 |
| T04 | Birim | Liste: aktif, geçmiş, "bana zimmetli", sonraki sayfa; `EMPLOYEE`'de telefonda süzme | K1, K2 |
| T05 | Birim | Rota: beş adres × 3 rol; "new" numara sanılmaz; `?filter=pending` | K2, K10 |
| T06 | Ekran | Liste: dört durum, satır içeriği, dört etiket, "Aktif" ile açılış, çipler, temizleme ve "Geri al" | K1, K12 |
| T07 | Ekran | "Zimmetlerim": arama ve FAB yok; bütün zimmetler, geçmiş ve çalışan uçları çağrılmaz | K2 |
| T08 | Ekran | Detay: dört durum × üç rol; 403, 404; iade edilmiş cihazda bağlantının rolü; geçmişin kendi hata durumu | K3 |
| T09 | Ekran | İşlem çubuğu tablosu; bakımdaki cihazda "Devret" yok, nedeni yazılı | K6, K8, K9 |
| T10 | Ekran | Onay: "Vazgeç" istek göndermez; başarı; 409'da yenileme; çift dokunma | K6 |
| T11 | Ekran | Zimmetle: alan hataları, ortak cihaz pasif, hazır fiziksel durum, `assetId` ile açılış, çalışan araması ("ISIK" → "Işık"), başarı | K4 |
| T12 | Ekran | Zimmetle 409: ham adlı mesaj çevrilir, cihaz seçimi temizlenir, çalışan ve not kalır; diğer 409'lar olduğu gibi | K5, K13 |
| T13 | Ekran | İade: durum boş gelir, hasarlıda açıklama, vazgeçince açıklama gitmez, "Arızalı yap" ve cevaptaki durumla mesaj, 409 | K7, K8 |
| T14 | Ekran | Devir: şimdiki sahibi pasif, tek istek, yeni kaydın detayı, geri dönünce eski detay yok | K9 |
| T15 | Ekran | Ana sayfa: uyarı, "Aktif zimmet" kartı, "Zimmetli" kartının değişmediği, "Tümünü gör ›", hızlı işlem × 3 rol; onaydan sonra uyarının kalkması | K10, K11 |
| T16 | Ekran | Cihaz detayı: çubuk tablosu, "Zimmet detayını aç"; zimmet değişince cihaz detayının ve listesinin yenilenmesi | K11 |
| T17 | Ekran | 360, 640 × 360 ve 800 dp, %130 yazı; klavye açıkken metin alanları; ekran okuyucu etiketleri; ağ hatası uyarısı; kaydetmeden çıkma | K12, K13 |
| T18 | Ekran | Yardım: yeni soruların rolleri | FR-69 |
| G9, G10 | Golden | Zimmet listesi ve zimmet detayı; telefon ve tablet, açık ve koyu (8 görüntü) | K12 |

**Emülatörde, bulut backend'iyle** (profile sürümü; girişleri yapay zekâ yapar, parola `~/.itops-env`'den değişken olarak okunur)

| No | Senaryo | Kriter |
|---|---|---|
| E0 | Başlangıç kaydı: `MOB-TEST-002` Müsait, fiziksel durumu "İyi", zimmet geçmişi boş (2026-12-27'de böyleydi). Farklıysa **DUR** | |
| E1 | `IT_STAFF`: ana sayfadan "Zimmetle" → `MOB-TEST-002`, demo `EMPLOYEE` hesabı, "İyi". Cihaz "Zimmetli"; ana sayfaya dönünce sayılar kendiliğinden değişir | K4, K10, K11 |
| E2 | `EMPLOYEE`: uyarı kartı → onay bekleyen → detay → "Vazgeç", sonra "Teslim aldım"; ana sayfada uyarı kalkar; iade ve devir düğmesi olmadığını görme | K2, K6, K10 |
| E3 | `IT_STAFF`: onayı görme; demo `ADMIN` hesabına devretme; geçmişte iki kayıt | K3, K9 |
| E4 | `ADMIN`: kendi teslimini onaylama; "Hasarlı" seçip açıklamasız iadeyi deneme (istek gitmez); "İyi" ile iade. Cihaz "Müsait" | K6, K7 |
| E5 | AC-08: `IT_STAFF` formda `MOB-TEST-002`'yi seçmişken aynı cihaz betikle, aynı API üzerinden kendisine zimmetlenir; formdaki "Zimmetle" reddedilir. Reddedilen istek kayıt **bırakmaz**: cihazın zimmet geçmişi denemeden önce ve sonra sayılır, yalnızca betiğin kaydı eklenmiş olmalıdır. Fazlası varsa **DUR** ve sor. Ardından uygulamadan "İyi" ile iade | K5 |
| E6 | "Aktif zimmet", "Zimmetli" ve "Müsait" kartlarının sayısını açılan listenin toplamıyla karşılaştırma | K10 |
| E7 | İnternet kapalıyken liste, form gönderme ve onay; sonra "Tekrar dene". Gönderim cihaz müsaitken ve internet kapalıyken yapılır, kayıt oluşmaz | K12, K13 |
| E8 | Koyu tema, 800 dp, yatay; "animasyonları kaldır" açıkken bir tur | K12 |
| E9 | Bitiş kontrolü: cihaz **Müsait**, fiziksel durumu "İyi", aktif zimmeti yok | |

**Test cihazı ve kalıcı kayıtlar.** Zimmet silinemez. Denemede **yalnızca `MOB-TEST-002`** kullanılır; başka cihaz zimmetlenmez, iade alınmaz, devredilmez ve
başka zimmet onaylanmaz. Üç kayıt kalıcı oluşur: E1'deki zimmet, E3'teki devir ve E5'te betiğin yaptığı **ilk** zimmet. E5'te reddedilen ikinci istek kayıt oluşturmaz; dördüncü kayıt
görülürse deneme durur ve kullanıcıya sorulur. Kişiler yalnızca üç demo hesabıdır. Yan etkileri de kalıcıdır: üç bildirim, denetim satırları ve
cihazın yaşam döngüsü olayları.

**Cihaz denemenin sonunda "Müsait" kalır**, çünkü Adım 12'de bakım denemesinde kullanılacak. Deneme yarıda kesilirse önce açık zimmet iade alınır.
"Hasarlı" iade ve "Arızalı yap" canlıda **tamamlanmaz**: cihazın fiziksel durumunu veya durumunu değiştirirler; otomatik testle denenirler.

**Gerçek ortamda denenemeyecekler:** hiç zimmet olmaması, başkasının zimmetini isteme (ekran götürmez), bakımdaki cihazın iadesi, gerçek telefon.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/assignment.dart`, `models/employee.dart`, `models/enums.dart` | Yukarıdaki modeller |
| `models/dashboard_summary.dart` | İki yeni sayı |
| `core/permissions.dart` | Alt rotaların yetkisi, dört yardımcı |
| `core/app_router.dart`, `core/app_menu.dart` | Dört alt rota; listesi yapılmış bölüm |
| `core/text_search.dart` | Türkçe harf farkını kaldıran arama; Yardım'daki kod buraya taşınır |
| `repositories/assignment_repository.dart` | Sekiz zimmet ucu; `changes` |
| `repositories/employee_repository.dart` | Aktif çalışan listesi |
| `providers/assignment_list_provider.dart`, `assignment_detail_provider.dart` | Ekranların durumu; liste `PagedListProvider`'dan türer |
| `screens/assignments/` | Üç ekran ve `widgets/` altında parçaları |
| `widgets/asset_picker_sheet.dart` | Talep modülünden taşınır; "müsait" kipi ve pasif satır eklenir |
| `widgets/status_chip.dart` | `StatusChip.assignment` |

- Yeni paket ve yeni ikon eklenmez.
- Zimmet durumu yalnızca `AssignmentState` üzerinden okunur; ekranda `returnedAt == null` yazılmaz.
- Cihaz listesi, cihaz detayı ve yaşam döngüsü, cihaz ve zimmet değişikliklerini birleştirilmiş tek bildirimden dinler (`Listenable.merge`).
