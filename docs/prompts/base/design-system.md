# Prompt: Tasarım Sistemi ve Ek Ekranlar

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanı: `docs/modules/design-system.md`

**Durum:** Onaylandı · **Tarih:** 2026-12-26 · **Adım:** 8.5

## 1. Rol ve bağlam

Kıdemli bir Flutter ve UI/UX geliştiricisi olarak çalışıyorsun. Adım 8 bitti: giriş, kayıt, parola, role göre menü, ana sayfa, cihaz
listesi, detayı, formu ve QR okutma çalışıyor; 341 test geçiyor, analiz temiz. Ekranlar işlevsel ama sade: tek tohum renk, sistem
yazı tipi, dönen yükleme göstergesi. Modül renkleri, iskelet yükleme, tanıtım, yardım ve hakkında ekranları henüz yok. Talepler, zimmet,
bakım, bildirim, rapor ve yönetim bölümleri `ComingSoonScreen` gösteriyor.

## 2. Amaç

Uygulamanın tek bir tasarım diliyle, tutarlı ve erişilebilir görünmesi; Adım 9'dan itibaren her ekranın hazır bileşenlerden
kurulması; ilk kullanımda uygulamanın kendini anlatması.

- **FR:** FR-67, FR-68, FR-69, FR-70
- **NFR:** NFR-01, NFR-02, NFR-05, NFR-08, NFR-10, NFR-11, NFR-12, NFR-13
- **AC:** AC-24, AC-25, AC-26, AC-27
- **R:** R05, R06, R07, R08, R32

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/05-ui-ux-guidelines.md` | "Görsel tasarım dili": bütün değerler |
| `docs/modules/design-system.md` | Tamamı |
| `docs/02-functional-requirements.md` | FR-67 - FR-70, NFR-11 - NFR-13, AC-24 - AC-27 |
| `docs/03-technical-architecture.md` | Katmanlar, paketler, saklama |
| `docs/modules/auth.md`, `dashboard.md`, `assets.md` | Değişmeyecek davranışlar |
| `lib/core/app_theme.dart`, `app_router.dart`, `app_menu.dart`, `permissions.dart` | Genişletilecek yapı |
| `lib/widgets/`, `lib/screens/` | Taşınacak ekranlar |
| `android/app/src/main/res/` altındaki `launch_background.xml` dosyaları | İlk karenin rengi |
| Inter 4.1, `github.com/rsms/inter` sürüm sayfası | Üç font dosyası ve `LICENSE.txt` |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- `backend/` ve `database/` değişmez. Yeni API isteği eklenmez.
- `lib/repositories/`, `lib/models/` ve mevcut provider'lar değişmez. İstisna: yeni `settings_provider.dart`.
- Yeni paket yalnızca `shared_preferences`. İskelet, sayaç, zaman çizelgesi, çizim, font ve sürüm bilgisi için paket eklenmez.
- Inter dosyaları değiştirilmez, kırpılmaz. Başka font, çizim, fotoğraf veya ikon seti eklenmez.
- Hiçbir markanın adı, logosu, rengi veya ekran düzeni kopyalanmaz.
- Genel arama (FR-71), tema seçimi (FR-54) ve talep geçmişi (FR-31) bu adımda yazılmaz.
- Davranış sınayan mevcut test beklentisi değiştirilmez.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır.
- Parola ve token hiçbir dosyaya, çıktıya veya ekran görüntüsüne yazılmaz.

## 5. Adımlar ve onay noktaları

Kod yazmadan önce mevcut listenin kaydırma kare süresini profile sürümünde ölç ve not et (E6'nın "önce" değeri).

1. **Parça 1: Değişkenler ve tema (NFR-11, NFR-12)**: renkler, boşluk, köşe, gölge, yazı, süreler, 300 ms sayfa geçişi, Inter ve
   lisans kaydı. Test: T01 (yeni kurallarla), T02, T03, T07'nin geçiş kısmı, T08.
2. **Parça 2: Bileşenler (NFR-01, NFR-08, NFR-10, NFR-13)**: `modules/design-system.md` "Bileşenler" tablosu. `AsyncView` eski
   çağrılarla çalışmaya devam eder. Test: T04, T05, T06, T07, T09'un titreşim kısmı, T10.
3. **DUR 1:** Bileşen panosunun açık ve koyu görüntüsünü göster. Kullanıcı renkleri ve tarzı onaylamadan ekranlara geçme.
4. **Parça 3: Ek ekranlar (FR-67 - FR-70)**: açılış, tanıtım, yardım, hakkında; rotalar ve "Diğer" satırları. Test: T11 - T14, T16.
5. **Parça 4: Adım 6-7 ekranlarının geçişi (NFR-01, NFR-11)**: giriş, kayıt, parola, ana sayfa, "Diğer". Test: T15.
6. **Parça 5: Adım 8 ekranlarının geçişi (NFR-01, NFR-08, NFR-11)**: liste, detay, form, okutma; Hero, "Geri al", `AppTimeline`;
   12'lik `md` silinir. Test: T01, T09, T10, T15, T17.
7. **Parça 6: Golden (NFR-05, NFR-11)**: G1 - G6, `golden` etiketi. 24 görüntünün her birine bak.
8. **DUR 2:** Emülatörde E1 - E6. Sonuçları ve ekran görüntülerini göster.

Her parçada `flutter test -j 4` ve `flutter analyze` geçince o parça commit'lenir. Test sayısı ve değişen beklentiler yazılır.
Doküman ile kod çelişirse veya mevcut bir davranış testi geçmezse **DUR** ve sor.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/core/app_theme.dart`, `app_colors.dart`, `app_motion.dart`, `app_info.dart`, `assets/fonts/`, `pubspec.yaml` |
| 2 | `lib/widgets/`: `gradient_header`, `module_badge`, `initials_avatar`, `skeleton`, `app_illustration`, `animated_count`, `module_fab`, `app_sheet`, `app_refresh`, `app_timeline`, `section_card` (`.dart`); `lib/core/app_haptics.dart`; güncellenen `async_view.dart`, `status_chip.dart`, `form_widgets.dart` |
| 3 | `lib/screens/startup/`, `intro/`, `help/`, `about/`; `lib/services/settings_storage.dart`; `lib/providers/settings_provider.dart`; `app_router.dart`, `app_menu.dart`, `permissions.dart`, `main.dart`; `launch_background.xml` |
| 4 | `lib/screens/auth/`, `lib/screens/home/`, `lib/screens/more/`, `coming_soon_screen.dart` |
| 5 | `lib/screens/assets/` |
| 6 | `test/golden/`, `dart_test.yaml` |
| Test | `test/core/`, `test/widgets/`, `test/screens/` altında `lib/` ile aynı yapı |

