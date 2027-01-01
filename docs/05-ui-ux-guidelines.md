# UI/UX Kuralları

> En az 15 ekran, navigasyon akışı ve tasarım kuralları.

**Durum:** Onaylandı (2026-12-16); "Görsel tasarım dili" ve 30-34 numaralı ekranlar ve "Premium eki" onaylandı (2026-12-26) · **Karşıladığı isterler:** R05, R06, R07, R08, R16
(bkz. `07-requirements-checklist.md`)

**Kararlar (2026-12-16, 2026-12-26'da genişledi):** Material 3 · modül başına vurgu rengi · gömülü Inter yazı tipi · indigo (lacivert) tohum renk · telefonda alt menü, tablette yan ray ·
açık / koyu / sistem teması (FR-54).

## Ekran listesi

Hoca en az 15 ekran istiyor; uygulamada **32** ekran var: 1-27 ve 30-34. 28 ve 29 (arıza kaydı) kapsam dışıdır (karar 2026-12-28). Numaralar `07-requirements-checklist.md` bölüm 3 ve `02` ile aynıdır.
Roller: A = `ADMIN`, B = `IT_STAFF`, Ç = `EMPLOYEE`.

| # | Ekran | Rota | Amaç | Roller | Gereksinimler |
|---|---|---|---|---|---|
| 1 | Giriş | `/login` | E-posta ve parolayla giriş; süre dolunca açıklama mesajı | Girişsiz | FR-01, FR-06, FR-07 |
| 2 | Kayıt | `/register` | Kayıt başvurusu; sonrasında "yönetici onayından sonra giriş" bilgisi | Girişsiz | FR-02, FR-03 |
| 3 | Parola değiştirme | `/change-password` | Zorunlu (geçici parola) veya isteğe bağlı parola değişimi | Hepsi | FR-04, FR-05 |
| 4 | Ana sayfa (Dashboard) | `/home` | Role göre özet kartlar; karta dokununca ilgili liste | Hepsi (içerik role göre) | FR-09, FR-10, FR-11, FR-12, FR-42 |
| 5 | Cihaz listesi | `/assets` | Arama, durum ve kategori filtresi, sayfalı liste | A, B: tümü · Ç: kendi cihazları | FR-13, FR-14, FR-15, FR-63 |
| 6 | Cihaz detayı | `/assets/:id` | Teknik özellik, sahip, konum, garanti; durum ve konum değiştirme; yaşam döngüsü | Hepsi (Ç: kendi, fiyatsız) | FR-16, FR-19, FR-20, FR-21 |
| 7 | Cihaz ekle / düzenle | `/assets/new`, `/assets/:id/edit` | Cihaz formu; kategoriye göre teknik özellik alanları | A, B | FR-17, FR-18 |
| 8 | Zimmet listesi | `/assignments` | Zimmetler; aktif / geçmiş, "bana zimmetli" ve (Ç) "onay bekleyen" filtreleri | A, B: tümü · Ç: kendi | FR-22, FR-23, FR-63 |
| 9 | Zimmet detayı | `/assignments/:id` | Zimmet bilgisi ve teslim onayı | Hepsi (Ç: kendi) | FR-23, FR-25 |
| 10 | Zimmet ver / iade / devir | `/assignments/new`, `/assignments/:id/return`, `/assignments/:id/transfer` | Tek form ekranı, üç kip | A, B | FR-24, FR-26, FR-27 |
| 11 | Talep listesi | `/tickets` | Arama; durum filtresi (hepsi), öncelik ve "atanmamış" (A, B), "bana atanan" (B) | Hepsi (Ç: kendi) | FR-28, FR-29, FR-63 |
| 12 | Talep detayı ve yorumlar | `/tickets/:id` | Açıklama, yorumlar, durum geçmişi; yorum yazma/silme; öncelik, atama, durum | Hepsi (işlemler role göre) | FR-31-FR-36 |
| 13 | Yeni talep | `/tickets/new` | Talep formu; Ç öncelik seçemez, yalnızca kendi cihazını seçer | Hepsi | FR-30 |
| 14 | Bakım listesi | `/maintenance` | Bakımlar; geciken, yaklaşan ve durum süzgeçleri; gecikenler kırmızı "Gecikti" etiketiyle ayrılır | A, B | FR-37, FR-63 |
| 15 | Bakım detayı / formu | `/maintenance/new`, `/maintenance/:id`, `/maintenance/:id/edit` | Bakım planlama, durum değiştirme, maliyet ve parça girişi | A, B | FR-38, FR-39, FR-40 |
| 16 | Bildirimler | `/notifications` | Kendi bildirimleri; okundu yapma, silme ("Geri al" ile), ilgili kayda gitme (talep, cihaz veya bakım) | Hepsi | FR-41, FR-43, FR-44, FR-45, FR-63 |
| 17 | Raporlar | `/reports` | Cihazlar, Talepler, Bakım ve Maliyet sekmeleri; dokuz grafik | A, B (maliyet yalnızca A) | FR-46, FR-47 |
| 18 | Kullanıcı listesi | `/users` | Kullanıcılar; "onay bekleyenler" filtresi | A, B (B salt okunur) | FR-48 |
| 19 | Kullanıcı detayı ve rol | `/users/:id`, `/users/new` | Onay/ret, rol değiştirme, pasifleştirme; çalışana hesap açma | A (B salt okunur) | FR-49-FR-52 |
| 20 | Profil | `/profile` | Kendi bilgileri ve birimi; telefon güncelleme; parola değiştirmeye geçiş | Hepsi | FR-53, FR-05 |
| 21 | Ayarlar | `/settings` | Tema seçimi, Yardım, tanıtım ve Hakkında'ya geçiş, çıkış | Hepsi | FR-54, FR-08, FR-68 - FR-70 |
| 22 | QR / barkod okutma | `/assets/scan` | Etiketi okutup cihazı bulma; elle yazma seçeneği | Hepsi (Ç: kendi) | FR-62 |
| 23 | Kategori listesi | `/categories` | Kategoriler, cihaz sayısı, bakım aralığı | A, B | FR-55 |
| 24 | Kategori ekle / düzenle | `/categories/new`, `/categories/:id/edit` | Ad, teknik özellik türü, bakım aralığı | A, B | FR-56 |
| 25 | Departman listesi | `/departments` | Aktif ve pasif departmanlar | A | FR-57 |
| 26 | Departman ekle / düzenle | `/departments/new`, `/departments/:id/edit` | Ad, açıklama; pasife alma ve yeniden açma | A | FR-58, FR-59 |
| 27 | Denetim kaydı | `/audit-logs` | Filtreli liste; satıra dokununca eski ve yeni değerler alttan açılır | A | FR-60, FR-61 |
| 28 | Arıza listesi *(kapsam dışı)* | `/faults` | Arama, durum ve önem filtresi | A, B | FR-65 |
| 29 | Arıza ekle / düzenle *(kapsam dışı)* | `/faults/new`, `/faults/:id` | Arıza açma; neden, yapılan işlem, sonuç | A, B | FR-66 |
| 30 | Açılış | `/` | Uygulama kimliği; sunucu ve oturum kontrolünün durumu | Girişsiz | FR-06, FR-67 |
| 31 | Tanıtım | `/intro` | İlk açılışta bir kez gösterilen üç sayfa | Girişsiz; Yardım'dan hepsi | FR-68 |
| 32 | Yardım | `/help` | Role göre sık sorulan sorular | Hepsi (içerik role göre) | FR-69 |
| 33 | Hakkında | `/about` | Sürüm, proje bilgisi, açık kaynak lisansları | Hepsi | FR-70 |
| 34 | Genel arama | `/search` | Cihaz, talep, zimmet ve bakımda tek kutudan arama | A, B | FR-71 |

**Ekran sayılmayan yardımcı sayfalar:** "Diğer" menüsü (`/more`, yalnızca bağlantı listesi) ve Flutter'ın hazır
lisans sayfası. Denetim kaydının ayrıntısı da ayrı ekran sayılmaz: tek kayıt ucu yoktur, değerler listeyle gelir. Açılış, Adım 8.5'e
kadar yalnızca göstergeydi ve sayılmıyordu; kendi tasarımı ve dört durumu olunca sayıldı. 28 ve 29 yapılmadığı için sayılmaz.

30-33 numaralı ekranlar backend verisi göstermez; metinleri arayüzün parçasıdır, mock veri değildir (gerekçe:
`modules/design-system.md`). Bu dördü hiç sayılmasa da 28 kesin ekran kalır ve 15 şartı sağlanır.

## Navigasyon akışı

### Genel akış

```mermaid
flowchart TD
    Start["30 Açılış"] -->|Oturum yok, ilk açılış| Intro["31 Tanıtım"]
    Intro --> Login["1 Giriş"]
    Start -->|Oturum yok| Login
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
    Home -->|A, B| Search["34 Genel arama"]
    Search --> AssetDetail
    Search --> TicketDetail
    Search --> AssignDetail
    Search --> MaintForm

    Assets --> AssetDetail["6 Cihaz detayı"]
    Assets --> Scan["22 QR / barkod okutma"]
    Scan -->|Bulundu| AssetDetail
    Assets -->|A, B| AssetForm["7 Cihaz ekle/düzenle"]
    AssetDetail -->|A, B| AssetForm
    AssetDetail -->|A, B: Zimmetle, İade al| AssignForm
    AssetDetail --> AssignDetail
    AssignDetail --> AssetDetail

    Tickets --> TicketDetail["12 Talep detayı"]
    Tickets --> NewTicket["13 Yeni talep"]

    More --> Assign["8 Zimmetler"]
    Assign --> AssignDetail["9 Zimmet detayı"]
    Assign -->|A, B: Zimmetle| AssignForm["10 Zimmet ver/iade/devir"]
    AssignDetail -->|A, B: İade al, Devret| AssignForm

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
    More --> Help["32 Yardım"]
    Help -->|Tanıtımı yeniden göster| Intro
    More --> About["33 Hakkında"]

    Notif -->|Bildirime dokun| TicketDetail
    Notif --> AssetDetail
    Notif -->|A, B| MaintForm
```

### Geçiş kuralları

- Alt menüdeki 4 sekme ve "Diğer" kök sayfalardır; aralarında geçiş geri yığınına (back stack) eklenmez.
  Her sekme kendi kaydırma konumunu korur.
- **Android geri tuşu (2026-12-27):** açık diyalog, panel, detay veya form varsa önce o kapanır (formdaki kaydedilmemiş değişiklik onayı
  geçerlidir). Bir sekmenin kök sayfasındayken Ana sayfa sekmesine dönülür; Ana sayfadayken uygulamadan çıkılır. Çıkışta ek mesaj
  gösterilmez, Android'in kendi davranışıdır.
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
| Yardım | ✔ | ✔ | ✔ |
| Hakkında | ✔ | ✔ | ✔ |

Genel arama menüde değil, `ADMIN` ve `IT_STAFF` ana sayfasının başlığındaki arama çubuğundadır.

Ana sayfadaki kartlar da role göre değişir: `EMPLOYEE` kendi cihaz (aktif zimmet), açık talep ve toplam talep sayısını; `ADMIN` ve
`IT_STAFF` kurumdaki cihaz durumları, aktif zimmet, açık talepler, geciken ve yaklaşan bakımları görür (ayrıntı: `modules/dashboard.md`). Teslim onayı bekleyen zimmet varsa
`EMPLOYEE` ana sayfasının en üstünde uyarı kartı çıkar (FR-25).

## Görsel tasarım dili

2026-12-26'da eklendi (NFR-11 - NFR-13). Değerler burada, bileşenlerin davranışı ve testleri `modules/design-system.md` içindedir.
Kontrastlar WCAG 2 formülüyle, Flutter'ın gerçek tema renkleri üzerinden hesaplandı ve **aşağı** yuvarlandı. AA sınırı: normal yazı
4,5:1, ikon ve büyük yazı 3:1.

### Modül renkleri

**Açık tema** (zemin `#F2F3FC`, 2027-01-01)

| Modül | Vurgu | Üstüne yazı | Beyaz / vurgu | Vurgu / en koyu yüzey | Yumuşak zemin | Zemin yazısı | Zemin yazısı / zemin |
|---|---|---|---|---|---|---|---|
| Genel (ana sayfa, profil, auth) | `#283593` | `#FFFFFF` | 10,39 | 8,03 | `#DFE0FF` | `#3B4279` | 7,24 |
| Cihazlar | `#0F56A8` | `#FFFFFF` | 7,19 | 5,56 | `#D6E4FF` | `#0B3C7A` | 8,44 |
| Talepler | `#7B1FA2` | `#FFFFFF` | 8,20 | 6,34 | `#F3DDFB` | `#551472` | 9,56 |
| Zimmet | `#00695C` | `#FFFFFF` | 6,61 | 5,11 | `#CDEDE7` | `#004D43` | 7,87 |
| Bakım (arıza dahil) | `#8D4B00` | `#FFFFFF` | 6,69 | 5,17 | `#FFE2C7` | `#663600` | 8,10 |
| Raporlar | `#AD1457` | `#FFFFFF` | 6,96 | 5,38 | `#FFD9E5` | `#7D0C3D` | 8,18 |
| Yönetim (kullanıcı, kategori, departman, denetim) | `#455A64` | `#FFFFFF` | 7,24 | 5,60 | `#DCE5EA` | `#2C3C44` | 8,94 |

**Koyu tema** (zemin `#11121B`, 2027-01-01)

| Modül | Vurgu | Üstüne yazı | Yazı / vurgu | Vurgu / en açık yüzey | Yumuşak zemin | Zemin yazısı | Zemin yazısı / zemin |
|---|---|---|---|---|---|---|---|
| Genel | `#BCC2FF` | `#242B61` | 7,71 | 7,24 | `#3B4279` | `#DFE0FF` | 7,24 |
| Cihazlar | `#A6C8FF` | `#00315F` | 7,68 | 7,25 | `#12457F` | `#D6E4FF` | 7,51 |
| Talepler | `#E5B5F7` | `#43105C` | 8,37 | 7,23 | `#5D2478` | `#F3DDFB` | 8,31 |
| Zimmet | `#84D5C8` | `#00372F` | 7,76 | 7,26 | `#005047` | `#CDEDE7` | 7,53 |
| Bakım (arıza dahil) | `#FFB871` | `#4A2800` | 7,74 | 7,26 | `#693C00` | `#FFE2C7` | 7,54 |
| Raporlar | `#FFB0C9` | `#5E0A2F` | 7,88 | 7,24 | `#7F1D45` | `#FFD9E5` | 7,53 |
| Yönetim | `#B4C9D4` | `#1F333C` | 7,66 | 7,21 | `#364A54` | `#DCE5EA` | 7,25 |

"En koyu / en açık yüzey" en kötü durumdur (`surfaceContainerHighest`); kart ve sayfa zemininde kontrast daha yüksektir.

**Gradyan** (başlık kartı, iki temada aynı, üstündeki yazı beyaz)

| Modül | Başlangıç → bitiş | Beyazın kontrastı |
|---|---|---|
| Genel | `#283593` → `#3949AB` | 10,39 → 7,80 |
| Cihazlar | `#1565C0` → `#0D47A1` | 5,75 → 8,63 |
| Talepler | `#7B1FA2` → `#4A148C` | 8,20 → 11,86 |
| Zimmet | `#00695C` → `#004D40` | 6,61 → 9,83 |
| Bakım | `#8D4B00` → `#663600` | 6,69 → 10,03 |
| Raporlar | `#AD1457` → `#7D0C3D` | 6,96 → 10,54 |
| Yönetim | `#455A64` → `#263238` | 7,24 → 13,15 |

**Diğer çiftler**

| Çift | Açık | Koyu |
|---|---|---|
| Ana yazı / zemin | 16,29 | 14,32 |
| İkincil yazı / en kötü yüzey | 7,22 | 7,25 |
| Hata rengi / zemin | 6,14 | 10,90 |
| Durum etiketleri (beş ton), en düşük | 7,22 | 7,23 |

- Açık temada ana renk doğrudan `#283593` olarak verilir. `ColorScheme.fromSeed` tek başına daha soluk `#535A92` üretir.
- **Hesabın değiştirdiği renk:** cihazlar için ilk seçilen `#1565C0`, koyu yüzeyde 4,44'te kaldı; `#0F56A8` yapıldı.
- Modül rengi yer gösterir, durum rengi olayı anlatır; ikisi birbirinin yerine kullanılmaz. Bakım kahvesi ile "dikkat" turuncusu
  yakındır, bu yüzden durum her zaman ikon ve yazıyla gelir.

**Grafik renkleri** (Adım 12, `modules/reporting.md`)

| Kullanım | Açık | Koyu |
|---|---|---|
| Tek seri, birinci seri | `#AD1457` | `#E0628F` |
| İkinci seri | `#0F56A8` | `#3D8BD9` |

Renk körlüğünde ayrım (ΔE) açıkta 13,9, koyuda 11,3; kart yüzeyine kontrast en az 3:1. Durum sayan grafikler durum etiketlerinin tonlarını kullanır.
Her değer yazıyla da görünür, renk tek başına bilgi taşımaz.

### Tipografi

Yazı tipi **Inter 4.1** (SIL Open Font License 1.1), uygulamanın içindedir. Üç kalınlık: 400, 600, 700 (toplam 1,25 MB). Türkçe
harflerin ve `₺` işaretinin üç dosyada da bulunduğu denetlendi (2026-12-26).

| Rol | `textTheme` | Boyut / satır | Kalınlık | Kullanım |
|---|---|---|---|---|
| Büyük sayı | `headlineLarge` | 36 / 44 | 700, sabit genişlikli rakam | Ana sayfa kartı (2027-01-01'de büyüdü) |
| Sayı | `headlineMedium` | 28 / 36 | 700, sabit genişlikli rakam | Diğer büyük sayılar |
| Başlık | `titleLarge` | 22 / 28 | 700 | Ekran ve başlık kartı |
| Alt başlık | `titleMedium` | 16 / 24 | 600 | Bölüm ve liste satırı |
| Küçük başlık | `titleSmall` | 14 / 20 | 600 | Kart başlığı |
| Gövde | `bodyMedium` | 14 / 20 | 400 | Metin |
| İkincil | `bodySmall` | 12 / 16 | 400 | Tarih, yardımcı bilgi |
| Etiket | `labelMedium`, `labelLarge` | 12 / 16, 14 / 20 | 600 | Durum etiketi, düğme |

### Boşluk, köşe ve gölge

| Değişken | Değer | Kullanım |
|---|---|---|
| `xs` | 4 | Yalnızca bir bileşenin içinde (ikon ile yazı arası). Izgaranın tek yarım adımıdır |
| `sm` | 8 | Yakın öğeler |
| `row` | 12 | Yalnızca liste satırı kartının içi (2027-01-01) |
| `lg` | 16 | Ekran kenarı, kart içi, kartlar arası |
| `xl` | 24 | Bölümler arası |
| `xxl` | 32 | Büyük bölüm, boş durum |
| `xxxl` | 48 | Çizim çevresi; en küçük dokunma alanı da 48'dir |
| `radius` | 16 | Kart, giriş alanı, düğme, panel, diyalog |
| `radiusFull` | Tam yuvarlak | Yalnızca etiket, çip, avatar |

12'lik `md` ızgaraya uymadığı için kaldırılır. Gölge üç seviyedir:

| Seviye | Değer | Kullanım |
|---|---|---|
| 0 | Gölge yok, 1 dp ince çerçeve | Liste satırı ve kart |
| 1 | 0 2 8, siyah %8 | Başlık kartı |
| 2 | 0 8 24, siyah %16 | FAB. Alt panel ve diyalog karartılmış zeminde açıldığı için ayrıca gölge almaz |

Koyu temada gölge görünmez; seviye yüzey tonuyla ayrılır.

**Premium ekiyle değişir:** kartın çerçevesi kalkar, aşağıdaki katmanlı gölge gelir.

### Hareket

| Değişken | Süre | Kullanım |
|---|---|---|
| `short` | 200 ms | Seçim, çip, renk değişimi, içeriğin iskeletin yerine gelmesi |
| `medium` | 300 ms | Sayfa geçişi, Hero, alt panel |
| `long` | 350 ms | Sayının artması |

Eğri: `easeOutCubic`. İskeletin ışığı geçiş değil, döngüdür (1200 ms). Telefonda animasyonlar kapalıysa süreler 0 olur ve ışık durur.

### Bileşen listesi

`GradientHeader` · `ModuleBadge` · `InitialsAvatar` · `StatusChip` (ikonlu) · `AppSkeleton` · `AppIllustration` · `StatusMessage` ·
`AnimatedCount` · `ModuleFab` · `showAppSheet` · `showUndoMessage` · `AppHaptics` · `AppRefresh` · `AppTimeline` · `SectionCard`

### Premium eki (2026-12-26)

Büyük firma uygulamalarının yalnızca kalite ilkeleri alınır: derinlik, tek bakışta bilgi, parmağın altında iş. Marka, logo, renk veya
ekran düzeni kopyalanmaz. Bu bölüm yukarıdaki tablolarla çelişirse bu bölüm geçerlidir.

**Yüzey ve gölge**

| Öğe | Açık tema | Koyu tema |
|---|---|---|
| Kart | Çerçevesiz, beyaz (`surfaceContainerLowest`), iki katmanlı, koyu indigo (`#1A237E`) gölge: 0 1 3 %8 + 0 6 16 %8 | Gölge yok, bir ton açık yüzey (`surfaceContainerHigh`) |
| Arama çubuğu | Kart ile aynı yüzey, 0 8 24 siyah %12, tam yuvarlak, yükseklik 56 | `surfaceContainerHighest`, gölge yok |
| Liste satırı | Kart yüzeyi, köşe 16, gölge yok; satırlar 8 boşlukla ayrılır | Aynı, `surfaceContainerHigh` |
| Alt işlem çubuğu | Üst kenarda 0 -2 12 siyah %6 | `surfaceContainer` |

**Başlıkta ışık:** gradyanın sağ üstünde beyaz, %8'den %0'a inen radial geçiş. En parlak noktada beyaz yazının kontrastı:

| Genel | Cihazlar | Talepler | Zimmet | Bakım | Raporlar | Yönetim |
|---|---|---|---|---|---|---|
| 8,38 | 5,98 | 6,94 | 5,55 | 5,62 | 6,14 | 5,91 |

**Cihaz türü renkleri** (liste satırındaki ikon kutusu)

| Tür (`specType`) | İkon | Açık zemin / ikon | Kontrast | Koyu zemin / ikon | Kontrast |
|---|---|---|---|---|---|
| `COMPUTER` | `computer` | `#D6E4FF` / `#0B3C7A` | 8,44 | `#12457F` / `#D6E4FF` | 7,51 |
| `NETWORK` | `router` | `#C9EEF5` / `#00424F` | 9,00 | `#00505F` / `#C9EEF5` | 7,36 |
| `MONITOR` | `monitor` | `#E6DEFF` / `#43307A` | 8,36 | `#53418C` / `#E6DEFF` | 6,49 |
| `PRINTER` | `print` | `#DDEBC8` / `#304A12` | 7,94 | `#3E5A1C` / `#DDEBC8` | 6,25 |
| `NONE` | `devices` | `#E4E1E9` / `#46464F` | 7,22 | `#34343A` / `#C7C5D0` | 7,25 |

Renk kategori adından değil türünden gelir: kategorileri kullanıcı ekler, adları önceden bilinemez; tür ise backend'de beş sabit
değerdir. Dizüstü, masaüstü ve sunucu aynı türdedir ve aynı renkte görünür; adları ayrıntı satırında yazar.

**Rötuşlar (2026-12-26)**

- **Başlık çubuğu:** ana sayfa, giriş ve kayıtta yoktur; başlık kartı güvenli alanın hemen altından başlar. Sayfa adı yalnızca ekran
  okuyucu içindir. Diğer sayfalarda başlık çubuğu sürer.
- **Durum kartları:** ikon kutusu durum etiketinin rengini alır. Kontrast (açık / koyu): Müsait 7,23 / 7,23 · Zimmetli 7,25 / 7,25 ·
  Bakımda 7,23 / 7,23 · Arızalı 7,24 / 7,24. "Toplam cihaz" modül renginde kalır.
- **İstatistik kartı:** ayrı ünlem ve bağlantı yazısı yoktur; kartın tamamı dokunulur, sağ altta 16 dp ok bunu gösterir.
- **Durum ikonları ve arama:** talep durumlarının kendi ikonu vardır, üçgen uyarı yalnızca sorun bildirir; bütün arama kutuları tek
  bileşendir (`modules/design-system.md` "Durum etiketleri", "Arama çubuğu").
- **Giriş ve kayıt:** marka alanında 96 dp işaret, uygulama adı ve karşılama cümlesi ortalanır.

**Hareket**

| Olay | Süre | Davranış |
|---|---|---|
| Basma | 200 ms | Öğe %97'ye küçülür, bırakınca geri döner |
| Başarı onayı | 350 ms | Mesajdaki onay işareti çizilir, hafif titreşim |

**Çizimler:** renkli büyük daire kalkar (2027-01-01: boş durum ve sonuçsuz aramada modül renginde daire ve büyük ikon vardır, `modules/design-system.md` "Görsel güzelleştirme"). 2 dp kalınlıkta, uçları yuvarlak çizgiler; ana çizgi ikincil yazı renginde, tek bir ayrıntı
modül renginde (hatada hata renginde). Arkada renkli daire yoktur; şekillerin içi yalnızca nötr yüzey tonuyla dolar. Bu tonun doygunluğu
koyu temada en fazla %15'tir (HSL), böylece çizim karanlıkta parlamaz.

**Avatar:** baş harflerin kontrastı en az 4,5:1. Normal zeminde iki temada da 7,24; gradyan başlıkta avatar beyaz, harfler modül
renginde olur (genel modülde 10,39).

**İkonlar:** tek set, **Material Symbols Rounded** (Google, Apache 2.0), 400 kalınlık. Seçili menü öğesi aynı ikonun dolu halidir.

## Renk, yazı tipi ve bileşenler

### Renkler

- **Tohum renk:** indigo `#283593`. Zemin, yazı ve hata renkleri `ColorScheme.fromSeed` ile bundan üretilir;
  modül renkleri yukarıdaki tablodan gelir.
- Ekranda renk kodu yazılmaz; `Theme.of(context).colorScheme` ve `core/app_theme.dart` kullanılır.
- **Durum renkleri** yalnızca etiketlerde (`StatusChip`) kullanılır ve **her zaman yazıyla birlikte** gösterilir;
  renk tek başına anlam taşımaz (renk körlüğü).

| Anlam | Renk | Kullanıldığı değerler |
|---|---|---|
| Olumlu / tamam | Yeşil | Cihaz `AVAILABLE`, talep `RESOLVED`, bakım `COMPLETED`, hesap `ACTIVE` |
| Devam ediyor | Indigo (primary) | Cihaz `ASSIGNED`, talep `OPEN`, `IN_PROGRESS`, bakım `PLANNED`, `IN_PROGRESS`, öncelik `MEDIUM` |
| Bekliyor / dikkat | Turuncu | Cihaz `IN_MAINTENANCE`, talep ve bakım `WAITING`, hesap `PENDING`, öncelik `HIGH` |
| Sorun | Kırmızı (`error`) | Cihaz `FAULTY`, öncelik `CRITICAL`, geciken bakım |
| Pasif / kapalı | Gri | Cihaz `RETIRED`, talep `CLOSED`, bakım `CANCELLED`, hesap `DISABLED`, öncelik `LOW` |

Öncelik etiketi (`PriorityChip`) durum etiketinden ikonuyla ayrılır: Düşük `keyboard_arrow_down`, Orta `drag_handle`, Yüksek
`keyboard_arrow_up`, Kritik `keyboard_double_arrow_up`.

### Yazı

- Yazı tipi: uygulamaya gömülü Inter; ağdan indirilmez, font paketi kullanılmaz.
- Boyutlar yalnızca `Theme.of(context).textTheme` üzerinden: ekran başlığı `titleLarge`, kart başlığı `titleMedium`,
  gövde `bodyMedium`, ikincil bilgi `bodySmall`. Sabit `fontSize` yazılmaz.
- Telefonun yazı büyütme ayarına uyulur; ekranlar %130 büyütmede de taşmamalı (%200'de de taşmadığı testlidir).
  Büyük yazıda liste satırının alt yazısı kesilmez, satır uzar.
- Metinler Türkçe, kısa ve eylem bildiren düğmeler: "Kaydet", "Zimmetle", "Talebi çöz". "Tamam/Submit" gibi belirsiz
  düğme adı kullanılmaz.

### Bileşenler

| Bileşen | Kural |
|---|---|
| Boşluk, köşe, gölge | "Görsel tasarım dili" tablolarındaki değişkenler; ekranda sayı yazılmaz |
| Dokunma alanı | En az 48 × 48 dp |
| Ekran okuyucu | Dokunulan her öğenin türü söylenir: kart, satır ve arama çubuğu `Pressable` ile kurulur, "düğme" diye okunur. Aynı yazı iki kez okunmaz; adın yanındaki avatar `ExcludeSemantics` içindedir |
| Liste öğesi | Solda `ModuleBadge`, başlık, alt satırda ikincil bilgi, sağda ikonlu `StatusChip` |
| Arama ve filtre | Arama kutusu listenin üstünde, filtreler alttan açılan panelde. Etkin filtre çip olarak görünür ve tek tek kaldırılır |
| Birincil işlem | Listede sağ altta modül renginde `ModuleFab` (örnek: "Yeni talep"); formda en altta tam genişlik `FilledButton` |
| Geri bildirim | Başarı ve kısa hata: `SnackBar`, yüzen düğmesi olan sekmede düğmenin üstünde; backend'in geri alabildiği işlemde "Geri al" düğmesiyle. Silme ve geri alınamaz işlem (örnek: yorum silme, cihazı emekliye ayırma): onay diyaloğu (NFR-08). Bildirim silmede onay yerine "Geri al" vardır; istek 6 saniye sonra gider (`modules/notifications.md`). 409 çakışma mesajı: diyalog. Hatırlatma bildirimi silinirken "İş tamamlanmadıysa bu hatırlatma yeniden gelebilir" notu eklenir |
| Form | Hata alanın altında (NFR-03); zorunlu alan `*` ile; gönderilirken düğme kilitli ve içinde küçük gösterge |
| İkonlar ve çizimler | Material Symbols Rounded ve kodla çizim; başka görsel eklenmez |

## Loading / Error / Empty durumları

Veri çeken her ekran ortak `AsyncView` widget'ını kullanır (NFR-01). Böylece bütün ekranlarda davranış aynıdır.

| Durum | Ne zaman? | Görünüm |
|---|---|---|
| **Loading** | İlk yüklemede | Gelecek içeriğin biçiminde iskelet (`AppSkeleton`). Liste yenilenirken (aşağı çekme) eski veri ekranda kalır, üstte yenileme göstergesi döner |
| **Error** | İstek başarısız | Çizim + Türkçe mesaj (`03`'teki hata tablosu) + "Tekrar dene" düğmesi. Teknik ayrıntı yok (NFR-04) |
| **Empty** | İstek başarılı, liste boş | Çizim + ne yapılacağını söyleyen açıklama + varsa işlem düğmesi. Örnek: "Henüz talebiniz yok" + "Yeni talep" |
| **Data** | Veri var | Normal içerik |

Ek kurallar:

- Filtre veya arama sonucu boşsa farklı mesaj gösterilir: "Aramanızla eşleşen kayıt yok" + "Filtreleri temizle".
- Sonraki sayfa yüklenirken listenin altında küçük gösterge; sonraki sayfa hata verirse listenin altında "Tekrar dene".
- Form gönderimi sırasında ekran kilitlenmez, yalnızca düğme kilitlenir.
- Liste ekranları aşağı çekerek yenilenir (NFR-02); sayfalı olanlarda sonraki sayfa kendiliğinden yüklenir (NFR-09).
  Sonraki sayfa beklenirken liste yenilenirse sayfa yeniden istenir; yenileme başarısızsa altta hata ve "Tekrar dene" çıkar.
- İnternet yokken saklı liste varsa Error yerine liste ve üstünde "Çevrimdışı · Son güncelleme 25.12.2026 14:30" şeridi görünür;
  ekleme ve değiştirme düğmeleri kapalıdır (FR-63). Ekleme düğmesi kaybolmaz: gri ve gölgesiz durur, yazısı okunur, ipucu nedenini söyler.
  Arama ve filtreler de kapalıdır (arama kutusu gri ve gölgesiz); aranan alanların ipucu yerine bunun nedeni yazar.
  QR simgesi soluktur ama basılır, nedenini kısa mesajla söyler.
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
