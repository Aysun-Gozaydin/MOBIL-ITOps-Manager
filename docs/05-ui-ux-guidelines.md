# UI/UX Kuralları

> En az 15 ekran, navigasyon akışı ve tasarım kuralları.

**Durum:** Onaylandı · **Tarih:** 2026-12-16 · **Karşıladığı isterler:** R05, R06, R07, R08, R16
(bkz. `07-requirements-checklist.md`)

**Kararlar (2026-12-16):** Material 3 · indigo (lacivert) tohum renk · telefonda alt menü, tablette yan ray ·
açık / koyu / sistem teması (FR-54).

## Ekran listesi

Hoca en az 15 ekran istiyor; plan **27 + 2** ekran: 27'si kesin, 28 ve 29 zaman kalırsa. Numaralar `07-requirements-checklist.md` bölüm 3 ve `02` ile aynıdır.
Roller: A = `ADMIN`, B = `IT_STAFF`, Ç = `EMPLOYEE`.

| # | Ekran | Rota | Amaç | Roller | Gereksinimler |
|---|---|---|---|---|---|
| 1 | Giriş | `/login` | E-posta ve parolayla giriş; süre dolunca açıklama mesajı | Girişsiz | FR-01, FR-06, FR-07 |
| 2 | Kayıt | `/register` | Kayıt başvurusu; sonrasında "yönetici onayından sonra giriş" bilgisi | Girişsiz | FR-02, FR-03 |
| 3 | Parola değiştirme | `/change-password` | Zorunlu (geçici parola) veya isteğe bağlı parola değişimi | Hepsi | FR-04, FR-05 |
| 4 | Ana sayfa (Dashboard) | `/home` | Role göre özet kartlar; karta dokununca ilgili liste | Hepsi (içerik role göre) | FR-09, FR-10, FR-11, FR-12, FR-42 |
| 5 | Cihaz listesi | `/assets` | Arama, durum ve kategori filtresi, sayfalı liste | A, B: tümü · Ç: kendi cihazları | FR-13, FR-14, FR-15, FR-63 |
| 6 | Cihaz detayı | `/assets/:id` | Teknik özellik, sahip, konum, garanti; durum ve konum değiştirme; yaşam döngüsü | Hepsi (Ç: kendi, fiyatsız) | FR-16, FR-19, FR-20, FR-21 |
| 7 | Cihaz ekle / düzenle | `/assets/new`, `/assets/:id/edit` | Cihaz formu; kategoriye göre teknik özellik alanları | A, B | FR-17, FR-18, FR-64 |
| 8 | Zimmet listesi | `/assignments` | Zimmetler; "yalnızca aktif" filtresi | A, B: tümü · Ç: kendi | FR-22, FR-23, FR-63 |
| 9 | Zimmet detayı | `/assignments/:id` | Zimmet bilgisi ve teslim onayı | Hepsi (Ç: kendi) | FR-23, FR-25 |
| 10 | Zimmet ver / iade / devir | `/assignments/new`, `/assignments/:id/return`, `/assignments/:id/transfer` | Tek form ekranı, üç kip | A, B | FR-24, FR-26, FR-27 |
| 11 | Talep listesi | `/tickets` | Arama; durum, öncelik ve "bana atanan" filtresi | Hepsi (Ç: kendi) | FR-28, FR-29, FR-63 |
| 12 | Talep detayı ve yorumlar | `/tickets/:id` | Açıklama, yorumlar, durum geçmişi; yorum yazma/silme; öncelik, atama, durum | Hepsi (işlemler role göre) | FR-31-FR-36 |
| 13 | Yeni talep | `/tickets/new` | Talep formu; Ç öncelik seçemez, yalnızca kendi cihazını seçer | Hepsi | FR-30, FR-64 |
| 14 | Bakım listesi | `/maintenance` | Bakımlar; gecikenler kırmızı etiketle ayrılır | A, B | FR-37 |
| 15 | Bakım detayı / formu | `/maintenance/new`, `/maintenance/:id` | Bakım planlama, durum değiştirme, maliyet ve parça girişi | A, B | FR-38, FR-39, FR-40, FR-64 |
| 16 | Bildirimler | `/notifications` | Kendi bildirimleri; okundu yapma, silme, ilgili kayda gitme | Hepsi | FR-41, FR-43, FR-44, FR-45, FR-63 |
| 17 | Raporlar | `/reports` | Cihaz, talep, bakım grafikleri; maliyet bölümü | A, B (maliyet yalnızca A) | FR-46, FR-47 |
| 18 | Kullanıcı listesi | `/users` | Kullanıcılar; "onay bekleyenler" filtresi | A, B (B salt okunur) | FR-48 |
| 19 | Kullanıcı detayı ve rol | `/users/:id`, `/users/new` | Onay/ret, rol değiştirme, pasifleştirme; çalışana hesap açma | A (B salt okunur) | FR-49-FR-52 |
| 20 | Profil | `/profile` | Kendi bilgileri; telefon güncelleme; parola değiştirmeye geçiş | Hepsi | FR-53, FR-05 |
| 21 | Ayarlar | `/settings` | Tema seçimi, uygulama sürümü, çıkış | Hepsi | FR-54, FR-08 |
| 22 | QR / barkod okutma | `/assets/scan` | Etiketi okutup cihazı bulma; elle yazma seçeneği | Hepsi (Ç: kendi) | FR-62 |
| 23 | Kategori listesi | `/categories` | Kategoriler, cihaz sayısı, bakım aralığı | A, B | FR-55 |
| 24 | Kategori ekle / düzenle | `/categories/new`, `/categories/:id/edit` | Ad, teknik özellik türü, bakım aralığı | A, B | FR-56 |
| 25 | Departman listesi | `/departments` | Aktif ve pasif departmanlar | A | FR-57 |
| 26 | Departman ekle / düzenle | `/departments/new`, `/departments/:id/edit` | Ad, açıklama; pasife alma ve yeniden açma | A | FR-58, FR-59 |
| 27 | Denetim kaydı | `/audit-logs` | Filtreli liste; satıra dokununca eski ve yeni değerler alttan açılır | A | FR-60, FR-61 |
| 28 | Arıza listesi *(zaman kalırsa)* | `/faults` | Arama, durum ve önem filtresi | A, B | FR-65 |
| 29 | Arıza ekle / düzenle *(zaman kalırsa)* | `/faults/new`, `/faults/:id` | Arıza açma; neden, yapılan işlem, sonuç | A, B | FR-66 |

