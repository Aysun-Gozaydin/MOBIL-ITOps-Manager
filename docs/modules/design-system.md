# Modül: Tasarım Sistemi ve Ek Ekranlar

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Uygulandı, emülatörde denendi (sonuçlar: `prompts/base/design-system.md` bölüm 10) · **Tarih:** 2026-12-26 · **Adım:** 8.5 (temel), 14b (son cila turu) ·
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
- Genel arama (FR-71): Adım 13, `search.md`. Talep geçmişinin zaman çizelgesi (FR-31): Adım 9, `tickets.md`.
- Tema seçimi ekranı (FR-54): Adım 11. Bu adımda tema, telefonun ayarını izler.
- Uygulama ikonu ve son boşluk incelikleri: Adım 14, Parça 5'te yapıldı (`prompts/release/final-release.md` bölüm 10).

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
| `InitialsAvatar` | `widgets/initials_avatar.dart` | Ad ve soyadın baş harfleri (Türkçe büyütme: `i` → `İ`). Ad boşsa kişi ikonu. Ekran okuyucuya ad okunur. Kullanıcı listesinde renk role göredir (`moduleOf`): yönetici indigo, BT personeli yeşil, çalışan gri; rol ayrıca yazıyla durur |
| `StatusChip` | mevcut, genişler | Renk + **ikon** + yazı. İkon her durum tonunda farklıdır |
| `AppSkeleton`, `SkeletonList`, `SkeletonDetail` | `widgets/skeleton.dart` | Gelecek içeriğin biçiminde gri kutular, üzerinden geçen ışık. Ekranda **tek** `AnimationController`. Ekran okuyucuya yalnızca "Yükleniyor" okunur |
| `AppIllustration` | `widgets/app_illustration.dart` | Kodla çizilen şekiller (`CustomPainter`) ve Material ikonundan kompozisyon. Türleri: boş, arama sonucu yok, çevrimdışı, hata, sunucu uyanıyor, tanıtım 1-3 |
| `StatusMessage` | mevcut, genişler | İkon yerine `AppIllustration`, altında başlık, **ne yapılacağını söyleyen** açıklama ve varsa düğme |
| `AnimatedCount` | `widgets/animated_count.dart` | 0'dan hedefe sayar; rakamlar sabit genişlikli (`tnum`), kart titremez. Yenilemede eski sayıdan yenisine gider. Ekran okuyucuya yalnızca son değer okunur |
| `OfflineBanner` | `widgets/offline_banner.dart` | "Çevrimdışı · Son güncelleme ..." şeridi ve "Yenile"; `PagedListView` gösterir (FR-63) |
| `OfflineFilterNote` | `widgets/offline_filter_note.dart` | Çevrimdışıyken kapalı arama ve filtrelerin nedeni; gerekirse "Arama ve filtreyi sıfırla" (FR-63) |
| `ModuleFab` | `widgets/module_fab.dart` | Modül renginde FAB; `onPressed` null ise gri ve basılmaz. `heroTag` modül adından gelir (gerekçe: iş kuralı 6) |
| `AlignedAppBar` | `widgets/aligned_app_bar.dart` | Sekme sayfasının başlık çubuğu: geniş ekranda içerik ortalanınca başlık da içeriğin sol kenarından başlar. Geri oku olan sayfada kullanılmaz |
| `DisabledFade` | `widgets/module_badge.dart` | Seçilemeyen satırın renkli ikonunu pasif yazı kadar (%38) soluklaştırır |
| Uygulama ikonu | `tool/build_app_icon.py` | `AppMark` çiziminden uyarlanabilir ikon, tek renkli hal, eski sürüm PNG'leri ve açılış işareti. Elle değiştirilmez |
| `PagedListView` | `widgets/paged_list_view.dart` | Dört sayfalı listenin ortak gövdesi. Ekranda `ModuleFab` varsa (`hasFab`) listenin sonuna düğme yüksekliği + boşluk (`AppSizes.fabClearance`, 88 dp) eklenir. Pay telefonun gezinme çubuğu boşluğunun **üstüne** eklenir, yerine geçmez; sona kaydırınca son satır düğmenin üstünde kalır (2026-12-28, `list_fab_clearance_test`). Tablette (kısa kenar 600 dp ve üstü) liste alanı düğmenin üstünde biter: satırın sağındaki etiket kaydırırken de örtülmez (2026-12-31, denetim Bulgu 11, `user_list_screen_test`). Yatayda çentik payı süzgece, toplama ve satırlara birlikte verilir (2026-12-28, `paged_list_view_test`) |
| `showAppSheet` | `widgets/app_sheet.dart` | Alttan açılan panel: tutamaç, başlık, kaydırılabilir içerik. Tablette en fazla 560 dp. Filtre ve işlem seçiminde kullanılır |
| `showUndoMessage` | `widgets/form_widgets.dart` | "Geri al" düğmeli snackbar (iş kuralı 4) |
| `AppHaptics` | `core/app_haptics.dart` | Seçim, başarı ve uyarı için üç ayrı titreşim; başka yerde `HapticFeedback` çağrılmaz |
| `AppRefresh` | `widgets/app_refresh.dart` | Aşağı çekip yenileme göstergesi, modül renginde |
| `AppTimeline` | `widgets/app_timeline.dart` | Dikey çizgi üzerinde ikonlu olaylar, `TimelineEntry` listesi alır. Cihaz yaşam döngüsü (FR-21) bununla yeniden yazılır; talep geçmişi (FR-31) ve bakım geçmişi (Adım 12) aynısını kullanır |
| `SectionCard` | `widgets/section_card.dart` | `screens/assets/widgets/` altından taşınır, davranışı değişmez. `footer` verilirse kartın en altında durur |
| `SearchPicker` | `widgets/search_picker.dart` | Panelden kayıt seçme: arama çubuğu, iskelet, hata ve "Tekrar dene", boş mesaj, satırlar. Cihaz ve çalışan panelleri kullanır (2026-12-27) |
| `CardAction` | `widgets/card_action.dart` | Kartın son satırındaki yazı düğmesi ("Cihaz detayını aç", bölümün "Tekrar dene"si). 48 dp'lik dokunma alanı kartın alt boşluğuna yayılır, yazının altı diğer kartlarla aynı kalır (2026-12-27) |

