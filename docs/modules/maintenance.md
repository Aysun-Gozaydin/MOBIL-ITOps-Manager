# Modül: Bakım ve Arıza

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 12 · **Gereksinimler:** FR-37 - FR-40, FR-45 (bakım kısmı), FR-12, FR-69, FR-74 · **İsterler:** R03, R05, R06, R07, R08, R09, R13, R14, R17, R27, R28

Aynı adımın raporlar kısmı: `reporting.md`. Arıza kaydı (FR-65, FR-66) bu adımda yoktur; zaman kalırsa Adım 14b'de bu dosyaya eklenir.

API alanları ve kurallar `backend/` kaynak kodundan okundu (`MaintenanceController`, `MaintenanceDtos`, `MaintenanceService`, `MaintenanceQueryRepository`,
`SqlPaging`, `DatabaseErrorMapper`, `database/01_schema.sql`, `02_indexes.sql`, `03_views.sql`, `05_triggers.sql`), `PermissionMatrixIntegrationTest` ve
`MaintenanceIntegrationTest` ile karşılaştırıldı. Sayılar 2026-12-28'de canlı sunucudan yalnızca okunarak alındı.

## Amaç ve kapsam

BT ekibi hangi cihazın bakımının geciktiğini ve yaklaştığını görür, bakım planlar, işi başlatıp bitirir, maliyetini ve değişen parçayı yazar.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-37 | Sayfalı liste; geciken, yaklaşan ve tamamlanan süzgeçleri; "Gecikti" etiketi | Z |
| FR-38 | Önleyici veya düzeltici bakım planlama formu | Z |
| FR-39 | Durum akışı; cihaz durumunun kendiliğinden değişmesi | Z |
| FR-40 | Maliyet, parça, açıklama; kapanan kaydın kilitlenmesi | Z |
| FR-45 | Bakım bildiriminin bakım detayını açması | Z |
| FR-12 | Ana sayfadaki iki bakım kartının ve "Tümünü gör"ün listeye bağlanması | Z |
| FR-74, FR-69 | "Bakım planla" hızlı işlemi; Yardım soruları | F |

**İlerleyen isterler** (adımın tamamı, `reporting.md` dahil)

| İster | Bu adımın katkısı |
|---|---|
| R03 | Bakımda oluşturma, okuma, güncelleme (silme bilerek yok) |
| R05, R28 | Üç yeni ekran (14, 15, 17): toplam 24; duyurudaki "rapor" ekran türü |
| R06 | Ana sayfa, bildirim ve cihaz → bakım detayı → cihaz → geri |
| R07, R08 | Dört ekran durumu; 360 dp, 800 dp, yatay, %130 yazı, iki tema |
| R09 | Listeler ve grafikler yalnızca backend verisiyle |
| R13, R14, R17 | Rotalar ve işlemler merkezi yetki dosyasından; maliyet raporu yalnızca `ADMIN` |
| R27 | Cihaz durumunun bakımla uyumlu kalması (AC-12), kapanan kaydın değişmemesi |

R02, R20 - R24 ve R29 - R33 her modülde olduğu gibi ilerler.

**Bu adımda yapılmayacaklar**

- Arıza ve garanti servisi ekranları (`/faults`, `/warranty-services`). Bağlı arıza varsa detayda yalnızca numarası yazar.
- Bakım silme: ucu yoktur, veritabanı da reddeder. Yanlış plan "İptal et" ile kapatılır.
- Form taslağı (FR-64) ve genel arama (FR-71): Adım 14a ve 13.
- Hatırlatma üretme. Bulutta üretilmemesi bilinen kısıttır (`notifications.md`), karar Adım 14b'dedir.

## Veri modelleri

Zorunlu alan eksikse hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

**`MaintenanceItem`** (`models/maintenance.dart`)