Sohbette gösterilecekler: her parçada kısa özet, test sayısı ve commit; DUR 1'de pano görüntüsü; DUR 2'de emülatör sonuç tablosu.
Ekran görüntüleri `docs/screenshots/adim85-*.png` adıyla kaydedilir.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K15; AC-24 - AC-27
- **Otomatik testler:** T01 - T17, G1 - G6
- **FR karşılığı:** FR-67 → T11 · FR-68 → T12 · FR-69 → T13 · FR-70 → T14
- **Emülatör:** E1 - E6, profile sürümü, bulut backend'i. Parola ekrana, çıktıya ve dosyaya yazılmaz; bir hesapta iki giriş denemesi
  başarısız olursa dur ve sor.
- **Komutlar:** `flutter analyze` 0 sorun, `flutter test -j 4` tamamı geçer (golden dahil, bu Mac'te).

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt yazılır.

- [ ] FR-67 - FR-70'in her birinin kodu ve testi var mı?
- [ ] T03'ün yazdığı en düşük kontrast 4,5 veya üstünde mi? Değeri kaç?
- [ ] T01 kaç sabit değer buldu? Sıfır mı?
- [ ] Mevcut testlerden hangilerinin beklentisi değişti? Hepsi yalnızca görünüm müydü?
- [ ] `git diff` içinde `backend/`, `lib/repositories/` veya `lib/models/` var mı? (Olmamalı)
- [ ] `pubspec.yaml`'a `shared_preferences` dışında paket eklendi mi? (Olmamalı)
- [ ] Hero ve FAB etiketleri sekmeler arasında farklı mı? Hangi test deniyor?
- [ ] "Animasyonları azalt" açıkken hareket eden bir şey kaldı mı?
- [ ] Kaydırma kare süresi önce ve sonra kaç ms?
- [ ] Yardım'da henüz çalışmayan bir özelliği anlatan soru var mı? (Olmamalı)
- [ ] Doküman ile kod aynı mı?
- [ ] Gizli bilgi veya sahte veri sızdı mı?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Görünüm değişirken davranış bozulur | Adım 8'de emülatörde bulunan hatalar geri gelir | Modül modül geçiş, ayrı commit, T15; üç düzeltmenin testleri aynen kalır |
| Sekmelerde aynı Hero / FAB etiketi | Detay açılırken uygulama hata verir | Etikette modül adı; T17 |
| İskelet ışığı bitmeyen animasyondur | `pumpAndSettle` kullanan testler zaman aşımına düşer | Yükleme testleri `pump(süre)` kullanır; T10 veri gelince durduğunu sınar |
| `AnimatedCount` testlerde ilk karede 0 gösterir | Sayı arayan mevcut testler kırılır | Test geçişin bitmesini bekler; beklenen sayı değişmez |
| Inter, Roboto'dan geniştir | 360 dp'de ve %130 yazıda taşma | T16 ve golden, gerçek fontla |
| Golden görüntüsü Linux'ta farklı çıkar | GitHub Actions boşuna kırmızı olur | `golden` etiketi, CI'da atlanır, README'de yazılır |
| Fontlar uygulamayı büyütür | Üç dosya toplam 1,25 MB (ölçüldü) | Yalnızca üç kalınlık; APK boyutu önce ve sonra yazılır |
| 8 GB bellekli Mac'te emülatör takılır | Yanlış yavaşlık sonucu | Profile sürümü; yalnızca önce/sonra karşılaştırması |
| Adım bir günden uzun sürer | Adım 9 kayar | Parça 1-3 önce biter; cila niteliğindeki kalanlar Adım 14b'ye bırakılır ve yazılır |

## 10. Sonuç ve sapmalar

**Ek istek (2026-12-26, onaylandı).** DUR 1'de kullanıcı tasarımın daha premium olmasını istedi. 1-9. bölümler değiştirilmedi;
farklar buradadır. Ayrıntı: `docs/modules/design-system.md` "Premium eki".

| Parça | Eklenen | Test |
|---|---|---|
| 2 düzeltmesi | P3 kart ve mini grafik, P6 satır, P8 basma ve onay, P9 çizimler, P10 ikon fontu; yenilenen pano, sonra yeniden **DUR 1** | T18 - T20, T22 - T24 |
| 4 | P1 arama çubuğu, P2 selamlama, P4 hızlı işlemler, P5 bölüm başlıkları | T25 - T28 |
| 5 | P6 kaydırma işlemi, P7 detay başlığı ve alt çubuk | T21, T29 |

- **Kısıt değişiklikleri:** ikon seti eklenmez kuralı Material Symbols Rounded için kalktı (paket yine yok); `models/`,
  `repositories/` ve provider kısıtına üç dosyalık istisna açıldı.
- **Onayla gelen üç madde:** avatar kontrastı, Türkçe baş harf testi, koyu temada düşük doygunluklu çizim (K21, K28, T30).
- **Pano onayıyla gelen iki düzeltme:** uzun cihaz adı iki satıra iner; mini grafiği olmayan istatistik kartında açıklama ve
  "Listeyi gör ›" vardır (K29, T19). DUR 1 böylece onaylandı (2026-12-26).
- **Parça 3 (2026-12-26):** değişen beklentiler yalnızca menü listeleridir: "Diğer"e Yardım ve Hakkında eklendiği için
  `app_menu_test`, `navigation_test` ve `app_theme_test` listelerine bu iki satır yazıldı. Testlerin bulduğu iki hata düzeltildi:
  son tanıtım sayfasında gizlenen "Atla" ekran okuyucuda kalıyordu; açılışın hata durumunda uygulama adı 360 dp ve %130 yazıda
  taşıyordu. Android 12 ve üstü kendi açılış ekranını gösterdiği için `values-v31` ve `values-night-v31` eklendi.
- **Parça 2 beklentileri:** `CircularProgressIndicator` arayan dört test iskeleti arar oldu.
- **Parça 4 (2026-12-26):** değişen beklentiler görünümle ilgilidir: `SummaryCard` → `StatCard`, "Merhaba" → "Günaydın", hizalama testi
  başlık kartına, genişlik testi form kartına bakar. Selamlamanın saati testte sabitlenebilsin diye `ItOpsApp`'e `clock` eklendi.
  Selamlama, arama ve hızlı işlemler yükleme ve hata sırasında da görünür; bunun için `StatusMessage` kaydırılan sayfanın içinde
  kendisi kaymaz oldu.
- **Parça 4 rötuşları (2026-12-26):** onaydan sonra beş değişiklik istendi: başlık çubuğu kalktı, durum kartları etiket rengini aldı,
  ünlem ve "Listeyi gör ›" kalktı, giriş ve kayıtta marka alanı büyüdü (K29 - K32, T31). Testler sayfayı artık başlık çubuğundan
  değil, sayfa adından tanır (`pageTitle`).
- **Parça 5 (2026-12-26):** değişen beklentiler görünümle ilgilidir: "Durum değiştir" → çubuktaki "Durumu değiştir"; kilitli cihazda kapalı düğme
  yerine nedeni yazar; "Düzenle" üst çubuktan alttaki çubuğa geçti; filtre seçenekleri menü yerine panelde; satır `ListTile` yerine
  `AppListRow`. `AssetListProvider`'a durum değiştirmenin yanında filtreleri geri yükleme eklendi (filtre temizlemede "Geri al" için).
  Fatura ikonu eklendi, ikon sayısı 64 oldu. 12'lik `md` boşluğu silindi. Kaydırılan satırda panel açılırken satır hemen yerine döner.
- **Yeni kriterler:** K16 - K32, AC-29 - AC-31, E7. FR-72 → T25 · FR-73 → T26 · FR-74 → T27 · FR-75 → T20, T21 · FR-76 → T19
- **Yeni risk:** Android'in kenardan geri hareketi ile satır kaydırması karışabilir; kenardan başlayan hareket sisteme bırakılır, E7'de
  denenir.

- **Tarih ve commit'ler:** 2026-12-26. `df5df4e` (tema), `ddae149` ve `cfa7d53` (bileşenler), `fac64f3` (ek ekranlar), `9c3bd35` ve `f4b3e83`
  (ana sayfa, giriş, rötuşlar), `8438760` (cihaz ekranları), `02101ac` (golden) ve kapanış commit'i.
- **Test sonucu:** 498 test geçti (24'ü golden), analiz 0 sorun.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut)

| No | Sonuç |
|---|---|
| E1 | Geçti. Açılış videoya alındı ve karelerin renkleri ölçüldü: açık ve koyu temada beyaz veya siyah kare yok. İkinci açılışta tanıtım çıkmadı |
| E2 | Geçti; üç rolde özet, kartlar ve sorular doğru. Lisans listesinde Inter ve Material Symbols var |
| E3 | Geçti; durum değiştirme ve "Geri al" `MOB-TEST-002` ile. Filtre paneli emülatörde açılmadı, yalnızca testli |
| E4 | Geçti; koyu tema, 800 dp, yatay |
| E5 | Geçti; animasyonsuz gezinmede eksik bilgi yok |
| E6 | Ortalama kare süresi 48,3 ms'den 50,5 ms'ye çıktı (%4,5, sınır %10). İki sürüm art arda, aynı kaydırmalarla ölçüldü |
| E7 | Geçti; arama çubuğu üç rolde, kaydırma işlemi, alt çubuk. Mini grafik sunucunun `ticketTrend` cevabıyla aynı (AC-31) |

- **Bulunan ve düzeltilen hatalar (emülatör, önce testi yazıldı):** tanıtımda durum çubuğu simgeleri açık temada görünmüyordu;
  çalışan arama çubuğuna dokununca gereksiz kamera izni soruluyordu; aramadan "Cihaz ekle" veya okutmaya gidip dönünce klavye
  kendiliğinden açılıyordu.
- **Sapmalar:** yukarıdaki maddeler. Kare süresi kod öncesinde değil, sonunda eski commit (`cd525d6`) ayrıca derlenerek ölçüldü.
- **Öz denetim cevapları:**
  - FR-67 - FR-70 ve FR-72 - FR-76'nın kodu ve testi var mı? Evet (T11 - T14, T19 - T27).
  - En düşük kontrast kaç? Açık temada 5,12, koyu temada 6,61 (T03).
  - T01 kaç sabit değer buldu? 0. Çizim dosyasındaki yay koordinatları için tek ve açık bir istisna var.
  - Değişen beklentiler yalnızca görünüm müydü? Evet; parça parça yukarıda yazılıdır.
  - `backend/`, `lib/repositories/`, `lib/models/` değişti mi? `backend/` ve `database/` değişmedi. `report_repository.dart` ve
    `dashboard_summary.dart` onaylı istisnayla değişti.
  - Başka paket eklendi mi? Hayır, yalnızca `shared_preferences`.
  - Hero ve FAB etiketleri farklı mı? Evet (T17).
  - "Animasyonları azalt" açıkken hareket kaldı mı? Testlerde ve emülatörde görülmedi.
  - Yardım'da çalışmayan bir özellik var mı? Hayır.
  - Gizli bilgi veya sahte veri sızdı mı? Hayır; parola yalnızca değişken olarak kullanıldı.
- **Denenmeyenler:** gerçek telefon, titreşimin hissi, yeni çerçeveyle QR okutma (yalnızca görünümü görüldü), ekran okuyucuyla gezinme.
- **Adım 14b'ye bırakılanlar:** uygulama ikonu (Android'in ilk karesinde hâlâ Flutter logosu var); listede "Kaydedildi" mesajı "Cihaz ekle"
  düğmesinin altına kısmen biniyor.
- **Güncellenen dokümanlar:** `02`, `03`, `05`, `07`, `modules/design-system.md`, `modules/dashboard.md`, `CLAUDE.md`, `PROMPT_LOG.md`.
