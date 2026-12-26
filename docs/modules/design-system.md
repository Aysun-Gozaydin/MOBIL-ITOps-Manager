# Modül: Tasarım Sistemi ve Ek Ekranlar

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-26 · **Adım:** 8.5 (temel), 14b (son cila turu) ·
**Gereksinimler:** FR-67 - FR-70, NFR-01, NFR-02, NFR-05, NFR-08, NFR-10 - NFR-13 · **İsterler:** R05, R06, R07, R08, R32

Renk, yazı, boşluk, gölge ve süre **değerleri** `05-ui-ux-guidelines.md` "Görsel tasarım dili" bölümündedir; burada tekrar
edilmez. Bu dosya bileşenlerin davranışını, ek ekranları, geçiş planını ve testleri tanımlar.

## Amaç ve kapsam

Bütün ekranların aynı görsel dili konuşması ve yeni ekranların hazır parçalardan kurulması. Büyük firmaların uygulamalarından
yalnızca kalite ilkeleri alınır; marka, logo, çizim veya ekran düzeni kopyalanmaz.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı |
|---|---|
| NFR-11 - NFR-13 | Tasarım değişkenleri, tema, hareket kuralları, ortak bileşenler |
| FR-67 | 30 Açılış ekranı |
| FR-68 | 31 Tanıtım (3 sayfa, bir kez) |
| FR-69 | 32 Yardım (role göre sık sorulan sorular) |
| FR-70 | 33 Hakkında (sürüm, lisanslar, proje bilgisi) |
| NFR-01 | İskelet yükleme, çizimli boş ve hata durumları |
| Geçiş | Adım 6-8 ekranlarının yeni sisteme taşınması |

**Bu adımda yapılmayacaklar**

- Backend değişmez. Mevcut ekranların iş kuralları, istekleri ve yetkileri değişmez; yalnızca görünümleri değişir.
- Genel arama (FR-71): Adım 13, `user-role-management.md`. Talep geçmişinin zaman çizelgesi (FR-31): Adım 9, `tickets.md`.
- Tema seçimi ekranı (FR-54): Adım 11. Bu adımda tema, telefonun ayarını izler.
- Uygulama ikonu, son animasyon ve boşluk incelikleri, tanıtım amaçlı ekran görüntüleri: Adım 14b "Son cila turu".

## Veri modelleri

Backend'den yeni veri gelmez. Yeni Dart sınıfları:

| Sınıf | Alanlar | Not |
|---|---|---|
| `ModuleColors` (`ThemeExtension`) | Modül başına `accent`, `onAccent`, `container`, `onContainer`, `gradient` | Değerler `05`'teki tablodan |
| `TimelineEntry` | `icon`, `title`, `details`, `time`, `actor?`, `tone` | Ortak zaman çizelgesinin satırı; hiçbir modülün modelini bilmez |
| `HelpTopic` | `question`, `answer`, `roles` | Sabit metin |
| `IntroPage` | `title`, `body`, `illustration` | Sabit metin |

Telefonda saklanan tek yeni değer: `intro_seen` (`bool`, `shared_preferences`). Kullanıcı bilgisi içermez, çıkışta silinmez.

**Mock veri kuralı (R09):** Tanıtım, Yardım ve Hakkında ekranlarındaki metinler uygulamanın kendi arayüz metnidir; düğme adı gibi
sabittir. Cihaz, talep, kişi veya sayı göstermezler ve backend'den gelmesi gereken bir verinin yerine geçmezler. Tanıtım
çizimlerinde de örnek kayıt veya sahte sayı bulunmaz. Bu yüzden kuralı bozmazlar.

## Kullanılan tablolar

Yok. Bu modül hiçbir tabloyu okumaz ve hiçbir tabloya yazmaz.

## Ekranlar ve davranışları

### Bileşenler