**Ekran sayılmayan yardımcı sayfalar:** Açılış kontrolü (`/`, yalnızca yükleniyor göstergesi) ve "Diğer" menüsü
(`/more`, yalnızca bağlantı listesi). Denetim kaydının ayrıntısı da ayrı ekran
sayılmaz: tek kayıt ucu yoktur, değerler listeyle gelir. Hoca için sayılan 27 ekran, 1-27
numaralılardır; 28 ve 29 yalnızca yapılırsa sayılır.

## Navigasyon akışı

### Genel akış

```mermaid
flowchart TD
    Start(["Açılış kontrolü"]) -->|Oturum yok| Login["1 Giriş"]
    Start -->|Oturum var| Home
    Login -->|Hesabım yok| Register["2 Kayıt"]
    Register -->|Başvuru gönderildi| Login
    Login -->|Geçici parola| ChangePw["3 Parola değiştirme"]
    Login -->|Başarılı| Home["4 Ana sayfa"]
    ChangePw --> Home

    Home --> Assets["5 Cihazlar"]
    Home --> Tickets["11 Talepler"]
    Home --> Notif["16 Bildirimler"]
    Home --> More["Diğer menüsü"]

    Assets --> AssetDetail["6 Cihaz detayı"]
    Assets --> Scan["22 QR / barkod okutma"]
    Scan -->|Bulundu| AssetDetail
    Assets -->|A, B| AssetForm["7 Cihaz ekle/düzenle"]
    AssetDetail -->|A, B| AssetForm
    AssetDetail -->|A, B: Zimmetle| AssignForm

    Tickets --> TicketDetail["12 Talep detayı"]
    Tickets --> NewTicket["13 Yeni talep"]

    More --> Assign["8 Zimmetler"]
    Assign --> AssignDetail["9 Zimmet detayı"]
    Assign -->|A, B| AssignForm["10 Zimmet ver/iade/devir"]
    AssignDetail -->|A, B| AssignForm

    More -->|A, B| Maint["14 Bakımlar"]
    Maint --> MaintForm["15 Bakım detayı/formu"]
    More -->|A, B| Reports["17 Raporlar"]
    More -->|A, B| Users["18 Kullanıcılar"]
    Users --> UserDetail["19 Kullanıcı detayı"]

    More -->|A, B| Categories["23 Kategoriler"]
    Categories --> CategoryForm["24 Kategori ekle/düzenle"]
    More -->|A| Departments["25 Departmanlar"]
    Departments --> DepartmentForm["26 Departman ekle/düzenle"]
    More -->|A| Audit["27 Denetim kaydı"]

    More --> Profile["20 Profil"]
    Profile --> ChangePw
    More --> Settings["21 Ayarlar"]
    Settings -->|Çıkış| Login

    Notif -->|Bildirime dokun| TicketDetail
    Notif --> AssetDetail
    Notif -->|A, B| MaintForm
```