**Durum etiketleri** (`StatusChip`; güncellendi 2026-12-26). Renk ve ikon birlikte ayırt eder: aynı renkteki iki etiketin ikonu farklıdır.
Üçgen uyarı işareti yalnızca gerçek bir sorun bildiren durumda kullanılır.

| Renk | Cihaz | Talep |
|---|---|---|
| Yeşil | Müsait `check_circle` | Çözüldü `check_circle` |
| Indigo | Zimmetli `timelapse` | Açık `inbox` · İşlemde `autorenew` |
| Turuncu | Bakımda `warning` | Beklemede `hourglass_top` |
| Kırmızı | Arızalı `error` | Yok |
| Gri | Emekli `do_not_disturb_on` | Kapalı `do_not_disturb_on` |

**Zimmet (Adım 10):** Teslim bekliyor turuncu `assignment_late` · Teslim alındı yeşil `check_circle` · İade edildi gri `assignment_return` ·
Devredildi gri `swap_horiz`.

Müsait ile Çözüldü ve Emekli ile Kapalı aynı anlamda (tamam, bitti) olduğu için ikonu paylaşır. Bakım ve hesap durumlarının ikonları Adım 12 ve
13'te aynı kurala göre seçilir.

**Arama çubuğu** (`AppSearchBar`): ana sayfa, liste ekranları ve Yardım aynı bileşeni kullanır. `link` hali dokununca arama ekranını açar,
`field` haline yazılır. Yüzey, gölge ve yükseklik `05` "Yüzey ve gölge" tablosundadır; yazarken ana renkte ince çerçeve belirir.

### 30. Açılış (`/`)

Önceden yalnızca göstergeydi, ekran sayılmıyordu. Şimdi uygulamanın ilk ekranıdır: indigo gradyan üzerinde kodla çizilen işaret,
"ITOps Mobile" adı ve bağlantı durumu.