| Bileşen | Dosya | Davranış |
|---|---|---|
| `GradientHeader` | `widgets/gradient_header.dart` | Modül gradyanı üzerinde başlık, alt satır, isteğe bağlı avatar ve etiket. Yazı uzarsa kart uzar |
| `ModuleBadge` | `widgets/module_badge.dart` | Modülün `container` renginde kare zemin, `onContainer` renginde ikon. Listede ve detay başlığında aynı parça; Hero bunun üzerindedir |
| `InitialsAvatar` | `widgets/initials_avatar.dart` | Ad ve soyadın baş harfleri (Türkçe büyütme: `i` → `İ`). Ad boşsa kişi ikonu. Ekran okuyucuya ad okunur |
| `StatusChip` | mevcut, genişler | Renk + **ikon** + yazı. İkon her durum tonunda farklıdır |
| `AppSkeleton`, `SkeletonList`, `SkeletonDetail` | `widgets/skeleton.dart` | Gelecek içeriğin biçiminde gri kutular, üzerinden geçen ışık. Ekranda **tek** `AnimationController`. Ekran okuyucuya yalnızca "Yükleniyor" okunur |
| `AppIllustration` | `widgets/app_illustration.dart` | Kodla çizilen şekiller (`CustomPainter`) ve Material ikonundan kompozisyon. Türleri: boş, arama sonucu yok, çevrimdışı, hata, sunucu uyanıyor, tanıtım 1-3 |
| `StatusMessage` | mevcut, genişler | İkon yerine `AppIllustration`, altında başlık, **ne yapılacağını söyleyen** açıklama ve varsa düğme |
| `AnimatedCount` | `widgets/animated_count.dart` | 0'dan hedefe sayar; rakamlar sabit genişlikli (`tnum`), kart titremez. Yenilemede eski sayıdan yenisine gider. Ekran okuyucuya yalnızca son değer okunur |
| `ModuleFab` | `widgets/module_fab.dart` | Modül renginde FAB. `heroTag` modül adından gelir (gerekçe: iş kuralı 6) |
| `showAppSheet` | `widgets/app_sheet.dart` | Alttan açılan panel: tutamaç, başlık, kaydırılabilir içerik. Tablette en fazla 560 dp. Filtre ve işlem seçiminde kullanılır |
| `showUndoMessage` | `widgets/form_widgets.dart` | "Geri al" düğmeli snackbar (iş kuralı 4) |
| `AppHaptics` | `core/app_haptics.dart` | Seçim, başarı ve uyarı için üç ayrı titreşim; başka yerde `HapticFeedback` çağrılmaz |
| `AppRefresh` | `widgets/app_refresh.dart` | Aşağı çekip yenileme göstergesi, modül renginde |
| `AppTimeline` | `widgets/app_timeline.dart` | Dikey çizgi üzerinde ikonlu olaylar, `TimelineEntry` listesi alır. Cihaz yaşam döngüsü (FR-21) bununla yeniden yazılır; talep geçmişi (FR-31) ve bakım geçmişi (Adım 12) aynısını kullanır |
| `SectionCard` | `widgets/section_card.dart` | `screens/assets/widgets/` altından taşınır, davranışı değişmez |

### 30. Açılış (`/`)

Önceden yalnızca göstergeydi, ekran sayılmıyordu. Şimdi uygulamanın ilk ekranıdır: indigo gradyan üzerinde kodla çizilen işaret,
"ITOps Mobile" adı ve bağlantı durumu.