### Geçiş kuralları

- Alt menüdeki 4 sekme ve "Diğer" kök sayfalardır; aralarında geçiş geri yığınına (back stack) eklenmez.
  Her sekme kendi kaydırma konumunu korur.
- Liste → detay → form ileri gidiştir; Android geri tuşu ve sol üstteki geri oku bir önceki ekrana döner.
- Detay ve form ekranları menünün üstünde tam ekran açılır.
- Form kaydedilince form kapanır, önceki ekran yenilenir ve "Kaydedildi" SnackBar'ı gösterilir.
- Kaydedilmemiş değişiklik varken geri basılırsa "Değişiklikler kaybolacak" onayı istenir.
- Oturum süresi dolarsa (401) bütün yığın temizlenir ve giriş ekranı açılır (FR-07).
- Yetkisi olmayan bir adrese gidilirse (örnek: bildirimden `EMPLOYEE` için bakım) ana sayfaya yönlendirilir (R13).
- Parola değişimi zorunluyken parola ekranından başka ekrana geçilemez (FR-04).

## Role göre menü

Menü `lib/core/permissions.dart` içindeki tanımdan üretilir (`03-technical-architecture.md`). Telefonda alt menü,
tablette aynı öğelerle sol yan ray (NavigationRail) kullanılır.

### Alt menü (4 sekme + Diğer)

| Sekme | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| 1 | Ana sayfa | Ana sayfa | Ana sayfa |
| 2 | Cihazlar | Cihazlar | Cihazlarım |
| 3 | Talepler | Talepler | Taleplerim |
| 4 | Bildirimler (okunmamış rozeti) | Bildirimler (rozet) | Bildirimler (rozet) |
| 5 | Diğer | Diğer | Diğer |

### "Diğer" menüsünün içeriği

| Öğe | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Zimmetler | ✔ | ✔ | ✔ ("Zimmetlerim") |
| Bakımlar | ✔ | ✔ | ✖ |
| Raporlar | ✔ (maliyet dahil) | ✔ (maliyet yok) | ✖ |
| Kullanıcılar | ✔ ("onay bekleyen" sayısıyla) | ✔ (salt okunur) | ✖ |
| Kategoriler | ✔ | ✔ | ✖ |
| Departmanlar | ✔ | ✖ | ✖ |
| Denetim kaydı | ✔ | ✖ | ✖ |
| Profil | ✔ | ✔ | ✔ |
| Ayarlar | ✔ | ✔ | ✔ |

