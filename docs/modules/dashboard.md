# Modül: Ana Sayfa, Navigasyon ve Role Göre Menü

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı; kendiliğinden yenileme eklendi (2026-12-27) · **Tarih:** 2026-12-25 · **Adım:** 7 · **Gereksinimler:** FR-09 - FR-12, FR-42 ·
**İsterler:** R06, R07, R08, R13, R14, R16, R17

API alanları ve kurallar `backend/` kaynak kodundan okundu (`ReportController`, `ReportService`, `ReportQueryRepository`,
`NotificationController`, `NotificationDtos`, `SecurityConfig`) ve `database/03_views.sql` ile karşılaştırıldı.

**Görünüm notu (2026-12-26):** bu dosyadaki iş kuralları geçerlidir; renk, yükleme göstergesi ve bileşen görünümü
Adım 8.5'te `design-system.md`'ye göre değişir. "Premium eki" ile ana sayfaya arama çubuğu, özet, hızlı işlemler ve
`ticketTrend` mini grafiği eklenir; kartların sayıları ve hedefleri aynı kalır.

## Amaç ve kapsam

Kullanıcı giriş yapınca rolüne uygun menüyü ve kendisini ilgilendiren sayıları görür; yetkisi olmayan sayfalara ulaşamaz.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı |
|---|---|
| FR-09 | Role göre alt menü / yan ray, "Diğer" sayfası, rota koruması |
| FR-10 | `EMPLOYEE` ana sayfası: kendi özeti |
| FR-11 | `ADMIN` ve `IT_STAFF` ana sayfası: kurum özeti |
| FR-12 | Karta dokununca ilgili sayfaya gitme |
| FR-42 | Menüde okunmamış bildirim rozeti |
| Ortak | Türkçe dil desteği; geçici ana sayfanın kaldırılması |

**Bu adımda yapılmayacaklar**

- Cihaz, talep, bildirim, zimmet, bakım, rapor, kullanıcı, profil ve ayarlar ekranlarının içeriği (Adım 8-13). Menüdeki
  yerleri açılır ama "Bu bölüm sonraki adımda eklenecek" yazan boş bir sayfaya gider. Bu sayfalar 21 ekrandan **sayılmaz**.
- Karttan filtreli listeye gitme (örnek: "Arızalı" → yalnızca arızalı cihazlar). Listeler yazılınca ilgili modülde eklenir.
- "Kullanıcılar" satırındaki onay bekleyen sayısı (`05`): Adım 13, `user-role-management.md`.
- Grafikler ve listeler: Raporlar ekranı (`reporting.md`).

## Veri modelleri

İki rapor ucu da DTO sınıfı değil, `Map` döner. JSON adları, SQL sütun adlarının camelCase halidir. Bütün değerler
`count(*)` sonucudur: tam sayıdır ve `null` olmaz.

**`MySummary`** (`models/dashboard_summary.dart`), `GET /reports/me`:

| JSON alanı | Anlamı (SQL'den) | Kullanım |
|---|---|---|
| `myAssets` | İade edilmemiş zimmetlerim | Kart |
| `pendingAcknowledgements` | Bunlardan teslimini onaylamadıklarım | Uyarı kartı |
| `myOpenTickets` | Açtığım talepler: `OPEN`, `IN_PROGRESS`, `WAITING` | Kart |
| `myTotalTickets` | Açtığım bütün talepler | Kart |
| `assignedOpenTickets`, `assignedMaintenance` | Bana atanan açık talep ve bakımlar | Okunmaz: `EMPLOYEE`'ye iş atanmaz |
| `unreadNotifications` | Okunmamış bildirimlerim | Okunmaz: rozet bu sayıyı kendi ucundan alır |

**`OrgSummary`** (aynı dosya), `GET /reports/overview` cevabındaki `summary` nesnesi:

| JSON alanı | Anlamı (SQL'den) |
|---|---|
| `totalAssets` | Emekli (`RETIRED`) olanlar **hariç** cihaz sayısı |
| `availableAssets`, `assignedAssets`, `maintenanceAssets`, `faultyAssets` | Duruma göre cihaz sayısı |
| `openTickets` | `OPEN`, `IN_PROGRESS`, `WAITING` talepler |
| `urgentOpenTickets` | Bunlardan önceliği `HIGH` veya `CRITICAL` olanlar |
| `unassignedTickets` | Bunlardan kimseye atanmamış olanlar |
| `overdueMaintenance` | Durumu `PLANNED`, planlanan tarihi geçmiş bakımlar |
| `upcomingMaintenance` | Durumu `PLANNED`, tarihi bugün ile 30 gün sonrası arasında olan bakımlar |

`summary` içinde olup bu adımda okunmayanlar: `retiredAssets`, `warrantyExpiring`, `warrantyExpired`, `openFaults`, `repeatedFaultAssets`.

`/overview` ayrıca dokuz liste döner: `assetStatus`, `categories`, `departmentDistribution`, `warranty`, `openTickets`,
`maintenanceSchedule`, `repeatedFaults`, `workload`, `ticketTrend`. Bu adımda kullanılmazlar. **Dikkat:** `openTickets` iki
yerde vardır; `summary.openTickets` sayı, dıştaki `openTickets` listedir.

**Okunmamış sayısı:** `GET /notifications/unread-count` → `{ "unread": 3 }`. Tek sayı olduğu için ayrı model yazılmaz.

**`AppSection`** (menüdeki bölümler, `permissions.dart`): `home`, `assets`, `tickets`, `notifications`, `more`,
`assignments`, `maintenance`, `reports`, `users`, `profile`, `settings`.

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `assets` | Kurumdaki cihaz sayıları |
| `assignments` | Kendi zimmetlerim ve teslim onayı bekleyenler |
| `support_tickets` | Kendi taleplerim; kurumdaki açık, acil ve atanmamış talepler |
| `maintenance_records` | Geciken ve yaklaşan bakımlar |
| `notifications` | Okunmamış sayısı |

Kurum özeti `v_open_tickets` ve `v_maintenance_schedule` view'larını da kullanır. Bu modül yalnızca okur, hiçbir tabloya yazmaz.

## Ekranlar ve davranışları

### Menü (bütün kök sayfalar)

- 600 dp altında `NavigationBar`, 600 dp ve üstünde solda `NavigationRail`. Öğeler ve sıra aynıdır.
- Sekmeler: Ana sayfa · Cihazlar · Talepler · Bildirimler · Diğer. `EMPLOYEE`'de adlar "Cihazlarım" ve "Taleplerim" olur.
- Sekmeler arasında geçiş geri yığınına eklenmez; her sekme durumunu korur.
- Android geri tuşu sekmenin kökünde Ana sayfaya döner, Ana sayfada uygulamadan çıkar (`05` "Geçiş kuralları").
- Bildirimler ikonunda okunmamış sayısı görünür. 0 ise rozet yoktur, 99'dan büyükse "99+" yazar.

### 4. Ana sayfa (`/home`)

Üstte saate göre selamlama ("Günaydın", "İyi günler", "İyi akşamlar"), ad ve rol, altında kartlar (`design-system.md` P2). Kartta ikon, sayı ve başlık bulunur; bütün kart dokunulabilir.

**`EMPLOYEE`** (FR-10)

| Kart | Alan | Dokununca |
|---|---|---|
| Uyarı: "{n} cihaz teslim onayınızı bekliyor" (yalnızca n > 0, en üstte, tam genişlik) | `pendingAcknowledgements` | `/assignments?filter=pending` |
| Cihazlarım | `myAssets` | `/assets` |
| Açık taleplerim | `myOpenTickets` | `/tickets` |
| Tüm taleplerim | `myTotalTickets` | `/tickets` |

**`ADMIN` ve `IT_STAFF`** (FR-11), dört başlık altında:

| Başlık | Kartlar | Dokununca |
|---|---|---|
| Cihazlar | Toplam cihaz · Müsait · Zimmetli · Bakımda · Arızalı | `/assets` |
| Zimmet (Adım 10) | Aktif zimmet | `/assignments`, aktif filtresiyle |
| Talepler | Açık talep · Acil talep · Atanmamış talep | `/tickets` |
| Bakım | Geciken bakım · Yaklaşan bakım (30 gün) | `/maintenance`, aynı adlı süzgeçle (Adım 12) |

Arızalı, acil ve geciken sayıları 0'dan büyükse kart hata rengiyle vurgulanır; başlık her zaman yazılı olduğundan anlam
yalnızca renge bağlı değildir. "Toplam cihaz" kartında "Emekli hariç" notu bulunur; yoksa diğer kartlarla karşılaştıran yanılır.

"Zimmetli" kartı durumu Zimmetli olan cihazları, "Aktif zimmet" kartı (`activeAssignments`) açık zimmetleri sayar; sahibi olan bakımdaki cihazlar
yalnızca ikincisindedir. Kartta "Bakımdaki cihazlar dahil" yazar, onay bekleyen varsa (`pendingAcknowledgements`) altına sayısı eklenir. "Müsait"
kartının açıklaması "Boştaki ve ortak cihazlar"dır (2026-12-27, `assignments.md` iş kuralı 9).

| Durum | Görünüm |
|---|---|
| Loading | İlk yüklemede ortada gösterge |
| Error | Türkçe mesaj ve "Tekrar dene"; menü kullanılabilir kalır |
| Empty | `EMPLOYEE`: `myAssets` ve `myTotalTickets` 0 ise "Üzerinize kayıtlı cihaz veya talep yok". Diğerleri: gösterilen bütün sayılar 0 ise "Kurumda henüz kayıt yok". Altında "Yenile" düğmesi |
| Data | Kartlar. Aşağı çekince ve bir kayıt değişince yenilenir (NFR-02, "Kendiliğinden yenileme") |

Kart sütunları ekran genişliğine göre: 600 dp altında 2, 600-899 dp'de 3, 900 dp ve üstünde 4. Kart yüksekliği sabit
değildir; yazı büyütülünce kart uzar, metin taşmaz.

**Kendiliğinden yenileme** (karar 2026-12-26). Uygulamada bir kayıt eklenince veya değişince ana sayfanın sayıları eskimiş
sayılır. Kullanıcı ana sayfaya döndüğünde sayılar bir kez yeniden istenir.

| Durum | İstek |
|---|---|
| Kayıt değişti, ana sayfa görünmüyor (başka sekme açık veya üstünde detay / form var) | Hemen gitmez; ana sayfaya dönülünce **bir** istek |
| Dönmeden önce birkaç kayıt değişti | Yine **bir** istek |
| Kayıt değişmeden sekme değiştirildi, detaya girilip dönüldü | Yok |
| Sayılar yüklenirken bir kayıt değişti | Süren istek bitince bir istek daha; eski cevap son söz olmaz |
| Kendiliğinden yenileme başarısız | Eski sayılar kalır, mesaj gösterilmez; ana sayfaya bir sonraki dönüşte yeniden denenir |

Yenilenirken iskelet gösterilmez, eski sayılar yerinde durur ve yenisine sayarak geçer (`AnimatedCount`).

### "Diğer" sayfası (`/more`, ekran sayılmaz)

1. Bilgi kartı: ad, e-posta, rol (geçici ana sayfadan taşınır).
2. Role göre satırlar (`05`): Zimmetler (`EMPLOYEE`'de "Zimmetlerim"), Bakımlar, Raporlar, Kullanıcılar, Profil, Ayarlar.
3. "Parolamı değiştir" ve "Çıkış yap" Adım 11'de taşındı: parola Profil'de, çıkış Ayarlar'da; bilgi kartı Profil'i açar (`profile-settings.md`).

Satırlar sayfayı menünün üstüne tam ekran açar; geri oku ve Android geri tuşu gelinen sayfaya döner.

### Boş bölüm sayfası (ekran sayılmaz)

**Kaldırıldı (Adım 13, 2026-12-28):** bütün bölümler yazılınca `ComingSoonScreen` silindi. Adım 7-12 arasında şöyleydi: başlıkta bölümün adı, ortada "Bu bölüm
sonraki adımda eklenecek". Örnek veya sahte veri gösterilmez.

## İş kuralları

1. Menü, rota ve ana sayfa içeriği yalnızca `permissions.dart` üzerinden belirlenir. Ekranda `role == ...` yazılmaz.
2. Ana sayfanın ucu `can(role, reportOverview)` ile seçilir: evet ise `/reports/overview`, hayır ise `/reports/me`. `EMPLOYEE`
   için `/overview` hiç çağrılmaz.
3. Okunmamış sayısı şu anlarda alınır: oturum açılınca (açılıştaki geri yükleme dahil), ana sayfa yenilenince, Bildirimler
   sekmesine girilince ve uygulama arka plandan dönünce. Sürekli sorgulama yapılmaz; pil ve uyuyan sunucu gereksiz yorulmaz.
4. Rozet yardımcı bilgidir: isteği başarısız olursa hata gösterilmez, son bilinen sayı kalır.
5. Çıkışta rozet sıfırlanır. Eski kullanıcının geç gelen cevabı yeni oturumda gösterilmez.
6. Parola değişimi zorunluyken menü ve rozet yüklenmez (backend bu uçlara 403 döner).
7. Kullanıcı ana sayfayı aşağı çekerek yenilerken hata olursa eski sayılar ekranda kalır, hata SnackBar'da gösterilir.
8. Kayıt değişikliğini repository'ler haber verir (`changes`; listelerin kullandığı bildirimle aynı). Yeni modül kendi
   repository'sini ana sayfaya bağlar. Zamanlayıcı veya sürekli sorgulama yoktur.
9. Kendiliğinden yenileme yalnızca özet ucunu çağırır, rozeti istemez (kural 3'teki "yenilenince" aşağı çekmedir): kullanıcının
   kendi işlemi bildirimi çoğunlukla başkasına üretir.

**Bilinen sınırlar**

- Admin bir kullanıcının rolünü değiştirirse backend yeni rolü hemen uygular, mobil menü ise uygulama yeniden açılınca veya
  yeniden giriş yapılınca değişir. Arada yetkisiz istek 403 alır, veri sızmaz.
- Başka bir kullanıcının yaptığı değişiklik kendiliğinden görünmez; aşağı çekince gelir. Sunucu telefona haber göndermez.
- Uygulama açıkken sunucu uyursa ilk istek 20 sn sınırına takılabilir (`03`) ve "Tekrar dene" görünür.

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/reports/me` | parametre yok | 200, yukarıdaki yedi sayı | 401 |
| `GET /api/v1/reports/overview` | parametre yok | 200, `summary` ve dokuz liste | 401, 403 (`EMPLOYEE`) |
| `GET /api/v1/notifications/unread-count` | parametre yok | 200 `{ "unread": n }` | 401 |

Hepsi token ister. Parola değişimi zorunluysa üçü de 403 döner.

## Yetkilendirme

**Bölümler ve gereken yetki**

| Bölüm | Rota | Gereken `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|---|
| Ana sayfa | `/home` | `reportOwn` | ✔ | ✔ | ✔ |
| Cihazlar | `/assets` | `assetListOwn` | ✔ | ✔ | ✔ |
| Talepler | `/tickets` | `ticketList` | ✔ | ✔ | ✔ |
| Bildirimler | `/notifications` | `notificationList` | ✔ | ✔ | ✔ |
| Diğer | `/more` | yalnızca oturum | ✔ | ✔ | ✔ |
| Zimmetler | `/assignments` | `assignmentListOwn` | ✔ | ✔ | ✔ |
| Bakımlar | `/maintenance` | `maintenanceView` | ✔ | ✔ | ✖ |
| Raporlar | `/reports` | `reportOverview` | ✔ | ✔ | ✖ |
| Kullanıcılar | `/users` | `userView` | ✔ | ✔ | ✖ |
| Profil | `/profile` | `profileView` | ✔ | ✔ | ✔ |
| Ayarlar | `/settings` | yalnızca oturum | ✔ | ✔ | ✔ |

`redirect` fonksiyonuna `auth.md`'deki kurallardan **sonra** eklenenler (R13):

| Durum | Sonuç |
|---|---|
| Oturum açık, bölüm için `can()` hayır diyor (`/maintenance/5` gibi alt adresler dahil) | `/home` |
| Tanımsız adres | Oturum varsa `/home`, yoksa `/login` |

Alt sayfaların daha dar yetkileri (örnek: `/users/new` yalnızca `ADMIN`) o modülün adımında eklenir.

## Hata yönetimi ve validasyon

Bu modülde form yoktur, giriş kontrolü gerekmez.

| Durum | Ana sayfa | Rozet |
|---|---|---|
| Ağ hatası, zaman aşımı | "Sunucuya ulaşılamadı..." ve "Tekrar dene" | Sessiz, son sayı kalır |
| 401 | Oturum kapanır, giriş ekranında süre doldu mesajı (FR-07) | Aynı |
| 403 | "Bu işlem için yetkiniz yok" ve "Tekrar dene" | Sessiz |
| 5xx, beklenmeyen veya eksik alanlı cevap | "Beklenmeyen bir hata oluştu..." ve "Tekrar dene" | Sessiz |

Eksik alan 0 sayılmaz, hata sayılır; yoksa kullanıcı yanlış bir "0" görür.

## Diğer modüllerle ilişkiler

- **Auth (Adım 6):** rol ve ad `AuthProvider.user`'dan gelir; parola ekranı ve çıkış "Diğer" sayfasından açılır.
- **Adım 8-13:** her modül kendi boş bölüm sayfasını gerçek ekranıyla değiştirir; menü tanımı değişmez.
- **Bildirimler (Adım 11):** okundu yapınca rozete cevaptaki sayı yazılır, silme isteği bittikten sonra sayı yeniden alınır (`notifications.md` iş kuralı 6).
- **Raporlar (Adım 12):** kendi uçlarını kullanır (`reporting.md`); ana sayfanın isteği değişmez.

## Test senaryoları

**Otomatik testler** (sahte repository veya sahte HTTP adaptörü; yalnızca `test/` altında)

| No | Senaryo | Beklenen | Gereksinim |
|---|---|---|---|
| T01 | `MySummary` ve `OrgSummary` `fromJson`: tam, eksik alanlı | Doğru model / hata | FR-10, FR-11 |
| T02 | Repository istekleri | Doğru yol; `summary` nesnesi okunur | FR-10, FR-11, FR-42 |
| T03 | Üç rolün alt menüsü ve "Diğer" satırları | Yetki tablosuyla aynı öğe, ad ve sıra | FR-09 |
| T04 | Her rol × her bölüm için `redirect`; alt adres ve tanımsız adres | Yetkisizde `/home` | FR-09, R13 |
| T05 | Ana sayfa hangi ucu çağırır? | `EMPLOYEE` yalnızca `/me`, diğerleri yalnızca `/overview` | FR-10, FR-11 |
| T06 | Loading, Error → "Tekrar dene", Empty, Data | Dört durum doğru | NFR-01 |
| T07 | Yenileme başarılı / hatalı | Yeni sayılar / eski sayılar ve SnackBar | NFR-02 |
| T08 | Teslim onayı uyarısı: 0 ve 2 | Yok / en üstte var | FR-10 |
| T09 | Karta dokunma | Doğru bölüm açılır | FR-12 |
| T10 | Rozet: 0, 3, 120, hata, çıkış, geç gelen cevap | İş kuralları 3-5 | FR-42 |
| T11 | 360, 599, 600, 800 ve 1000 dp | Doğru menü türü ve sütun sayısı, taşma yok | NFR-05 |
| T12 | 360 dp'de %130 yazı | Taşma yok | NFR-05 |
| T13 | Parola ekranında geri düğmesinin ipucu | "Geri" | Ortak |
| T14 | "Diğer": parola ekranı ve çıkış | Parola ekranı açılır; çıkışta giriş ekranı | FR-05, FR-08 |
| T15 | Kayıt değişti, sonra ana sayfaya dönüldü (sekmeden ve üstte açılan formdan); iki değişiklik; değişiklik yok | Bir istek, yeni sayı / bir istek / istek yok | FR-10, FR-11, NFR-02 |
| T16 | Kendiliğinden yenileme hata aldı; yükleme sürerken kayıt değişti | Eski sayı, mesaj yok, sonraki dönüşte yeniden istek / ikinci istek | NFR-02, NFR-04 |
| T17 | Android geri tuşu: sekme kökü × 3 rol, telefon ve tablet; detay, form ve "Diğer" bölümü açıkken | Ana sayfa, orada çıkış / önce üstteki kapanır, form onayı korunur | FR-09, NFR-08 |

**Emülatörde, bulut backend'iyle** (parolaları kullanıcı girer)

| No | Senaryo | Kabul kriteri |
|---|---|---|
| E1 | Üç rolle giriş; menü ve "Diğer" satırları | AC-05 |
| E2 | Üç rolün ana sayfasında buluttan gelen sayılar | FR-10, FR-11 |
| E3 | Kartlara dokunma, geri dönme | FR-12 |
| E4 | Okunmamış rozeti | FR-42 |
| E5 | İnternet kapalıyken yenileme ve uygulamayı açma, sonra "Tekrar dene" | AC-14'ün ana sayfa kısmı |
| E6 | Emülatör tablet genişliğindeyken yan ray ve sütunlar | NFR-05 |

**Gerçek ortamda denenemeyebilecekler:** boş durum (demo hesapların kaydı var) ve 99'dan büyük rozet. Bunlar otomatik testle denenir.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `core/permissions.dart` | `AppSection`, bölümün gerektirdiği yetki, role göre alt menü ve "Diğer" listesi. Flutter'a bağımlı değildir |
| `core/app_menu.dart` | Bölümün görünen adı, ikonu ve rotası |
| `core/app_router.dart` | Sekmeler (`StatefulShellRoute`), tam ekran sayfalar, `redirect`'e rol kontrolü |
| `models/dashboard_summary.dart` | `MySummary`, `OrgSummary` |
| `repositories/report_repository.dart` | `/reports/me` ve `/reports/overview` |
| `repositories/notification_repository.dart` | `/notifications/unread-count`; diğer uçlar Adım 11'de eklendi (`notifications.md`) |
| `providers/dashboard_provider.dart` | Ana sayfanın durumu (ekran ömürlü); kayıt değişikliklerini dinler, görünürken yeniler |
| `providers/notification_badge_provider.dart` | Okunmamış sayısı (genel); oturumu dinler |
| `widgets/app_scaffold.dart` | Alt menü veya yan ray |
| `screens/home/`, `screens/more/` | Ana sayfa ve kartı; "Diğer" sayfası |
| `screens/coming_soon_screen.dart` | Boş bölüm sayfası; son modül yazılınca Adım 13'te silindi |

- Yeni paket yalnızca `flutter_localizations` (Flutter SDK'sının parçası). Uygulama dili Türkçe olarak sabittir; telefonun dili
  İngilizce olsa da hazır metinler ("Back" gibi) Türkçe görünür.
- Sütun eşikleri `AppSizes` içinde tanımlanır, ekranda sayı yazılmaz.