| Durum | Görünüm |
|---|---|
| Bağlanıyor | İşaret, ad, "Sunucuya bağlanılıyor..." |
| Uyanıyor (5 sn'den uzun) | "Sunucu uyanıyor, bu bir dakika kadar sürebilir", ilerleme çubuğu ve geçen saniye |
| Hata | Mevcut mesaj ve "Tekrar dene" |
| Ayar yok | Mevcut geliştirici açıklaması |

Kontrol biter bitmez geçilir; ekran güzel görünsün diye **bekletilmez**. Android'in ilk karesi (`launch_background.xml`, Android 12 ve
üstünde `values-v31`) aynı indigo olur, böylece açılışta beyaz parlama görünmez.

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
| Parolamı nasıl değiştiririm? | "Diğer" → Profil → "Parolamı değiştir" (Adım 11'de taşındı) | Hepsi |
| Uygulama neden geç açılıyor? | Sunucu bir süre kullanılmayınca uyur, ilk açılış bir dakikayı bulabilir | Hepsi |
| Etiket okunmuyor, ne yapmalıyım? | Kodu elle yazma seçeneği (FR-62) | Hepsi |
| Bir cihaz listemde neden yok? | Yalnızca üzerinize zimmetli cihazlar görünür (FR-14) | Ç |
| Cihazın durumunu neden değiştiremiyorum? | Zimmetli, bakımda ve emekli cihazda kapalıdır (FR-19) | A, B |
| Cihazın konumunu kim değiştirir? | Yalnızca yönetici (FR-20) | A, B |

**Adım 9'da eklenenler:** Talebimin durumunu nereden izlerim? (hepsi) · Çözülen veya kapatılan talep yeniden açılır mı? (hepsi) · Talep açarken
önceliği neden seçemiyorum? (Ç) · Talebi neden kendime atayamıyorum? (A).

**Adım 11'de eklenenler:** Koyu temayı nasıl açarım? (hepsi) · Adım, unvanım veya birimim yanlış, nasıl düzeltilir? (hepsi) · Bildirimdeki cihaz
neden açılmıyor? (Ç) · Sildiğim hatırlatma neden yeniden geldi? (A, B).

**Adım 13'te eklenenler:** Başvuruyu yanlışlıkla reddettim, ne yapmalıyım? · Kapalı hesabı neden açamıyorum? · Kendi rolümü neden
değiştiremiyorum? · Parolasını unutan birine nasıl yardım ederim? · Departmanı neden pasife alamıyorum? · Denetim kaydında hangi işlemler görünmez?
(A) · Kategorinin türünü neden değiştiremiyorum? (A, B).

Sonraki her modül kendi sorularını, özelliği çalışır hale geldiğinde ekler (en az iki soru). Yapılmamış özellik için soru yazılmaz.

### 33. Hakkında (`/about`)

"Diğer" menüsünden açılır: uygulama adı ve işareti, sürüm, projenin amacı, geliştirici ve ders, kullanılan teknolojiler, "Açık kaynak
lisansları" düğmesi. Düğme Flutter'ın hazır lisans sayfasını açar; Inter'in OFL 1.1 ve Material Symbols'ın Apache 2.0 metni `LicenseRegistry` ile oraya eklenir. Hazır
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
| 1 Giriş, 2 Kayıt | Başlık çubuğu yok (`TitlelessPage`). Üstte büyük marka alanı: ortada işaret, ad, karşılama cümlesi; altında form kartı. Marka alanı boş yeri doldurur (en çok 440 dp). Yükseklik 560 dp'den azsa (klavye açık, yatay) tek satıra iner, form kaymadan görünür. Kayıtta geri oku marka alanındadır | Alanlar, doğrulama, mesajlar, `autofill` |
| 3 Parola değiştirme | Zorunlu değişimde nedenini anlatan başlık kartı | Kurallar, yönlendirme |
| 4 Ana sayfa | Karşılama `GradientHeader` + avatar ve rol; başlık çubuğu yok, başlık kartı en üstte. Cihaz durum kartlarının ikon kutusu durum etiketiyle aynı renkte, diğer kartlar modül renginde; sayılar `AnimatedCount`; iskelet yükleme | Kartlar, sayılar, filtreli listeye gitme. Satırda tek kalan kart satırı doldurur; teslim onayı uyarısı zimmet renginde |
| "Diğer" | Avatarlı kullanıcı kartı; satırlarda `ModuleBadge`; Yardım ve Hakkında satırları | Role göre içerik, çıkış |
| 5 Cihaz listesi | Satır solunda `ModuleBadge`, ikonlu durum etiketi, `SkeletonList`, `ModuleFab`; kategori ve durum seçimi `showAppSheet` ile; etkin filtreler çip olarak kalır | Arama, sonsuz kaydırma, kartla gelen filtre, klavye ve kaydırma düzeltmeleri |
| 6 Cihaz detayı | Başlıkta Hero'lu `ModuleBadge`; bölümler ikonlu; yaşam döngüsü `AppTimeline`; "Müsait" ve "Arızalı" geçişinde "Geri al"; `SkeletonDetail` | Bölümlerin rolü, kilit nedenleri, 409 ve 404 davranışı |
| 7 Cihaz ekle / düzenle | Alanlar başlıklı bölümlere ayrılır, boşluklar yeni ızgaraya geçer | Alanlar, doğrulama, `purchaseId` korunması |
| 22 QR okutma | Okutma çerçevesi, okununca titreşim | Kamera izni, elle yazma, sonuç mesajları |
| Boş bölüm sayfası | `AppIllustration` | Son modülde silindi (Adım 13) |

**Bozmadan geçiş**

1. Önce değişkenler ve tema gelir. `AppSizes` adı ve kalan alanları korunur; 12'lik `md` en son, kullanan yer kalmayınca silinir.
2. Bileşenler ekranlardan bağımsız yazılır ve testlenir. `AsyncView` aynı parametreleri alır; `loading` parametresi isteğe bağlıdır,
   verilmezse genel iskelet gösterilir.
3. Ekranlar modül modül taşınır: önce Adım 6-7, sonra Adım 8. Her grup ayrı commit'tir ve tek başına geri alınabilir.
4. `providers/`, `repositories/` ve `models/` dosyalarına dokunulmaz (yeni tanıtım ayarı hariç).
5. Mevcut 341 test her parçadan sonra geçer. Yalnızca eski görünümü sınayan beklenti (örnek: `CircularProgressIndicator`)
   değiştirilebilir; davranış sınayan beklenti değiştirilmez. Değişen her beklenti prompt'un 10. bölümüne yazılır.

## Premium eki

**Durum:** Onaylandı (2026-12-26). Değerler `05` "Premium eki" bölümündedir. Yukarıdaki metinle çelişirse bu bölüm geçerlidir.

### Bileşenler (Parça 2 düzeltmesi)

| No | Bileşen | Davranış |
|---|---|---|
| P3 | Kart yüzeyi | `AppCard`: çerçeve yok; katmanlı gölge ve yüzey tonu. Flutter'ın `Card`'ı kendi gölgesini çizdiği için yerine geçer |
| P3 | `StatCard` | Modül renginde ikon kutusu, sayı, başlık. Altta seri varsa `Sparkline`, yoksa kısa açıklama; sağ altta küçük ok. İkisi de tabana oturur, yan yana kartlar dengelenir. Kart bütünüyle düğmedir: basınca %97, dokununca o filtreyle liste açılır ("Arızalı" → durumu Arızalı olan cihazlar). `SummaryCard`'ın yerini alır |
| P3 | `Sparkline` | Verilen sayıların çizgisi; eksen ve sayı yok, altında ne olduğu yazar. İkiden az nokta varsa çizilmez. Ekran okuyucuya ilk ve son değer okunur |
| P6 | `AppListRow` | Solda tür renginde ikon kutusu, başlık, gri ayrıntı satırı, sağda durum etiketi. Uzun ad iki satıra iner. İsteğe bağlı sola kaydırma işlemi. Yazı büyüyünce etiket alta geçer |
| P8 | `Pressable` | Basınca %97. Kart, satır ve hızlı işlemde kullanılır |
| P8 | `showSuccessMessage` | Onay işareti çizilen mesaj ve hafif titreşim. Ekranı kapatmaz, beklenmez |
| P9 | `AppIllustration` | İnce çizgili çizimler, sekiz tür. Hepsi `CustomPainter`; boş durumda ortada ekranın kendi ikonu |
| Avatar | `InitialsAvatar` | Türkçe baş harf ("Işıl İnce" → "Iİ"); gradyan üzerinde beyaz zemin |
| P10 | `AppIcons` | Kullanılan bütün ikonların sabitleri. `lib/` içinde `Icons.` yazılmaz |
| P1, P4, P5, P7 | `AppSearchBar`, `QuickActions`, `SectionHeader`, `ActionBar` | Ekran parçaları; Parça 4 ve 5'te ilk kullanıldıkları yerde yazılır |

**Mini grafiğin verisi.** Backend'de tek gerçek zaman serisi `ticketTrend`'dir: son 6 ay, ay başına açılan ve çözülen talep
(`ReportQueryRepository.ticketTrend`). Ana sayfanın zaten yaptığı `GET /reports/overview` cevabında gelir, yeni istek gerekmez.

| Kart | Mini grafik |
|---|---|
| Açık talep (`ADMIN`, `IT_STAFF`) | `opened`, altında "Son 6 ayda açılan". Son nokta içinde bulunulan aydır, henüz tamamlanmamıştır |
| Diğer bütün kartlar | Yok. Cihaz, bakım ve zimmet için geçmiş sayılar tutulmaz; uydurulmaz |
| `EMPLOYEE` kartları | Yok. `GET /reports/me` zaman serisi dönmez |

**İkon fontu.** Resmî font 15,2 MB'tır. Kullandığımız ikonlar resmî araçla (`fonttools`) ayrılınca 65 ikon 18 KB tutuyor (2026-12-26'da
denendi). Bu küçük dosya `assets/fonts/` altına konur, paket eklenmez. `tool/build_icon_font.sh` dosyayı yeniden üretir; yeni ikon
gerekince liste genişletilip betik çalıştırılır. Apache 2.0 değiştirmeye izin verir; değiştirildiği lisans kaydında yazılır.
**Sınır:** Flutter'ın kendi parçalarının içindeki birkaç ikon (tarih seçici, açılır liste oku) Material Icons'tan gelir.