Ana sayfadaki kartlar da role göre değişir: `EMPLOYEE` kendi cihaz (aktif zimmet), açık talep ve toplam talep sayısını; `ADMIN` ve
`IT_STAFF` kurumdaki cihaz durumları, açık talepler, geciken ve yaklaşan bakımları görür (ayrıntı: `modules/dashboard.md`). Teslim onayı bekleyen zimmet varsa
`EMPLOYEE` ana sayfasının en üstünde uyarı kartı çıkar (FR-25).

## Renk, yazı tipi ve bileşenler

### Renkler

- **Tohum renk:** indigo `#283593`. Açık ve koyu temanın bütün renkleri `ColorScheme.fromSeed` ile bundan üretilir.
- Ekranda renk kodu yazılmaz; `Theme.of(context).colorScheme` ve `core/app_theme.dart` kullanılır.
- **Durum renkleri** yalnızca etiketlerde (`StatusChip`) kullanılır ve **her zaman yazıyla birlikte** gösterilir;
  renk tek başına anlam taşımaz (renk körlüğü).

| Anlam | Renk | Kullanıldığı değerler |
|---|---|---|
| Olumlu / tamam | Yeşil | Cihaz `AVAILABLE`, talep `RESOLVED`, bakım `COMPLETED`, hesap `ACTIVE` |
| Devam ediyor | Indigo (primary) | Cihaz `ASSIGNED`, talep `OPEN`, `IN_PROGRESS`, bakım `PLANNED`, `IN_PROGRESS` |
| Bekliyor / dikkat | Turuncu | Cihaz `IN_MAINTENANCE`, talep ve bakım `WAITING`, hesap `PENDING`, öncelik `HIGH` |
| Sorun | Kırmızı (`error`) | Cihaz `FAULTY`, öncelik `CRITICAL`, geciken bakım |
| Pasif / kapalı | Gri | Cihaz `RETIRED`, talep `CLOSED`, bakım `CANCELLED`, hesap `DISABLED`, öncelik `LOW` |

### Yazı

- Yazı tipi: sistemin varsayılanı (Android'de Roboto, iOS'ta San Francisco). Ek font paketi yok.
- Boyutlar yalnızca `Theme.of(context).textTheme` üzerinden: ekran başlığı `titleLarge`, kart başlığı `titleMedium`,
  gövde `bodyMedium`, ikincil bilgi `bodySmall`. Sabit `fontSize` yazılmaz.
- Telefonun yazı büyütme ayarına uyulur; ekranlar %130 büyütmede de taşmamalı.
- Metinler Türkçe, kısa ve eylem bildiren düğmeler: "Kaydet", "Zimmetle", "Talebi çöz". "Tamam/Submit" gibi belirsiz
  düğme adı kullanılmaz.

### Bileşenler

| Bileşen | Kural |
|---|---|
| Boşluk | 4'ün katları: 4, 8, 12, 16, 24. Ekran kenar boşluğu 16 |
| Köşe | Kart ve giriş alanları 12 |
| Dokunma alanı | En az 48 × 48 dp |
| Liste öğesi | `ListTile` / kart: başlık, alt satırda ikincil bilgi, sağda `StatusChip` |
| Arama ve filtre | Arama kutusu listenin üstünde, filtreler hemen altında. Etkin filtre görünür ve tek tek kaldırılır |
| Birincil işlem | Listede sağ altta `FloatingActionButton` (örnek: "Yeni talep"); formda en altta tam genişlik `FilledButton` |
| Geri bildirim | Başarı ve kısa hata: `SnackBar`. Silme ve geri alınamaz işlem (örnek: cihazı emekliye ayırma): onay diyaloğu (NFR-08). 409 çakışma mesajı: diyalog. Hatırlatma bildirimi silinirken "İş tamamlanmadıysa bu hatırlatma yeniden gelebilir" notu eklenir |
| Form | Hata alanın altında (NFR-03); zorunlu alan `*` ile; gönderilirken düğme kilitli ve içinde küçük gösterge |
| İkonlar | Yalnızca Material Icons |