| Grup | Alanlar |
|---|---|
| Kimlik | `maintenanceId`, `maintenanceType`, `status`, `overdue` |
| Cihaz | `assetId`, `assetTag`, `assetModel` |
| Tarih | `scheduledDate`, `startedDate`?, `completedDate`? (saatsiz tarih, `yyyy-MM-dd`) |
| Sorumlu | `assignedToId`?, `assigneeName`? |
| Yapılan iş | `cost`?, `coveredByWarranty`, `serviceProvider`?, `description`?, `partsReplaced`? |
| Bağlantı | `ticketId`?, `faultId`? |

`updatedAt` ekranda kullanılmadığı için modele alınmaz.

**`MaintenanceDetail`**: `maintenance` ve `history[]` (`historyId`, `oldStatus`?, `newStatus`, `changedByName`, `changedAt`). Oluşturma, güncelleme ve durum
değişikliği de bu cevabı döner.

**`MaintenanceType`** ve **`MaintenanceStatus`** `enums.dart`'ta hazırdır. Bilinmeyen değer hatadır, çünkü işlemler duruma göre seçilir.

**`MaintenanceFilters`** (`models/maintenance_filters.dart`): durum süzgeci, tür, "Bana atanan", arama, `assetId`?.

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `maintenance_records` | Okuma, ekleme, güncelleme |
| `maintenance_status_history` | Okuma; satırları trigger yazar, değiştirilemez |
| `assets` | Etiket ve model; durumunu trigger değiştirir |
| `assignments` | Trigger, bakım bitince cihazın Zimmetli mi Müsait mi olacağına buradan bakar |
| `employees`, `users` | Sorumlu; yalnızca aktif `IT_STAFF` |
| `support_tickets`, `fault_records` | İsteğe bağlı bağlantı; aynı cihaza ait olmak zorundadır |
| `audit_logs` | Backend her işlemi yazar |

## Ekranlar ve davranışları

### 14. Bakımlar (`/maintenance`)

| Konu | Davranış |
|---|---|
| Kaynak | `GET /maintenance`, 20'şer kayıt; `PagedListProvider` ve `PagedListView` |
| Açılış | Menüden: "Açık". Kart: "Geciken" veya "Yaklaşan". "Tümünü gör": süzgeçsiz |
| Adres | `?filter=open`, `overdue`, `upcoming`, `all`; cihaz detayından `?assetId=285`. Bilinmeyen değer "Açık" sayılır |
| Arama | "Etiket, açıklama veya servis". Backend cihaz modelinde ve sorumlunun adında aramaz |
| Üst yazı | "{n} bakım" |
| Ekleme | `ModuleFab` "Bakım planla" (`maintenanceCreate`) |

**Durum süzgeci**

| Seçenek | İstek | Sıra | Canlıda |
|---|---|---|---|
| Açık ("planlı, süren ve bekleyen") | `open=true` | En eski tarih üstte | 26 |
| Geciken | `status=PLANNED&to={dün}` | En eski üstte | 9 |
| Yaklaşan ("30 gün içinde") | `status=PLANNED&from={bugün}&to={bugün+30}` | En yakın üstte | 8 |
| Planlandı | `status=PLANNED` | En eski üstte | 19 |
| Devam ediyor · Beklemede | `status=IN_PROGRESS` · `WAITING` | En eski üstte | 4 · 3 |
| Tamamlandı · İptal edildi | `status=COMPLETED` · `CANCELLED` | En yeni üstte | 74 · 1 |
| Süzgeç yok | parametre yok | En yeni üstte | 101 |

Eski üstte sıra `sort=scheduledDate,asc` ile, yeni üstte sıra backend'in varsayılanıyla gelir. Diğer süzgeçler: tür; "Bana atanan" (`mine=true`), yalnızca
`IT_STAFF`'ta görünür, çünkü `ADMIN`'e bakım atanamaz. `assetId` ile açılan listede "Yalnızca bu cihaz" çipi vardır, kapatınca bütün bakımlar gelir.

**Satır** (`AppListRow`): solda `ModuleBadge` (durum ikonu); başlıkta cihaz modeli; altında "PC-0053 · Önleyici bakım" ve "Planlanan: 09.02.2027 · Deniz Kurt"
(sorumlu yoksa "Atanmamış"); durum etiketi.