### Ekranlar (Parça 4 ve 5)

**P1. Arama çubuğu** (ana sayfa, başlığın altında, başlığa hafifçe biner). Sağındaki QR simgesi her rolde okutmayı açar.

| Rol ve zaman | Yazı | Dokununca |
|---|---|---|
| `ADMIN`, `IT_STAFF`, Adım 13'e kadar | "Cihaz veya etiket ara…" | Cihaz listesi, arama kutusu odaklı |
| `ADMIN`, `IT_STAFF`, Adım 13'ten sonra | "Cihaz, talep, etiket ara…" | Genel arama (FR-71) |
| `EMPLOYEE` | "Cihaz etiketi ara…" | Okutma ekranındaki elle yazma alanı; kamera kapalıdır, "Kamerayla okut" ile açılır |

- Adım 13'e kadar yazıda "talep" geçmez, çünkü o arama talepleri bulmaz.
- `EMPLOYEE` için farklıdır: genel arama ve cihaz araması uçları ona kapalıdır (403), kendi cihazını etiketiyle bulabilir (FR-62).

**P2. Selamlama.** Saat telefondan okunur: 05.00-11.59 "Günaydın", 12.00-17.59 "İyi günler", 18.00-04.59 "İyi akşamlar"; ardından ad.
Altında tarih ("26 Aralık 2026 Cumartesi") ve özet:

| Rol | Özet | Kaynak |
|---|---|---|
| `ADMIN` | "{n} açık talep · {m} geciken bakım" | `/reports/overview` |
| `IT_STAFF` | "{n} acil talep · {m} atanmamış talep" | `/reports/overview` |
| `EMPLOYEE` | "{n} cihaz · {m} açık talep" | `/reports/me` |

İki sayı da 0 ise "Bekleyen iş yok" (`EMPLOYEE`'de "Kayıtlı cihaz veya açık talep yok"). Yüklenirken iskelet; hata olursa özet satırı hiç
gösterilmez, tahmin yazılmaz.

**P4. Hızlı işlemler.** Yatay kaydırılan yuvarlak düğmeler. Yalnızca `can()` izin veriyorsa **ve** ekranı yapılmışsa görünür.

| İşlem | Yetki | Ne zaman | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|---|
| QR okut | `assetView` | Şimdi | ✔ | ✔ | ✔ |
| Cihaz ekle | `assetCreate` | Şimdi | ✔ | ✔ | ✖ |
| Talep aç | `ticketCreate` | Şimdi | ✔ | ✔ | ✔ |
| Zimmetle | `assignmentCreate` | Adım 10 | ✔ | ✔ | ✖ |
| Bakım planla | `maintenanceCreate` | Adım 12 | ✔ | ✔ | ✖ |

İkiden az işlem kalırsa şerit gösterilmez.

**P5. Bölüm başlıkları.** `SectionHeader`: başlık ve "Tümünü gör ›"; bağlantısız hali bildirim listesinde tarih bölümlerini ayırır. Bağlantı yalnızca hedef liste yapılmışsa görünür; dokunma alanı 48 dp.

**P6. Kaydırma işlemi.** Cihaz satırı sola kaydırılınca durum seçme paneli açılır; satır silinmez, yerine döner. Yalnızca
`assetChangeStatus` yetkisi varsa ve cihaz kilitli değilse çalışır. Kaydırma tek başına işlem yapmaz: durum panelde seçilir, "Emekli"
yine onay ister. Aynı iş detayda da vardır ve ekran okuyucuya özel işlem olarak sunulur.

**P7. Detay.** Üstte büyük başlık alanı: ikon kutusu, ad, demirbaş no, durum. Altta sabit çubuk:

| Rol | Birincil (dolu) | İkincil (çerçeveli) |
|---|---|---|
| `ADMIN`, `IT_STAFF` | Durumu değiştir; cihaz kilitliyse yerine nedeni yazar | Düzenle |
| `EMPLOYEE` | "Sorun bildir": talep formu bu cihaz seçili açılır | Yok |

Adım 10'da (karar 2026-12-27) müsait ve kişisel cihazda birincil düğme "Zimmetle" olur, "Durumu değiştir" ve "Düzenle" "İşlemler" menüsüne
geçer; zimmetli cihazda birincil düğme "İade al"dır. Ayrıntı: `assignments.md`. Çubuk içeriğin ve mesajların üstünü
örtmez; tablette içerik genişliğindedir.

### Kısıtlarda açılan istisnalar

Onaylı planda `models/`, `repositories/` ve mevcut provider'lar değişmiyordu. Üç küçük istisna gerekir:

| Dosya | Neden |
|---|---|
| `dashboard_summary.dart`, `report_repository.dart` | Zaten gelen cevaptan `ticketTrend` okunur; yeni istek yok |
| `asset_list_request.dart` | Arama çubuğundan gelince listenin arama kutusu odaklanır |
| `asset_list_provider.dart` | Kaydırma işlemi, mevcut durum değiştirme isteğini çağırır; temizlenen filtreler "Geri al" ile geri yüklenir |

### Kabul kriterleri ve testler

| No | Kriter | Gereksinim | Test |
|---|---|---|---|
| K16 | Kartta çerçeve yok; açık temada iki katmanlı gölge, koyuda yüzey tonu zeminden farklı | NFR-11 | T18 |
| K17 | Mini grafik yalnızca `ticketTrend` ile ve yalnızca "Açık talep" kartında; seri boşsa çizilmez | FR-76, R09 | T19 |
| K18 | Beş türün ikon ve rengi farklı, kontrast en az 4,5:1; satır %130 yazıda taşmaz | FR-75, NFR-10 | T20 |
| K19 | Kaydırma yalnızca yetkili rolde ve kilitsiz cihazda; panel kapatılırsa istek gitmez | FR-75 | T21 |
| K20 | Basınca ölçek 0,97, 200 ms; onay 350 ms ve bir titreşim; animasyonlar kapalıyken ikisi de anında | NFR-12 | T22 |
| K21 | Altı çizimde renkli zemin yok (boş durum ikonu hariç, 2027-01-01), çizgi 2 dp; koyu temada dolgunun doygunluğu en fazla %15 | NFR-01 | T23, G1 |
| K22 | `lib/` içinde `Icons.` sayısı 0; `AppIcons`'taki her kod fontta var; Apache 2.0 metni lisans sayfasında | NFR-11, FR-70 | T24 |
| K28 | Avatar harflerinin kontrastı iki temada ve gradyan üzerinde en az 4,5:1; "Işıl İnce" → "Iİ" | NFR-10, NFR-11 | T30 |
| K29 | İstatistik kartının tamamı düğmedir ve sağ altında ok vardır; dokununca liste kartın filtresiyle açılır. Ekran okuyucu sayıyı ve "Arızalı cihazların listesini aç" gibi işlemi okur | FR-12, NFR-10 | T19, T28 |
| K30 | Müsait, Zimmetli, Bakımda ve Arızalı kartının ikon kutusu durum etiketiyle aynı renkte (en düşük kontrast 7,22), Toplam cihaz modül renginde; kartta ayrı ünlem yok | NFR-10, NFR-11 | T03, T19, T28 |
| K31 | Ana sayfa, giriş ve kayıtta başlık çubuğu yok; güvenli alan korunur, sayfa adı ekran okuyucuda okunur | NFR-10 | T28, T31 |
| K32 | Giriş ve kayıtta içerik ekranı doldurur; klavye açılınca form kaydırılmadan görünür | NFR-05 | T31 |
| K33 | Talep durumlarının ikonları birbirinden, Açık / İşlemde / Beklemede ikonları cihaz durumlarından farklı; üçgen uyarı yalnızca sorun bildiren durumda | NFR-10 | T04 |
| K34 | Bütün arama kutuları aynı bileşen: 56 dp, açıkta gölgeli, koyuda yüzey tonlu; adı yazı varken de okunur | NFR-10, NFR-11 | T04 |
| K23 | Arama çubuğu üç rolde doğru yazıyı gösterir ve doğru yere gider; QR simgesi okutmayı açar | FR-72 | T25 |
| K24 | 04.59, 05.00, 11.59, 12.00, 17.59, 18.00'de doğru selamlama; özet yalnızca gelen sayılarla; hatada özet yok | FR-73 | T26 |
| K25 | Hızlı işlemler rol tablosuyla aynı; yapılmamış ekranın düğmesi yok | FR-74, R14 | T27 |
| K26 | "Tümünü gör" yalnızca yapılmış listede; dokununca o liste açılır | FR-12 | T28 |
| K27 | Detayda çubuk rol tablosuyla aynı; son bölüm çubuğun altında kalmaz (360 dp, yatay, %130) | FR-18, FR-19, NFR-05 | T29 |

Golden sahnelerine yeni görüntü eklenmez: G1 yeni bileşenleri, G4 - G6 yeni ekranları gösterir. Ana sayfa sahnesinde saat sabittir.
Emülatörde **E7**: üç rolle arama çubuğu, hızlı işlemler ve alt çubuk; `MOB-TEST` ön ekli test cihazında kaydırma işlemi.

### Gün aşılırsa sırayla ertelenecekler (son cila turu, 30-31 Aralık)

1. P6'nın kaydırma işlemi (aynı iş detayda zaten var; satırın görünümü ertelenmez)
2. P8'in çizilen onay işareti (mesaj ve titreşim kalır)
3. P3'ün mini grafiği

P1, P2, P4, P5, P7, P9 ve P10 ertelenmez: sonraki modüller bunların üzerine kurulur, sonradan değiştirmek bütün ekranlara yeniden
dokunmak olur.

## Görsel güzelleştirme (2027-01-01)

Uygulama düz görünüyordu. Yalnızca görünüm değişir; ekran, gezinme, yerleşim, metin, iş kuralı ve paket değişmez. Hepsi tema ve ortak bileşenlerdedir; bu bölüm önceki maddelerle çelişirse bu bölüm geçerlidir.

| Konu | Karar | Yeri |
|---|---|---|
| Sayfa zemini | Açıkta çok hafif indigo tonu, koyuda laciverte yakın; kartlar üstünde ayrılır | `AppSurfaces.page`, tema |
| Kart gölgesi | İki katman, siyah yerine koyu indigo tonlu; köşe 16. Koyu temada gölge yok | `AppShadows.card` |
| Başlık | Genel modülün gradyanı `#283593` ile başlar, aynı tonun açığına geçer. Diğer modüller kendi renginde kalır | `ModuleColors` |
| Liste satırı | Her satır kart yüzeyinde, köşe 16, içi 12, satırlar arası 8; ince çizgi kalkar. Gölge yok (iş kuralı 8). Kart içindeki satırlar (genel arama) düz kalır | `AppListRow` |
| Durum etiketi | Değişmez: renkli zemin, ikon ve yazı zaten vardır. İnce çerçeve denendi, kontrast testini bozduğu için geri alındı | `StatusChip` |
| Okunmamış bildirim | Satırın zemini gri değil, yumuşak indigo | `AppListRow.unreadColor` |
| Boş durum | Modülün yumuşak renginde daire içinde büyük ikon; arama ve filtre sonucu boşsa köşesinde büyüteç. Başlık `titleLarge`, açıklama `bodyLarge`. Hata, çevrimdışı ve tanıtım çizimleri değişmez | `AppIllustration`, `StatusMessage` |
| Geçiş | Yüklenen içerik 200 ms'de belirir; düğmelerin renk değişimi 200 ms. Animasyonlar kapalıysa anında | `AsyncView`, tema |
| Alt menü | Kart yüzeyinde | Tema |

**İkinci tur (aynı gün):** ana sayfa ve Cihazlarım ilk turda neredeyse aynı kalmıştı.

| Konu | Karar | Yeri |
|---|---|---|
| Sayı kartı | Zemin, modülün yumuşak renginin kart yüzeyine karışımı; sayı 36 / 44 kalın; ikon kutusu 48, koyu dolgulu, ikonu açık | `ModulePalette.tint`, `StatCard`, `headlineLarge` |
| Dolgulu ikon | Modül kartında vurgu rengi ve üstündeki yazı rengi; durum sayan kartta durumun iki rengi yer değiştirir | `IconBox.isLarge`, `StatCard` |
| Hızlı işlemler | Daire aynı kalır, zemini vurgu rengi, ikonu üstündeki yazı rengi | `QuickActions` |
| Cihaz satırı | 48'lik dolgulu kutu, kalın model adı. Bilgisayar cihazlar modülünün rengindedir; diğer türler kendi renginde kalır (tür ayrımı, K18) | `AssetTile`, `SpecType.filledColors` |
| Cihaz detayı | Başlık zaten degrade karttı; geçişi belirginleşir: `#1565C0` → `#0D47A1` | `ModuleColors` |
| Talep satırı | Süre ayrı satırdadır ve sığmazsa alt satıra iner, üç noktayla kesilmez | `TicketTile` |

Ölçüt: K1 - K34 geçerlidir. K2'ye yalnızca satır kartının içi için 12 eklenir; K21, `empty` ve `noResults` dışındaki çizimler için geçerlidir. Kontrast testleri iki temada yeşil kalır.

## İş kuralları

1. Ekranda ve ortak bileşende sabit renk, boşluk, köşe, yazı boyutu veya animasyon süresi yazılmaz; hepsi `core/` altındaki
   değişkenlerden gelir.
2. Modül rengi `AppSection`'dan seçilir. Ekran hangi renkte olduğunu kendisi yazmaz.
3. Telefonda animasyonlar kapalıysa (`MediaQuery.disableAnimations`) geçişler ve sayaç anında biter, iskeletin ışığı durur.
4. **"Geri al" yalnızca backend'in gerçekten geri alabildiği işlemde çıkar:** cihazın "Müsait" ↔ "Arızalı" geçişi ve filtre
   temizleme. Cihazda "Geri al" ikinci bir istektir; denetim kaydında iki satır oluşur ve bu gizlenmez. "Emekli" ve yorum silme geri
   alınamaz; onlarda onay diyaloğu sürer (NFR-08). **İstisna, bildirim silme (2026-12-27):** backend silineni geri getiremez, bu yüzden istek
   "Geri al" süresi dolana kadar gönderilmez; uygulama arka plana geçer veya kapanırsa hemen gider (`notifications.md`).
5. Renk tek başına bilgi taşımaz: durum etiketinde ikon ve yazı, sorun kartında ikon kutusu ve başlık vardır.
6. Hero ve FAB etiketleri modül adını içerir (`assets-12`). Sekmeler aynı anda bellekte durduğu için iki sekmede aynı etiket olursa
   Flutter detay açılırken hata verir.
7. Hero yalnızca `ModuleBadge` üzerindedir. Detay yüklenmeden hedefin hazır olması için cihaz türü listeden
   detaya iletilir; tür bilinmiyorsa (QR'dan gelindiyse) genel cihaz ikonu gösterilir.
8. Animasyon yalnızca veri ilk geldiğinde veya değiştiğinde çalışır. Liste satırları kaydırılırken canlandırılmaz, satırda gölge
   kullanılmaz.
9. Üçüncü taraf çizim veya fotoğraf eklenmez. Kaynaklar: Material Symbols Rounded (Apache 2.0), kodla çizim ve Inter (OFL 1.1).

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
- **Son cila turu (Adım 14b):** her ekran bu dosyadaki K1-K34 ile tek tek gözden geçirilir.

## Test senaryoları

**Kabul kriterleri** (her kalite ilkesinin ölçülebilir karşılığı)

| No | İlke | Kriter | Gereksinim | Test |
|---|---|---|---|---|
| K1 | Tutarlılık | `lib/screens/` ve `lib/widgets/` içinde sabit renk, `fontSize`, sayısal `EdgeInsets`, `SizedBox`, köşe ve animasyon süresi sayısı **0** | NFR-11 | T01 |
| K2 | Boşluk ve biçim | Boşluklar yalnızca 4 (parça içi), 8, 12 (yalnızca satır kartının içi), 16, 24, 32, 48; köşe 16 veya tam yuvarlak; gölge üç seviye | NFR-11 | T02 |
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
| K14 | Görünüm sabitliği | Golden görüntülerin hepsi eşleşir (Adım 8.5'te 24, 2026-12-28'de 106, 2026-12-29'da 110) | NFR-05, NFR-11 | G1 - G19 |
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

**Bilinen kısıt (karar 2026-12-29).** Tablette detay ekranının alt düğmeleri en fazla 720 dp genişliktedir, kartlar tam genişliktedir; düğmeler kartlardan biraz içeride
durur. İşlevi etkilemez, düzeltilmeyecek.