## Loading / Error / Empty durumları

Veri çeken her ekran ortak `AsyncView` widget'ını kullanır (NFR-01). Böylece bütün ekranlarda davranış aynıdır.

| Durum | Ne zaman? | Görünüm |
|---|---|---|
| **Loading** | İlk yüklemede | Ortada `CircularProgressIndicator`. Liste yenilenirken (aşağı çekme) eski veri ekranda kalır, üstte yenileme göstergesi döner |
| **Error** | İstek başarısız | İkon + Türkçe mesaj (`03`'teki hata tablosu) + "Tekrar dene" düğmesi. Teknik ayrıntı yok (NFR-04) |
| **Empty** | İstek başarılı, liste boş | İkon + açıklama + varsa işlem düğmesi. Örnek: "Henüz talebiniz yok" + "Yeni talep" |
| **Data** | Veri var | Normal içerik |

Ek kurallar:

- Filtre veya arama sonucu boşsa farklı mesaj gösterilir: "Aramanızla eşleşen kayıt yok" + "Filtreleri temizle".
- Sonraki sayfa yüklenirken listenin altında küçük gösterge; sonraki sayfa hata verirse listenin altında "Tekrar dene".
- Form gönderimi sırasında ekran kilitlenmez, yalnızca düğme kilitlenir.
- Liste ekranları aşağı çekerek yenilenir (NFR-02); sayfalı olanlarda sonraki sayfa kendiliğinden yüklenir (NFR-09).
- İnternet yokken saklı liste varsa Error yerine liste ve üstünde "Çevrimdışı · Son güncelleme 25.12.2026 14:30" şeridi görünür;
  ekleme ve değiştirme düğmeleri kapalıdır (FR-63).
- Yükleniyor durumu 300 ms'den kısa sürerse göz kırpmasın diye gösterge hemen çıkmayabilir (isteğe bağlı iyileştirme).

## Responsive kurallar

İki genişlikte denenir (NFR-05): **360 dp** (küçük telefon) ve **800 dp** (tablet veya yatay telefon).
Genişlik `MediaQuery.sizeOf(context).width` ile okunur; eşik değeri `core/app_theme.dart` içinde tek yerde tanımlıdır.

| Konu | < 600 dp (telefon, 360 dp test) | ≥ 600 dp (tablet, 800 dp test) |
|---|---|---|
| Ana menü | Alt menü (`NavigationBar`) | Sol yan ray (`NavigationRail`) |
| Listeler | Tek sütun | Tek sütun, içerik en fazla 720 dp genişlikte ortalanır |
| Ana sayfa kartları | 2 sütun ızgara | 600-899 dp: 3 sütun, 900 dp ve üstü: 4 sütun |
| Formlar | Tam genişlik | En fazla 560 dp genişlikte ortalanır |
| Detay ekranları | Bölümler alt alta | Bölümler iki sütunda (örnek: cihaz bilgisi solda, zimmet/bakım geçmişi sağda) |
| Raporlar | Grafikler alt alta | Grafikler iki sütunda |
| Diyaloglar | Ekrana yakın genişlik | En fazla 480 dp |

Genel kurallar:

- Sabit genişlik ve yükseklik verilmez; `Expanded`, `Flexible`, `Wrap` kullanılır.
- Uzun metinler `maxLines` + `TextOverflow.ellipsis` ile kesilir; detay ekranında tamamı görünür.
- Formlar `SingleChildScrollView` içindedir; klavye açılınca alanlar kaymaz ve gizlenmez.
- Çentik ve sistem çubukları için `SafeArea` kullanılır.
- Dikey ve yatay ekranda kontrol edilir; her modül sonunda 360 dp ve 800 dp ekran görüntüsü alınır (R08).