| Durum | Görünüm |
|---|---|
| Bağlanıyor | İşaret, ad, "Sunucuya bağlanılıyor..." |
| Uyanıyor (5 sn'den uzun) | "Sunucu uyanıyor, bu bir dakika kadar sürebilir", ilerleme çubuğu ve geçen saniye |
| Hata | Mevcut mesaj ve "Tekrar dene" |
| Ayar yok | Mevcut geliştirici açıklaması |

Kontrol biter bitmez geçilir; ekran güzel görünsün diye **bekletilmez**. Android'in ilk karesi (`launch_background.xml`) aynı indigo
olur, böylece açılışta beyaz parlama görünmez.

### 31. Tanıtım (`/intro`)

Oturum yoksa ve `intro_seen` yazılmamışsa girişten önce açılır. Yana kaydırılan üç sayfa, sayfa noktaları, "Atla" ve "İleri";
son sayfada "Başla".

| Sayfa | Başlık | Metin |
|---|---|---|
| 1 | Cihazlarınız elinizin altında | Üzerinize kayıtlı cihazları görün, etiketini okutup ayrıntısına ulaşın. |
| 2 | Sorun mu var? Talep açın | Destek talebi oluşturun, durumunu ve yanıtları buradan izleyin. |
| 3 | Rolünüze göre çalışır | Çalışan, BT personeli ve yönetici yalnızca kendi işine ait bölümleri görür. |

- "Atla" ve "Başla" `intro_seen` değerini yazar ve giriş ekranını açar. Bir daha kendiliğinden gösterilmez.
- Yardım'daki "Tanıtımı yeniden göster" ile oturum açıkken de açılır; o zaman bitince Yardım'a döner.
- Android geri tuşu ikinci ve üçüncü sayfada önceki sayfaya döner.

### 32. Yardım (`/help`)

"Diğer" menüsünden açılır. Üstte arama kutusu (yalnızca bu listede arar), altında açılıp kapanan sorular. Kullanıcı yalnızca rolüne
ait soruları görür. Sonuç yoksa: "Bu konuda bir soru yok" ve "Aramayı temizle".

**Adım 8.5'te yazılacak sorular** (yalnızca çalışan özellikler):

| Soru | Yanıtın dayanağı | Roller |
|---|---|---|
| Hesabım neden kilitlendi? | 5 hatalı denemeden sonra hesap 15 dakika kilitlenir (`auth.md`) | Hepsi |
| Neden yeniden giriş yapmam istendi? | Oturum 8 saat sürer | Hepsi |
| Parolamı nasıl değiştiririm? | "Diğer" → "Parolamı değiştir" | Hepsi |
| Uygulama neden geç açılıyor? | Sunucu bir süre kullanılmayınca uyur, ilk açılış bir dakikayı bulabilir | Hepsi |
| Etiket okunmuyor, ne yapmalıyım? | Kodu elle yazma seçeneği (FR-62) | Hepsi |
| Bir cihaz listemde neden yok? | Yalnızca üzerinize zimmetli cihazlar görünür (FR-14) | Ç |
| Cihazın durumunu neden değiştiremiyorum? | Zimmetli, bakımda ve emekli cihazda kapalıdır (FR-19) | A, B |
| Cihazın konumunu kim değiştirir? | Yalnızca yönetici (FR-20) | A, B |

Sonraki her modül kendi sorularını, özelliği çalışır hale geldiğinde ekler (en az iki soru). Yapılmamış özellik için soru yazılmaz.

### 33. Hakkında (`/about`)

"Diğer" menüsünden açılır: uygulama adı ve işareti, sürüm, projenin amacı, geliştirici ve ders, kullanılan teknolojiler, "Açık kaynak
lisansları" düğmesi. Düğme Flutter'ın hazır lisans sayfasını açar; Inter'in OFL 1.1 metni `LicenseRegistry` ile oraya eklenir. Hazır
lisans sayfası ayrı ekran sayılmaz.

| Satır | Metin |
|---|---|
| Geliştirici | Aysun Gözaydın |
| Ders | Mobil Yazılım Geliştirme dönem projesi |

Öğrenci numarası ve e-posta yazılmaz.

Sürüm için paket eklenmez: `core/app_info.dart` içindeki sabit, testte `pubspec.yaml` ile karşılaştırılır.

### Mevcut ekranlarda ne değişir?

| Ekran | Değişen | Değişmeyen |
|---|---|---|
| 1 Giriş, 2 Kayıt | Üstte `GradientHeader` ve işaret; form kartta; hata kutusu ikonlu | Alanlar, doğrulama, mesajlar, `autofill` |
| 3 Parola değiştirme | Zorunlu değişimde nedenini anlatan başlık kartı | Kurallar, yönlendirme |
| 4 Ana sayfa | Karşılama `GradientHeader` + avatar ve rol; kartlar kendi modülünün renginde; sayılar `AnimatedCount`; iskelet yükleme. Sorun kartında kırmızı zemine uyarı ikonu eklenir | Kartlar, sayılar, filtreli listeye gitme |
| "Diğer" | Avatarlı kullanıcı kartı; satırlarda `ModuleBadge`; Yardım ve Hakkında satırları | Role göre içerik, çıkış |
| 5 Cihaz listesi | Satır solunda `ModuleBadge`, ikonlu durum etiketi, `SkeletonList`, `ModuleFab`; kategori ve durum seçimi `showAppSheet` ile; etkin filtreler çip olarak kalır | Arama, sonsuz kaydırma, kartla gelen filtre, klavye ve kaydırma düzeltmeleri |
| 6 Cihaz detayı | Başlıkta Hero'lu `ModuleBadge`; bölümler ikonlu; yaşam döngüsü `AppTimeline`; "Müsait" ve "Arızalı" geçişinde "Geri al"; `SkeletonDetail` | Bölümlerin rolü, kilit nedenleri, 409 ve 404 davranışı |
| 7 Cihaz ekle / düzenle | Alanlar başlıklı bölümlere ayrılır, boşluklar yeni ızgaraya geçer | Alanlar, doğrulama, `purchaseId` korunması |
| 22 QR okutma | Okutma çerçevesi, okununca titreşim | Kamera izni, elle yazma, sonuç mesajları |
| Boş bölüm sayfası | `AppIllustration` | Son modülde silinir |

**Bozmadan geçiş**

1. Önce değişkenler ve tema gelir. `AppSizes` adı ve kalan alanları korunur; 12'lik `md` en son, kullanan yer kalmayınca silinir.
2. Bileşenler ekranlardan bağımsız yazılır ve testlenir. `AsyncView` aynı parametreleri alır; `loading` parametresi isteğe bağlıdır,
   verilmezse genel iskelet gösterilir.
3. Ekranlar modül modül taşınır: önce Adım 6-7, sonra Adım 8. Her grup ayrı commit'tir ve tek başına geri alınabilir.
4. `providers/`, `repositories/` ve `models/` dosyalarına dokunulmaz (yeni tanıtım ayarı hariç).
5. Mevcut 341 test her parçadan sonra geçer. Yalnızca eski görünümü sınayan beklenti (örnek: `CircularProgressIndicator`)
   değiştirilebilir; davranış sınayan beklenti değiştirilmez. Değişen her beklenti prompt'un 10. bölümüne yazılır.

## İş kuralları

1. Ekranda ve ortak bileşende sabit renk, boşluk, köşe, yazı boyutu veya animasyon süresi yazılmaz; hepsi `core/` altındaki
   değişkenlerden gelir.
2. Modül rengi `AppSection`'dan seçilir. Ekran hangi renkte olduğunu kendisi yazmaz.
3. Telefonda animasyonlar kapalıysa (`MediaQuery.disableAnimations`) geçişler ve sayaç anında biter, iskeletin ışığı durur.
4. **"Geri al" yalnızca backend'in gerçekten geri alabildiği işlemde çıkar:** cihazın "Müsait" ↔ "Arızalı" geçişi ve filtre
   temizleme. Cihazda "Geri al" ikinci bir istektir; denetim kaydında iki satır oluşur ve bu gizlenmez. "Emekli" ve silme geri
   alınamaz; onlarda onay diyaloğu sürer (NFR-08).
5. Renk tek başına bilgi taşımaz: durum etiketinde ikon ve yazı, sorun kartında ikon ve başlık vardır.
6. Hero ve FAB etiketleri modül adını içerir (`assets-12`). Sekmeler aynı anda bellekte durduğu için iki sekmede aynı etiket olursa
   Flutter detay açılırken hata verir.
7. Hero yalnızca `ModuleBadge` üzerindedir. Rozet veri gerektirmez, bu yüzden detay henüz yüklenirken de hedef hazırdır.
8. Animasyon yalnızca veri ilk geldiğinde veya değiştiğinde çalışır. Liste satırları kaydırılırken canlandırılmaz, satırda gölge
   kullanılmaz.
9. Üçüncü taraf çizim, ikon seti veya fotoğraf eklenmez. Kaynaklar: Material Icons, kodla çizim ve Inter (OFL 1.1).

## API uç noktaları

Yeni uç yoktur. Açılış ekranı mevcut `GET /api/health` ve `GET /api/v1/auth/me` isteklerini kullanır; "Geri al" mevcut cihaz durumu
isteğini tekrar gönderir. Tanıtım, Yardım ve Hakkında istek göndermez, internetsiz açılır.

## Yetkilendirme

| Ekran | Kim açar? | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| Açılış, Tanıtım | Oturum gerekmez | ✔ | ✔ | ✔ |
| Yardım | Oturum; sorular role göre süzülür | ✔ | ✔ | ✔ |
| Hakkında | Oturum | ✔ | ✔ | ✔ |

`redirect` fonksiyonuna eklenenler:

| Durum | Sonuç |
|---|---|
| Oturum yok, `intro_seen` yok | `/intro` |
| Oturum yok, `intro_seen` var, adres `/intro` | `/login` |
| Oturum var, adres `/intro` | İzin verilir (Yardım'dan açılır) |
| Parola değişimi zorunlu, adres `/intro`, `/help` veya `/about` | `/change-password` |

`AppSection`'a `help` ve `about` eklenir; ikisi de `settings` gibi yalnızca oturum ister. Yeni `AppAction` yoktur.

## Hata yönetimi ve validasyon

| Durum | Davranış |
|---|---|
| `intro_seen` okunamadı | Tanıtım gösterilmez, giriş açılır. Tanıtım kimseyi uygulamadan alıkoymaz |
| `intro_seen` yazılamadı | Giriş açılır; tanıtım bir sonraki açılışta yeniden çıkabilir |
| "Geri al" isteği başarısız | Backend'in mesajı gösterilir, ekrandaki durum sunucudan yenilenir |
| İskelet gösterilirken hata | İskelet kalkar, çizimli hata durumu ve "Tekrar dene" çıkar |

Yardım aramasından başka giriş alanı yoktur; doğrulama gerekmez.

## Diğer modüllerle ilişkiler

- **Auth ve ana sayfa (Adım 6, 7), cihazlar (Adım 8):** iş kuralları kendi dosyalarında kalır. Görünümde fark olursa bu dosya ve `05`
  geçerlidir.
- **Talepler (Adım 9):** `AppTimeline` ile talep geçmişi, talepler renginde ekranlar.
- **Zimmet, bakım, raporlar, yönetim (Adım 10-13):** aynı bileşenler, kendi vurgu renkleri. Grafik renkleri Adım 12'de
  `ModuleColors`'tan seçilir ve ayrıca denetlenir.
- **Ayarlar (Adım 11):** tema seçimi aynı `SettingsStorage`'ı kullanır.
- **Son cila turu (Adım 14b):** her ekran bu dosyadaki K1-K15 ile tek tek gözden geçirilir.

## Test senaryoları

**Kabul kriterleri** (her kalite ilkesinin ölçülebilir karşılığı)

| No | İlke | Kriter | Gereksinim | Test |
|---|---|---|---|---|
| K1 | Tutarlılık | `lib/screens/` ve `lib/widgets/` içinde sabit renk, `fontSize`, sayısal `EdgeInsets`, `SizedBox`, köşe ve animasyon süresi sayısı **0** | NFR-11 | T01 |
| K2 | Boşluk ve biçim | Boşluklar yalnızca 4 (parça içi), 8, 16, 24, 32, 48; köşe 16 veya tam yuvarlak; gölge üç seviye | NFR-11 | T02 |
| K3 | Kontrast | Her yazı/zemin çifti iki temada en az **4,5:1**; vurgu rengi zemine karşı en az 3:1 | NFR-11 | T03 |
| K4 | Modül kimliği | 6 modülün rengi birbirinden farklıdır; her `AppSection`'ın bir rengi vardır | NFR-11 | T03 |
| K5 | Renk tek başına değil | Her `StatusTone` için farklı ikon ve boş olmayan yazı | NFR-10 | T04 |
| K6 | Yükleme | Veri çeken her ekranda ilk yüklemede iskelet; veri gelince hareket durur | NFR-01, NFR-13 | T05 |
| K7 | Boş ve hata | Her boş/hata durumunda çizim, açıklama ve yapılacak iş; hatada "Tekrar dene" | NFR-01 | T06 |
| K8 | Hareket | Geçiş süreleri 200-350 ms; "animasyonları azalt" açıkken 0 ms | NFR-12 | T07 |
| K9 | Yazı tipi | Inter uygulamanın içindedir; Türkçe harfler ve `₺` fontta vardır; ağdan font istenmez | NFR-11 | T08 |
| K10 | Geri bildirim | Seçim, başarı ve uyarıda doğru titreşim; "Geri al" yalnızca iş kuralı 4'teki işlemlerde | NFR-08, NFR-12 | T09 |
| K11 | Performans | Yüklenen listede bekleyen animasyon karesi yok; iskelette tek denetleyici; profile sürümünde kaydırmanın ortalama kare süresi eskisinden en çok %10 uzun | NFR-13 | T10, E6 |
| K12 | Ek ekranlar | Tanıtım bir kez; Yardım role göre; Hakkında doğru sürüm, geliştirici, ders ve OFL metni | FR-67 - FR-70 | T11 - T14 |
| K13 | Bozulmama | Adım 6-8'in davranış testleri değişmeden geçer | NFR-01, NFR-05 | T15 |
| K14 | Görünüm sabitliği | 24 golden görüntü eşleşir | NFR-05, NFR-11 | G1 - G6 |
| K15 | Ortak parçalar | Listeden detaya rozet Hero ile taşınır ve iki sekmede aynı etiket yoktur; FAB ve yenileme göstergesi modül renginde; avatar baş harfleri Türkçe | NFR-02, NFR-11 | T17 |

**Otomatik testler**

| No | Senaryo | Beklenen |
|---|---|---|
| T01 | `lib/screens` ve `lib/widgets` dosyalarını tarama | Sabit değer yok; varsa dosya ve satırı yazar |
| T02 | Değişkenlerin değerleri | `05`'teki tabloyla aynı (beklenen değerler elle yazılır) |
| T03 | Bütün renk çiftlerinin kontrastı, açık ve koyu | K3 ve K4 |
| T04 | `StatusChip`, bütün tonlar | İkon ve yazı |
| T05 | İskelet: yükleniyor → veri; okuyucu metni | Kaybolur; "Yükleniyor" okunur |
| T06 | Boş, arama boş, çevrimdışı, hata | Doğru çizim, metin, düğme |
| T07 | Sayfa geçişi, sayaç, panel; `disableAnimations` açık ve kapalı | K8 |
| T08 | Font dosyasında `çğıöşüÇĞİÖŞÜ₺`; temanın yazı ailesi | Hepsi var; `Inter` |
| T09 | Titreşim çağrıları; durum değiştir → "Geri al"; emekli yap | İki istek; emeklide "Geri al" yok |
| T10 | Liste yüklendikten sonra | Planlanmış kare yok |
| T11 | Açılışın dört durumu | Doğru görünüm; hazır olunca beklemeden geçer |
| T12 | Tanıtım: ilk açılış, atla, başla, ikinci açılış, okuma hatası, Yardım'dan açma | Yönlendirme tablosu |
| T13 | Yardım: üç rol, arama, sonuç yok | Yalnızca rolün soruları |
| T14 | Hakkında: sürüm `pubspec.yaml` ile aynı; geliştirici ve ders satırı; lisans listesinde Inter | Aynı; var; var |
| T15 | Mevcut 341 test | Geçer |
| T16 | Yeni ekranlar 360, 800 dp ve %130 yazı | Taşma yok |
| T17 | Liste → detay → geri; iki sekme açıkken detay; FAB ve yenileme rengi; `ışıl işler` → `Iİ` | Hata yok; `assets-{id}` etiketi iki ekranda da var; doğru renk ve harf |

**Golden testleri** (`test/golden/`): her sahne açık ve koyu temada, telefon (360 × 800) ve tablet (800 × 1280) boyutunda, yani 4 görüntü.

| No | Sahne | Görüntü |
|---|---|---|
| G1 | Bileşen panosu: etiketler, rozetler, iskelet, boş durum, zaman çizelgesi | 4 |
| G2 | Giriş | 4 |
| G3 | Tanıtım, ilk sayfa | 4 |
| G4 | Ana sayfa (`ADMIN`) | 4 |
| G5 | Cihaz listesi | 4 |
| G6 | Cihaz detayı | 4 |

- Sahte veri yalnızca testtedir. Inter ve Material Icons testte yüklenir; yoksa yazılar kutu olarak çizilir.
- Görüntüler animasyonlar kapalıyken alınır; saat ve tarih sabittir.
- **GitHub'da neden atlanır?** Yazılar macOS ve Linux'ta birkaç piksel farklı çizildiği için, bu Mac'te üretilen görüntüler GitHub
  Actions'ın Linux makinesinde kodda hata olmasa da eşleşmez. Testler `golden` etiketi taşır, Actions bunları
  `--exclude-tags golden` ile atlar; denetim bu Mac'te yapılır. README'de böyle yazılır.
- Golden yalnızca bilinçli bir görünüm değişikliğinde yenilenir; yenilenen görüntüye bakılmadan commit edilmez.

**Emülatörde, bulut backend'iyle** (profile sürümü)

| No | Senaryo | Kriter |
|---|---|---|
| E1 | Uygulama verisi silinip açılış → tanıtım → giriş; kapatıp açma | K12 |
| E2 | Üç rolle ana sayfa, "Diğer", Yardım, Hakkında | K12 |
| E3 | Cihaz listesi → detay → geri; filtre paneli; durum değiştir → "Geri al" (yalnızca `MOB-TEST` ön ekli bir test cihazında) | K10 |
| E4 | Koyu tema, 800 dp ve yatay | K3, K14 |
| E5 | "Animasyonları kaldır" ayarı açıkken gezinme | K8 |
| E6 | Aynı listede kaydırma, değişiklikten önce ve sonra kare süresi | K11 |

**Emülatörde denenemeyecekler:** titreşim hissedilemez (yalnızca çağrı testlidir) ve kare süresi gerçek telefonu göstermez, yalnızca
önce/sonra karşılaştırmasıdır.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `core/app_theme.dart` | Tema ve `AppSizes`; büyürse aşağıdakilere bölünür |
| `core/app_colors.dart` | `ModuleColors`, `StatusColors` |
| `core/app_motion.dart` | Süreler, eğriler, sayfa geçişi, "animasyonları azalt" |
| `core/app_haptics.dart`, `core/app_info.dart` | Titreşimler; ad ve sürüm |
| `services/settings_storage.dart`, `providers/settings_provider.dart` | `intro_seen`; tema seçimi Adım 11'de eklenir |
| `screens/startup/`, `screens/intro/`, `screens/help/`, `screens/about/` | Ek ekranlar |
| `assets/fonts/` | `Inter-Regular.ttf`, `Inter-SemiBold.ttf`, `Inter-Bold.ttf`, `OFL.txt` |
| `test/golden/` | Golden testleri ve görüntüleri |

- Yeni paket yalnızca `shared_preferences` (zaten Adım 11 için planlıydı, öne alındı). İskelet, sayaç, zaman çizelgesi ve çizimler
  için paket eklenmez.
- **Sayfa geçişi:** Flutter'ın Android varsayılanı 450 ms'dir (Flutter 3.47.5 kaynağından okundu), K8'e uymaz. Varsayılan geçiş sınıfı
  genişletilip süre 300 ms yapılır; Android'in geri hareketi önizlemesi korunur.
- Inter dosyaları değiştirilmeden eklenir. "Inter" ayrılmış font adıdır; kırpılmış sürüm bu adla dağıtılamaz.
- Bileşen modül adı veya backend modeli bilmez; modül kendi verisini bileşenin beklediği sınıfa çevirir.