| Durum | Etiket | Ton | İkon |
|---|---|---|---|
| `overdue` = true | Gecikti | Kırmızı | `event_busy` |
| `PLANNED` | Planlandı | Indigo | `event` |
| `IN_PROGRESS` | Devam ediyor | Indigo | `autorenew` |
| `WAITING` | Beklemede | Turuncu | `hourglass_top` |
| `COMPLETED` | Tamamlandı | Yeşil | `check_circle` |
| `CANCELLED` | İptal edildi | Gri | `do_not_disturb_on` |

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonList`; sonraki sayfada altta gösterge |
| Error | Çizim, mesaj, "Tekrar dene" |
| Empty | Süzgeçsiz: "Henüz bakım yok" ve "Bakım planla". Geciken: "Geciken bakım yok". Yaklaşan: "30 gün içinde planlı bakım yok". Diğer: "Bu ölçütlere uyan bakım yok" ve "Filtreleri temizle" |

### 15. Bakım detayı (`/maintenance/:id`)

`GradientHeader` (cihaz modeli, etiket, tür, durum etiketi) ve bölümler:

| Bölüm | İçerik |
|---|---|
| Plan | Planlanan, başlangıç ve bitiş tarihi; sorumlu |
| Yapılan iş | Açıklama, değişen parça, servis sağlayıcı, maliyet, "Garanti kapsamında". Boş alan "Girilmedi" |
| Bağlantılar | "Cihazı aç"; varsa "Talep #309" (talep detayı) ve "Arıza kaydı #12" (yalnızca yazı) |
| Geçmiş | `AppTimeline`: durum, kişi, zaman; en yeni üstte |

**İşlem çubuğu**

| Durum | Birincil | "İşlemler" paneli |
|---|---|---|
| Planlandı, Gecikti | Başlat | Düzenle · İptal et |
| Devam ediyor | Tamamla | Beklemeye al · Düzenle · İptal et |
| Beklemede | Devam et | Tamamla · Düzenle · İptal et |
| Tamamlandı, İptal edildi | Çubuk yok | "Kapanan bakım kaydı değiştirilemez" yazar |

**Onaylar** (`showConfirmDialog`). "Beklemeye al" ve "Devam et" geri döndürülebildiği için onay istemez.

| İşlem | Metin |
|---|---|
| Başlat | "Bakım başlatılsın mı?" "{etiket} cihazı "Bakımda" olur. Cihaz birine zimmetliyse zimmet sürer." |
| Tamamla | "Bakım tamamlansın mı?" Girilmiş maliyet ve parça gösterilir. "Tamamlanan kayıt değiştirilemez." Maliyet boşsa: "Maliyet girilmedi, sonradan eklenemez." Düğmeler: "Önce bilgileri gir" (düzenleme formu), "Tamamla" |
| İptal et | "Bakım iptal edilsin mi?" "İptal edilen kayıt yeniden açılamaz." Bakım başlamışsa ek: "Cihaz bakımdan çıkar ve kullanılabilir görünür. Arızası sürüyorsa durumunu cihaz detayından "Arızalı" yapın." |

Sonuç mesajları: "Bakım başlatıldı", "Bakım beklemeye alındı", "Bakıma devam ediliyor", "Bakım tamamlandı", "Bakım iptal edildi".

### 15. Bakım formu (`/maintenance/new`, `/maintenance/:id/edit`)

| Alan | Yeni | Düzenle | Kural |
|---|---|---|---|
| Cihaz | Zorunlu; panelden aranır, `?assetId=` ile seçili gelir | Yalnızca okunur | Emekli cihaz pasif: "Emekli cihaza bakım planlanamaz" |
| Tür | Zorunlu | Yalnızca okunur | Önleyici / Düzeltici |
| Planlanan tarih | Zorunlu | Zorunlu | Yeni planda bugünden önce seçilemez; düzenlemede kayıtlı tarih geçmişte kalabilir |
| Sorumlu | İsteğe bağlı | İsteğe bağlı | Aktif BT personeli ve iş yükü (`GET /tickets/workload`); "Atanmamış" seçilebilir |
| Servis sağlayıcı | İsteğe bağlı | İsteğe bağlı | En fazla 150 karakter |
| Açıklama | İsteğe bağlı | İsteğe bağlı | En fazla 5000 karakter |
| Değişen parça | Yok | İsteğe bağlı | En fazla 500 karakter |
| Maliyet (₺) | Yok | İsteğe bağlı | 0 veya üstü; 10 basamak, 2 ondalık |
| Garanti kapsamında | Yok | Anahtar | "Açıkken bu tutar maliyet raporuna eklenmez" |
| Bağlı talep | Yalnızca `?ticketId=` ile gelirse yazar | Yalnızca okunur | |

Kayıttan sonra: yeni planda detay açılır, düzenlemede detaya dönülür. Kaydedilmemiş değişiklik varken geri çıkışta onay sorulur, gönderim
sürerken çıkılamaz (talep ve zimmet formundaki gibi).

### Diğer ekranlardaki bağlantılar

| Yer | Değişiklik |
|---|---|
| Ana sayfa | "Geciken bakım" → `?filter=overdue`, "Yaklaşan bakım" → `?filter=upcoming`, "Tümünü gör" → `?filter=all`; "Bakım planla" hızlı işlemi |
| Cihaz detayı | Yönetimde yeni "Bakım" bölümü: "Bakım kayıtları" (`?assetId=`) ve "Bakım planla" (Emekli cihazda yok) |
| Talep detayı | Cihazı olan, çözülmemiş talepte "Bakım planla"; cihaz ve talep bağlı gelir (karar 2026-12-28; canlıda denenmez, yalnızca testli) |
| Bildirim | `MAINTENANCE_UPCOMING`, `MAINTENANCE_OVERDUE` → `/maintenance/{maintenanceId}`; numara yoksa eskisi gibi cihaz detayı |
| "Diğer" | "Bakımlar" artık listeyi açar |

### Yerleşim

360 dp'de tek sütun; 800 dp'de detayın bölümleri iki sütun, liste ve form en fazla 720 dp. Yatayda ve %130 yazıda taşma olmaz.

## İş kuralları

1. **Durum geçişleri:** Planlandı → Devam ediyor, İptal · Devam ediyor → Beklemede, Tamamlandı, İptal · Beklemede → Devam ediyor, Tamamlandı, İptal.
   Planlanan bakım başlatılmadan tamamlanamaz. Ekran yalnızca izin verilen geçişi gösterir, son karar backend'indir.
2. **Cihaz durumunu backend değiştirir.** Mobil cihaza ayrıca istek atmaz.

   | An | Cihaz |
   |---|---|
   | Planlama, planı iptal | Değişmez |
   | Başlatma | Bakımda |
   | Beklemeye alma, devam | Bakımda kalır |
   | Tamamlama veya **süren bakımı iptal** | Açık zimmet varsa Zimmetli, yoksa **Müsait** |

3. **Arızalı cihaz bakımdan "Müsait" çıkar**, iptalde bile; önceki "Arızalı" durumu saklanmaz. İptal onayındaki uyarı bu yüzdendir.
4. Bir cihazda aynı anda en fazla bir **süren veya bekleyen** bakım olur. Planlanmış bakım sayısı sınırsızdır; ikinci bakım başlatılınca 409 gelir.
5. **Kapanan kayıt değiştirilemez.** Maliyet ve parça tamamlamadan önce girilir. Maliyet girilmeden de tamamlanabilir; "Tamamla" onayı sonradan
   eklenemeyeceğini söyler ve "Önce bilgileri gir"i sunar (karar 2026-12-28).
6. **Düzenleme bütün alanları gönderir.** `PUT`'ta gönderilmeyen alan silinir. Form açılırken kayıt yeniden okunur ve yedi alanın hepsi gönderilir.
7. **Maliyeti `ADMIN` ve `IT_STAFF` görür ve girer** (FR-40; backend de iki role döner). `EMPLOYEE` bakım ekranlarına giremez. Kurumun toplam maliyet raporu
   yalnızca `ADMIN`'dedir (FR-47, `reporting.md`).
8. Cihazın toplam bakım maliyetine yalnızca **tamamlanmış ve garanti dışı** bakımlar girer.
9. Sorumlu yalnızca aktif `IT_STAFF` olabilir. Sorumlusu olmayan bakım da başlatılabilir.
10. **"Bugün" sunucunun gününe göredir (UTC).** Geciken ve yaklaşan sınırları `DateTime.now().toUtc()` ile hesaplanır; yoksa Türkiye'de 00.00 - 03.00 arası
    kart ile liste farklı sayı gösterir. "Gecikti" etiketi hesaplanmaz, cevaptaki `overdue` okunur.
11. Kartın sayısı ile açtığı listenin toplamı aynıdır (canlıda 9 = 9, 8 = 8).
12. `MaintenanceRepository.changes` bakım listesini, ana sayfayı, cihaz listesini ve açık cihaz detayını yeniler.
13. "Geri al" yoktur: durum değişikliği geçmişe yazılır ve geri alınamaz.

**Bilinen kısıtlar**

Backend'de bulunan uyumsuzluklar (backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Geciken ve yaklaşan için parametre yok; `overdue` yalnızca cevapta | Durum ve tarihle süzülür (iş kuralı 10) |
| 2 | Arızalı cihaz bakım iptalinden sonra "Müsait" olur | İptal onayında uyarı |
| 3 | Durum değişikliği not almaz; iptal nedeni yazılamaz | İsteyen önce "Düzenle" ile açıklamaya yazar |
| 4 | `PUT` eksik alanı siler, sürüm denetimi yok | Kayıt formdan önce yeniden okunur; iki kişi aynı anda düzenlerse son kaydeden kalır |
| 5 | Emekli cihaza ve geçmiş tarihe plan yapılabiliyor | Yeni plan formu ikisini de engeller (karar 2026-12-28) |
| 6 | Bitiş tarihine göre sıralama yok | Tamamlananlar planlanan tarihe göre sıralanır |
| 7 | Arama cihaz modelini kapsamaz | Arama ipucu neyin arandığını yazar |
| 8 | Bilinmeyen `status` hata vermez, boş liste döner | Değerler yalnızca enum'dan gönderilir |
| 9 | Sorumlu hatasında ham rol adı var ("IT_STAFF") | Mobil kendi cümlesini yazar |

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/maintenance` | `page`, `size`, `sort`, `status`, `open`, `type`, `assetId`, `mine`, `from`, `to`, `q` | 200, `PageResponse` | 401, 403 |
| `GET /api/v1/maintenance/{id}` | yok | 200, detay | 401, 403, 404 |
| `POST /api/v1/maintenance` | `assetId`, `maintenanceType`, `scheduledDate`, `assignedToId`, `ticketId`, `serviceProvider`, `description` | 201, detay | 400, 401, 403, 404 |
| `PUT /api/v1/maintenance/{id}` | `scheduledDate`, `assignedToId`, `cost`, `coveredByWarranty`, `serviceProvider`, `description`, `partsReplaced` | 200, detay | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/maintenance/{id}/status` | `status` | 200, detay | 400, 401, 403, 404, 409 |
| `GET /api/v1/tickets/workload` | yok | 200, BT personeli ve iş yükü | 401, 403 |

- `size` varsayılan 20, en fazla 100. Sıralanabilen alanlar: `scheduledDate`, `status`, `assetTag`, `cost`; başkası sessizce yok sayılır.
- Kullanılmayanlar: `assigneeId` parametresi, istekteki `faultId`, `/faults`, `/warranty-services`.
- Aynı duruma geçme isteği 200 döner ve kayıt yazmaz.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Liste, detay | `maintenanceView` | ✔ | ✔ | ✖ 403 |
| **C** Planla | `maintenanceCreate` | ✔ | ✔ | ✖ 403 |
| **U** Durum değiştir | `maintenanceChangeStatus` | ✔ | ✔ | ✖ 403 |
| **U** Ayrıntı, maliyet | `maintenanceUpdate` | ✔ | ✔ | ✖ 403 |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Dört işlem `permissions.dart`'ta hazırdır; `actionForPath`'e `/maintenance/new`, `/:id` ve `/:id/edit` eklenir. **Backend testi:** beş uç
`PermissionMatrixIntegrationTest`'te (FR-37 - FR-40 satırları) üç rolle deneniyor. Canlıda `EMPLOYEE` için 403 görüldü (2026-12-28).

## Hata yönetimi ve validasyon

| Alan | Mesaj |
|---|---|
| Cihaz, tür, tarih | "Cihaz zorunludur" · "Bakım türü zorunludur" · "Planlanan tarih zorunludur" |
| Tarih, yeni plan | "Planlanan tarih bugünden önce olamaz" (yalnızca mobilde) |
| Servis, açıklama | "Servis sağlayıcı en fazla 150 karakter" · "Açıklama en fazla 5000 karakter" |
| Değişen parça | "Değişen parçalar en fazla 500 karakter" |
| Maliyet | "Maliyet negatif olamaz" · "Maliyet en fazla 10 basamak ve 2 ondalık" |

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 400, alan | Doğrulama | Mesaj alanın altında |
| 400, sorumlu | Kişi bu sırada pasife alınmış | "Bu kişiye artık bakım atanamıyor. Başka birini seçin." |
| 404 | Kayıt veya cihaz yok | Mesaj ve "Geri dön" |
| 409, ikinci bakım | Cihazda süren bakım var | "Bu cihazda zaten açık (devam eden/bekleyen) bir bakım var"; kayıt Planlandı kalır |
| 409, geçiş veya kapanmış kayıt | Başkası bu sırada değiştirmiş | Backend mesajı; ardından detay yenilenir |
| 409, emekli cihaz | Cihaz emekliye ayrılmış | "Emekli cihaz için bakım başlatılamaz" |
| 401 | Oturum bitti | Giriş ekranı |
| Ağ, 5xx | | Listede hata görünümü; formda yazılanlar kalır, yeni planda "Bakım oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol edin." eklenir; durum değişikliğinde SnackBar, kayıt değişmez |

## Diğer modüllerle ilişkiler

- **Ana sayfa (Adım 7):** kartlar, "Tümünü gör" (`sectionsWithList`), hızlı işlem, `changes` bağlantısı.
- **Cihazlar (Adım 8):** durum ve yaşam döngüsü bakımla değişir; detaya "Bakım" bölümü eklenir.
- **Talepler (Adım 9):** bağlı talep; `fetchWorkload` yeniden kullanılır.
- **Zimmet (Adım 10):** bakımdaki cihazın zimmeti sürer; cihaz bakımdayken devredilemez.
- **Bildirimler (Adım 11):** `core/notification_target.dart`, T03 testi ve `notifications.md`'deki tür tablosu birlikte güncellenir (karar 2026-12-27).
- **Raporlar:** aynı kayıtları özetler (`reporting.md`).
- **Yardım (FR-69):** "Bakımı neden tamamlayamıyorum?", "Tamamlanan bakımın maliyetini nasıl düzeltirim?", "Bakımı iptal edince cihaz neden Müsait oldu?"
  (`ADMIN`, `IT_STAFF`).
- **Adım 14a:** form taslağı bu formu da kapsar.

## Test senaryoları

**Kabul kriterleri**

| No | Kriter | Gereksinim |
|---|---|---|
| K1 | Liste sayfa sayfa gelir; dokuz süzgeç doğru isteği gönderir; geciken satır renk olmadan da ayırt edilir | FR-37, NFR-09, NFR-10 |
| K2 | Kartın sayısı açılan listenin toplamıyla aynıdır; "Tümünü gör" süzgeçsiz açar | FR-12, FR-37 |
| K3 | Sınır günleri sunucu gününe göre hesaplanır | FR-37 |
| K4 | Bakım planlanır; zorunlu alan, geçmiş tarih ve emekli cihaz engellenir | FR-38, NFR-03 |
| K5 | Her durumda yalnızca izin verilen işlemler görünür; kapanan kayıtta işlem yoktur | FR-39, FR-40 |
| K6 | Başlatınca cihaz "Bakımda", bitince zimmete göre "Zimmetli" veya "Müsait" görünür (AC-12) | FR-39, R27 |
| K7 | Düzenleme hiçbir alanı silmez; tamamlama maliyetin sonradan eklenemeyeceğini söyler | FR-40 |
| K8 | İkinci bakım başlatma reddedilir ve anlaşılır mesaj verir | FR-39, R27 |
| K9 | Bakım bildirimi bakım detayını açar | FR-45 |
| K10 | `EMPLOYEE` hiçbir bakım adresini, kartını ve düğmesini görmez | R13, R14 |
| K11 | Dört ekran durumu; 360, 800 dp, yatay ve %130 yazıda taşma yok | NFR-01, NFR-05, NFR-10 |
| K12 | Kayıt değişince liste, ana sayfa ve cihaz detayı yenilenir | NFR-02 |

**Otomatik testler** (sahte HTTP cevabı; yalnızca `test/` altında)

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T01 | Birim | Model: dolu ve boş alanlar, eksik zorunlu alan, bilinmeyen durum | K1 |
| T02 | Birim | Repository: beş ucun yolu, metodu, gövdesi; `PUT` gövdesi alan alan karşılaştırılır | K4, K7 |
| T03 | Birim | Süzgeçler: dokuz durum, tür, "Bana atanan", `assetId`; sabit saatle UTC gün sınırı (Türkiye 01.30), ay ve yıl sonu | K1, K3 |
| T04 | Birim | Durum × izin verilen işlem tablosu; hedefler elle yazılır | K5 |
| T05 | Birim | Rotalar ve `actionForPath` üç rolle; bildirimin hedefi, numarası olmayan bildirim | K9, K10 |
| T06 | Ekran | Liste: dört durum, etiketler, süzgeç, boş mesajlar, `ADMIN`'de "Bana atanan" yok, sonraki sayfa | K1, K11 |
| T07 | Ekran | Ana sayfa: iki kart, "Tümünü gör", hızlı işlem; `EMPLOYEE`'de hiçbiri yok | K2, K10 |
| T08 | Ekran | Detay: bölümler, boş alanlar, bağlantılar, geçmiş, beş durumun işlem çubuğu | K5, K11 |
| T09 | Ekran | Durum: onay metinleri, "Vazgeç" istek göndermez, "Önce bilgileri gir", süren bakımın iptal uyarısı, 409 iki tür, ağ hatası | K5, K7, K8 |
| T10 | Ekran | Form: zorunlu alanlar, geçmiş tarih, emekli cihaz, sunucu alan hatası, sorumlu hatası, seçili gelen cihaz ve talep | K4 |
| T11 | Ekran | Düzenleme: bütün alanlar dolu gelir ve geri gider; virgüllü maliyet; boşaltılan alan `null` | K7 |
| T12 | Ekran | `changes` sonrası liste, ana sayfa ve cihaz detayı yeniden ister; cihaz detayındaki "Bakım" bölümü | K6, K12 |
| T13 | Ekran | 360, 640 × 360, 800 dp, %130 yazı: üç ekran | K11 |
| G14 | Golden | Bakım listesi, detayı ve formu; telefon ve tablet, açık ve koyu (14 görüntü) | K1, K11 |

**Emülatörde, bulut backend'iyle.** Numaralar `reporting.md` ile ortaktır; E6 ve E7 oradadır.

| No | Senaryo | Kriter |
|---|---|---|
| E0 | Başlangıç kaydı (API, yalnızca okuma): `MOB-TEST-002`'nin durumu ve bakım sayısı (0), bakım toplamı (101), maliyet raporunun toplamı | |
| E1 | `IT_STAFF`: kartların sayısı ile listelerin toplamı; süzgeçler; sonraki sayfa; "Bana atanan" | K1, K2 |
| E2 | `IT_STAFF`: cihaz detayından `MOB-TEST-002`'ye **B1** planlama (düzeltici, sorumlu demo hesabı). Zorunlu alan boşken istek gitmez | K4 |
| E3 | B1: Başlat (cihaz "Bakımda") → Beklemeye al → Devam et; ana sayfa "Bakımda" sayısı bir artar | K5, K6, K12 |
| E4 | Aynı cihaza **B2** planlama (önleyici); "Başlat" reddedilir; B2 iptal edilir, cihaz "Bakımda" kalır | K8 |
| E5 | B1: "Tamamla" → "Önce bilgileri gir" → maliyet 100 ₺, **garanti kapsamında**, parça → Tamamla. Cihaz "Müsait"; kayıtta işlem yok | K6, K7 |
| E8 | `ADMIN`: bakım bildirimi → bakım detayı → geri. `EMPLOYEE`: menüde ve ana sayfada bakım ve rapor yok | K9, K10 |
| E9 | İnternet kapalıyken liste ve durum değiştirme; koyu tema, 800 dp, yatay; **bitiş kontrolü** | K11 |

**Kalıcı kayıtlar.** Bakım silinemez. Denemede yalnızca `MOB-TEST-002` kullanılır ve **tam 2 bakım kaydı** kalıcı olur:

| Kayıt | Son durum | Durum geçmişi | Denetim kaydı |
|---|---|---|---|
| B1 (#200), "MOB-TEST Bakim 1" | Tamamlandı | 5 satır | 6 (oluşturma, güncelleme, 4 durum) |
| B2 (#201), "MOB-TEST Bakim 2" | İptal edildi | 2 satır | 2 |

- Toplam 7 geçmiş ve 8 denetim satırı; cihazın yaşam döngüsünde de görünürler. Bakım işlemleri bildirim üretmez.
- **Raporlar bozulmaz:** B1 garanti kapsamında olduğu için maliyet toplamına girmez; düzeltici olduğu için cihazın periyodik bakım tarihini değiştirmez.
- Reddedilen başlatma kayıt bırakmaz. Üçüncü kayıt görülürse deneme durur ve kullanıcıya sorulur.
- **Cihaz sonunda "Müsait" ve "İyi" kalır**, emekliye ayrılmaz. Deneme yarıda kesilirse önce açık bakım kapatılır.

**Sonuç (2026-12-28):** denendi, ayrıntı `prompts/maintenance-reports.md` bölüm 10'da. İnternetsiz durum değiştirme denenmedi, yalnızca testli.

**Gerçek ortamda denenemeyecekler** (yalnızca testli): zimmetli cihazın bakımdan "Zimmetli"ye dönmesi, arızalı cihazın "Müsait" olması, talebe bağlı bakım,
hiç bakım olmaması, gerçek telefon.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/maintenance.dart`, `models/maintenance_filters.dart` | Modeller, süzgeç ve sorgu parametreleri |
| `core/maintenance_rules.dart` | Duruma göre izin verilen işlemler; saf fonksiyon |
| `repositories/maintenance_repository.dart` | Beş uç, `changes` |
| `providers/maintenance_list_provider.dart`, `maintenance_detail_provider.dart` | Liste (`PagedListProvider`'dan türer), detay ve durum |
| `screens/maintenance/` | Liste, detay, form ve `widgets/` |
| `widgets/status_chip.dart` | `StatusChip.maintenance` |

- Form gönderimi hazır `FormSubmitProvider` ile yapılır; ayrı form provider'ı yazılmaz.
- Bugünün tarihi dışarıdan verilir (`Clock`), testte sabitlenir.
- Yeni ikon eklenmez; gerekenlerin hepsi `AppIcons`'ta vardır.
