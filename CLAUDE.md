# CLAUDE.md | ITOps Mobile (Mobil Yazılım Geliştirme dersi)

Her oturumda önce bu dosya okunur. Kararlar değişirse (kullanıcı onayıyla) burası güncellenir.

**Her devam edişte:** `docs/07-requirements-checklist.md` okunur (isterler, yol haritası, sıradaki adım); adım bitince güncellenir.

## Ders ve amaç
- Ders: Mobil Yazılım Geliştirme, dönem projesi. Hoca duyurusu: `docs/00-hoca-duyurusu.md` (gereksinimlerin ana kaynağı).
- Proje: ITOps Manager backend'ine (Spring Boot REST API, PostgreSQL, JWT, 3 rol) bağlanan Flutter mobil uygulaması.
- Repo: https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager
- Excel bilgileri girildi (kullanıcı teyidi, 2026-12-16).
- Teslim: **2027-01-03**, zip olarak. **Gösterim: 3 - 13 Ocak**, hoca herhangi bir gün haber vermeden isteyebilir; sistem 15 Ocak'a kadar her gün çalışır tutulur.

## Hocanın şartları (özet)
- Flutter + Dart, Android veya iOS'ta çalışır.
- En az 15 tablo/koleksiyon (backend şeması), en az 15 ekran.
- Online backend; mock/statik veri yok.
- Auth: kayıt, giriş, çıkış, oturum. Çoklu rol, rol bazlı menü, işlem bazında (CRUD) yetki; yetki backend'de de uygulanır.
- Loading / Error / Empty durumları, responsive tasarım.
- **PDD:** önce doküman, sonra prompt, sonra kod, sonra test. Kullanılan her prompt `docs/prompts/PROMPT_LOG.md`'ye yazılır. Doküman ile kod tutarlı tutulur.

## Klasörler
- Değişiklik **yalnızca bu klasörde ve bu repoda** yapılır. `YMG3-ITOps-Manager` ve `YDG3-ITOps-Manager` başka derslerindir, dokunulmaz.
- Backend (Spring Boot) Adım 4a'da bu repoya `backend/` ve `database/` olarak kopyalanır; mobil için gereken değişiklikler bu kopyada yapılır. Kaynağı README'de yazar.

## Çalışma kuralları
- Kod yazmadan önce ilgili doküman ve modül dosyası hazır ve kullanıcı onaylı olmalı.
- Açıklamalar Türkçe, kod/sınıf/değişken isimleri İngilizce.
- Adım adım ilerle, kullanıcı öğrenmek ve hocaya anlatmak istiyor. Bir adım bitince dur, sonrakine onaysız geçme.
- Kullanıcıya ait kararlar soru olarak, seçeneklerle sorulur (önerilen seçenek belirtilir).
- Commit ve push yalnızca kullanıcı onayıyla, küçük ve anlamlı parçalar halinde yapılır. Commit tarihi değiştirilmez.
- Denenmemiş bir şey "çalışıyor" diye yazılmaz.
- Her adımın başında ve sonunda docs/00 ve docs/07 karşılaştırılır; duyuruyla çelişen bir karar olursa kullanıcıya sorulur.
- Kullanıcının yerel veritabanlarına (`iots_manager`, `iots_manager_test`, `boutique_db`, `butiksite`, `cms`, `lms`) dokunulmaz; mobil proje ayrı bir veritabanı kullanır.
- **Prompt günlüğü:** Sonuç getiren önemli bir prompt'tan sonra prompt'un düzenlenmiş hali (durum, neden, prompt, sonuç) kullanıcıya gösterilir ve "ekleyeyim mi?" diye sorulur. Yalnızca onaylanırsa `docs/prompts/PROMPT_JOURNAL.md`'ye eklenir. Kısa onay mesajları için sorulmaz.
- **Prompt dosyaları (2027-01-01):** konu, katman ve role göre klasörlerdedir; rehber `docs/prompts/README.md`. Ortak bölümler elle değiştirilmez: `base/system-context.md`, `module-context.md` veya
  `docs/modules/` değişince `python3 tool/sync_prompts.py` çalıştırılır, yoksa CI kırmızı olur.
- **Prompt standardı:** Adım 8'den itibaren her modül prompt'u `docs/prompts/PROMPT_STANDARD.md`'ye uyar; uyulmayan bölüm
  gerekçesiyle belirtilir.
- Gizli bilgi (token, parola, .env) commit edilmez.

## Kesinleşen kararlar (2026-12-16)
- Backend: mevcut Spring Boot + PostgreSQL (Firebase değil).
- Platform (2026-12-22 güncellendi): şimdilik **yalnızca Android** (duyuruda biri yeterli). Deneme Android emülatöründe. iOS süre nedeniyle kapsam dışı (2026-12-25).
- Mobil mimari (Adım 3): durum yönetimi Provider + ChangeNotifier, navigasyon `go_router`, HTTP `dio`, token `flutter_secure_storage`. Ayrıntı: `docs/03`.
- Görünüm (Adım 3, 2026-12-26'da genişledi): Material 3, indigo (`#283593`), modül başına vurgu rengi, gömülü Inter, 8 pt ızgara;
  telefonda alt menü, tablette yan ray. Değerler: `docs/05`; bileşenler: `docs/modules/design-system.md`.

## Mevcut durum (2027-01-01): teslime hazır
- **Proje tamam, teslim 2027-01-03 (zip), gösterim 3 - 13 Ocak arasında herhangi bir gün.** Zorunlu isterlerin hepsi (R01 - R33) ✅; R34 (iOS) kapsam dışı. 32 ekran, 22 tablo, 45 FK, 1811 mobil (110 golden), 252 backend ve 47 betik testi; sürüm 1.0.1.
- **Kod ve doküman kapalıdır:** yalnızca kullanıcı isterse değişir. Sonuç: `docs/prompts/release/final-release.md` Parça 11; özet: `PROMPT_JOURNAL.md` Kayıt 18.6.
- **Uyanık tutma (15 Ocak'a kadar):** asıl çözüm cron-job.org "Sunucu uyanık" (5 dakikada bir, gece gündüz, `/api/health/live`; kullanıcının hesabında). `keep-awake.yml` yedektir, güvenilir çalışmadı, kaldırılmaz.
- **Neon kotası:** uyanık sunucu son bağlantıyı bırakmadığı için Neon uyuyamıyordu (en az 90 / 100 CU-saat). Çözüm iki Render değişkeni: `SPRING_DATASOURCE_HIKARI_MINIMUMIDLE=0`, `SPRING_DATASOURCE_HIKARI_IDLETIMEOUT=120000`. Yerelde doğrulandı; kullanıcı ekleyince
  bulutta doğrulanır (`tool/system_check.sh neon`). Yedek yol ve izleme tablosu `docs/03` "Uyanık tutma".
- **Canlı gösterim akışı** `docs/gosterim-gunu.md`'dedir ve 2027-01-01'de bulutta prova edildi (iz: bir silme satırı ve girişler). Lojistik'in açıklaması "Sevkiyat ve depo" kalır. Yetki reddi: `tool/show_forbidden.py`.
- **Teslim zip'i:** `python3 tool/make_delivery_zip.py` (son commit, üç video, TESLIM.md; Masaüstü). Yeni commit'ten sonra yeniden üretilir; kullanıcı gönderir.
- `tool/screen_texts.py` prompt'lardaki "Kodda geçen diğer metinler" satırını üretir; kod değişince çalıştırılır, yoksa CI kırmızı olur.
- Aşağıdaki satırlar adımların geçmişi ve hâlâ geçerli kurallardır; sayılar o günküdür.
- Flutter 3.47.5, Dart 3.13.4. Adım 5 (Flutter temeli) tamam: tema, API istemcisi, token deposu, ortak widget'lar,
  geçici açılış ekranı; 85 test. Emülatörde (Pixel_8, API 36) buluta bağlandığı görüldü (2026-12-22).
- İlk Gradle derlemesi ~6 GB indirdi (NDK vb.); disk dar, derleme öncesi boş alan kontrol edilir.
- Adım 0-4b tamam: `docs/01`-`06` onaylı. `docs/modules/` şablonları 11 başlıklı, içerikleri modül adımlarında dolduruldu.
- Backend bu repoda (`backend/`, `database/`); o gün 228 test. Canlıda: `https://mobil-itops-manager.onrender.com`
  (Render, Docker, ücretsiz plan) + Neon PostgreSQL 18.7 (Frankfurt, `neondb`), demo veriyle. Üç rolle canlıda denendi.
- Ücretsiz planda servis 15 dk sonra uyur; uyanma 75,7 sn ölçüldü, mobil bekleme sınırı 120 sn (`docs/03`).
- Gizli değerler yalnızca Render ortam değişkenlerinde ve yerelde `~/.itops-env`'de; sohbete ve repoya yazılmaz.
- Render yalnızca `backend/` klasörü değişince ve CI yeşilse deploy eder; doküman ve mobil commit'leri deploy başlatmaz.
- Adım 6 (Auth modülü) tamam: giriş, kayıt, parola, oturum, `go_router`; 146 test, emülatörde bulutla denendi.
- Adım 7 (navigasyon, role göre menü, ana sayfa) tamam: 202 test, emülatörde bulutla üç rolle denendi. Yapılmamış bölümler
  `ComingSoonScreen` gösterir; her modül kendi ekranını `app_router.dart` içindeki `_sectionRoute`'a bağlar.
- `flutter test` aynı anda iki süreçte çalıştırılmaz (`build/` içinde çakışır); tek süreçte `-j` kullanılır.
- Kapsam üç katman: **A** zorunlu (bütün modüller, kategori / departman yönetimi, denetim kaydı),
  **B** fark yaratan (QR, yenileme ve sonsuz kaydırma, kalıcı tema, çevrimdışı okuma), **C** kalite (CI,
  `integration_test`, erişilebilirlik, APK, video, README, bağımsız denetim). Günlük takvim: `docs/07` bölüm 4.
- **Risk kuralı:** arıza kaydı (FR-65, FR-66) kapsam dışıdır (karar 2026-12-28). Form taslağı (FR-64) da
  kapsam dışıdır (karar 2026-12-31). A katmanı ve teslim paketi ertelenmez.
- Her modül `docs/07`'deki "Modül bitiş kontrolü" tamamlanmadan bitmiş sayılmaz.
- Adım 8 (cihazlar, QR) tamam: 341 test, emülatörde bulutla üç rolle denendi. Bulutta `LT-0135` (eski adı `MOB-TEST-001`) "Emekli"
  olarak kalıcıdır.
- Emülatör denemesi profile sürümüyle yapılır (`flutter build apk --profile`, bulut ayarıyla); debug sürümü bu Mac'te
  emülatörü takıyor.
- Bulutta `LT-0136` (285 numara, eski adı `MOB-TEST-002`) cihazı "Müsait" durumundadır; Adım 10 (zimmet) ve Adım 12 (bakım) denemelerinde
  kullanılacak, **emekliye ayrılmaz**. Her deneme sonunda "Müsait" bırakılır.
- Adım 8.5 (tasarım sistemi, açılış, tanıtım, yardım, hakkında) tamam: 498 test (24 golden), emülatörde bulutla üç rolle denendi.
  Yeni ekranlar `lib/widgets/` bileşenleriyle kurulur; ikon eklemek için `tool/icon_names.txt` ve `tool/build_icon_font.sh`.
  Golden yenileme: `flutter test --update-goldens test/golden`, yenilenen görüntüye bakılır.
- GitHub Actions (`.github/workflows/ci.yml`) her push'ta mobil ve backend testlerini çalıştırır. Push'tan sonra sonucu `gh run watch` ile
  izlenir; Maven Central 429 verirse `gh run rerun <no> --failed`. Golden testleri yalnızca bu Mac'te.
- Adım 9 (talepler, yorum, GitHub Actions) tamam: 608 test (32 golden), 15 ekran, emülatörde bulutla üç rolle denendi. Bulutta talep #309 ve
  #310 Kapalı olarak kalıcıdır. Sayfalı listeler `PagedListProvider` ve `PagedListView` ile kurulur.
- Emülatörde parola yalnızca giriş ekranı görüldükten sonra yazılır; betik bunu denetler.
- Ana sayfa sayıları, kayıt değişince ve ana sayfaya dönülünce kendiliğinden yenilenir (2026-12-27, emülatörde bulutla denendi).
  Yeni modül repository'sinin `changes` bildirimini `home_screen.dart`'ta bağlar.
- Adım 10 (zimmet) tamam: 727 test, 18 ekran, emülatörde bulutla üç rolle denendi (2026-12-27). Bulutta #394, #395 ve #396 numaralı test
  zimmetleri kapalı olarak kalıcıdır; `LT-0136` "Müsait" ve "İyi".
- Emülatör `-gpu host -dns-server 8.8.8.8` ile açılır; yoksa bellek azken yavaşlar, yazılan metin bozulur. Derlemeden kalan Gradle süreci
  denemeden önce kapatılır.
- Android geri tuşu sekmeden Ana sayfaya döner, Ana sayfada çıkar (2026-12-27; 741 test, emülatörde denendi).
- Adım 11 (bildirimler, profil, ayarlar) tamam: 846 test (52 golden), 21 ekran, emülatörde bulutla üç rolle denendi (E0-E9, 2026-12-28).
  Bulutta 1651 numaralı bildirim kalıcı silindi. İnternet açıkken arka planda silme yalnızca testli.
- Emülatörde "Geri al" gibi süreli mesajlar `uiautomator` ile yakalanamıyor (okuma 5 sn'yi aşıyor); koordinatla dokunulur, önce internetsiz prova edilir.
- Emülatör, kullanıcı Docker (Jenkins) ve diğer Claude oturumu için "kapattım" demeden açılmaz; o süreçlere dokunulmaz.
- Bakım ve garanti hatırlatmaları sunucu açılınca günde bir kez üretilir (`5aaca16`, 2026-12-28; bulutta 135 bildirim, beklenenle aynı; 246 backend testi). Emülatör
  denemelerinde her yeni günün ilk açılışında bildirim ve denetim sayısı artabilir. `POST /notifications/generate` çağrılmaz. `itops_mobile_test` ile sunucu açılmaz: kalıcı
  denetim satırı günlük üretim testlerini bozar.
- Adım 12 (bakım ve raporlar) tamam: 1024 test (76 golden), 24 ekran, emülatörde bulutla üç rolle denendi (E0-E9, 2026-12-28). Bulutta bakım #200
  (Tamamlandı) ve #201 (İptal edildi) kalıcıdır; `LT-0136` "Müsait" ve "İyi". Grafikler `lib/widgets/charts/` ile çizilir, `fl_chart` yalnızca orada.
- Emülatörde klavye açıkken kaydırma harf yazar: betik önce klavyeyi kapatır, göndermeden önce metni ekrandan doğrular.
- Adım 13 (kullanıcı ve rol yönetimi, kategori, departman, denetim kaydı, genel arama) tamam: 1229 test (106 golden), 32 ekran, emülatörde bulutla üç rolle
  denendi (E0-E9, 2026-12-28). Bulutta kategori #21 "Tablet" ve pasif departman #26 "Kalite Güvence" kalıcıdır; Fatma Şahin (#110) aktif Çalışan,
  Burak Arslan (#9) "Onay bekliyor" (dokunulmaz).
- Emülatörde silinemeyen kayıt riski olan ret denemesi, kontrol telefondaysa internet kapalıyken yapılır.
- Adım 14, Parça 1 (zorunlu kapanış) yapıldı (2026-12-28): doküman ile kod karşılaştırıldı, farklar düzeltildi, `docs/prompts/testing/testing.md` dolduruldu. Test türleri,
  sayıları ve AC tablosu oradadır; test sayısı değişince orası da güncellenir. Onaylandı.
- Adım 14, Parça 3 (uçtan uca testler) yapıldı (2026-12-29): `integration_test/` emülatörde bulutla geçti: üç rol iki kez, AC-15 bir kez. 1235 mobil test. Yalnızca
  `tool/integration_test.sh` ile başlatılır; kurallar `docs/prompts/testing/testing.md` "Buluta yazma güvenliği"ndedir. Bulutta talep #311 ve bakım #202 kalıcıdır; AC-15 bulutta yeniden çalıştırılmaz.
- Senaryo hesapları: Ahmet, Deniz, Kerem. 2027-01-01'den beri 61 hesabın parolası aynıdır (`DEMO_PASSWORD`). AC-15'in cihazı `LT-0126` (Kerem, "Zimmetli").
- Bulut bir kez yaklaşık 13 dakika uyanmadı (2026-12-29; araştırma ve uyanık tutma planı: `docs/prompts/release/final-release.md` Parça 9): deneme, video ve teslimden önce `/api/health` 200 görülmelidir.
- Adım 14, Parça 4 (erişilebilirlik) yapıldı (2026-12-29): `test/accessibility/` 31 ekranı denetler; 1639 mobil test, Parça 7'den sonra 1800 (kontrast ve golden yalnızca bu Mac'te). Yeni ekran `checked_screens.dart`'a eklenir. Dokunulan kart ve satır
  `Pressable` ile kurulur. TalkBack'te gezinmek için kaydırma `adb emu event mouse` ile gönderilir (`input swipe` algılanmaz); parola TalkBack kapalıyken yazılır.
- Adım 14, Parça 5 (son cila) yapıldı (2026-12-29): uygulama ikonu ve açılış işareti `tool/build_app_icon.py` ile üretilir. Sekme sayfası `AlignedAppBar`, form `validateForm` ve
  `UnsavedChangesScope` kullanır; yüzen düğmesi olan yeni sekme `app_scaffold.dart`'taki listeye eklenir. Yönetici hesabının adresi `ahmet.yilmaz@itops.local`'dır (`demo` yok).
- Parça 5 onaylandı (ikon, açılış, avatar renkleri, 6 golden; 2026-12-29).
- Adım 14, Parça 7 (çevrimdışı okuma, FR-63) kodu ve testleri yapıldı (2026-12-29, bir gün öne alındı): beş liste (bakım dahil), 1800 mobil test (110 golden), release APK derlendi. Kopya `ListCache` ile kullanıcı ve role bağlıdır; modele alan eklenirse `toCacheJson`'a yalnızca satırda görünen ve hassas olmayan alan yazılır. Çevrimdışıyken arama ve
  filtreler kapalıdır (`OfflineFilterNote`), QR simgesi nedenini söyler. Onaylandı.
- Bağımsız denetim (Parça 6) kapatıldı (2026-12-31): rapor ve "Kapanış" `docs/reviews/`'dedir. 1805 mobil (110 golden), 252 backend testi. E3 release sürümüyle geçti, AC-20 tamam.
- **Form taslağı (FR-64, AC-21) kapsam dışı** (karar 2026-12-31); yeniden önerilmez.
- Token, parola özetinin parmak izini taşır (`pwf`, `JwtService`): parola nasıl değişirse değişsin eski token'lar 401 alır. `POST /auth/change-password` 200 ve yeni token döner.
- Bulutta `elcin.tuna` ve `ceren.aktas@itops.local` (#113 ve #112, hesapsız çalışan) hocanın kayıt denemesi içindir; **kullanılmaz**. `selim.aydogan` ile akış denendi (2026-12-31), artık aktif hesaptır (#111). Toplam 63 çalışan, 61 hesap.
- Parola değişimi (Parça 10) yapıldı (2027-01-01): 61 hesap, `tool/change_demo_passwords.py`. Eski özetlerin yedeği `~/.itops-keys/parola-yedek-20270101-183426.json`; geri dönüş `restore`. Yeniden çalıştırılmaz. Yalnızca okuyan uçtan uca test: `tool/integration_test.sh readonly cloud`; release APK'yı kaldırır, sonra `tool/demo.sh` çalıştırılır.
- Emülatör `-no-snapshot-load` ile açılır; yoksa eski anlık görüntü eski APK'yı geri getirir (2026-12-31). Denemeden önce kurulu APK'nın özeti karşılaştırılır.
- **Kayıt adları (2026-12-31):** uygulamada, README'de ve videoda görünen adlar gerçekçidir; yeni kayda "test", "demo", "deneme" adı verilmez. Eski ve yeni adlar: `docs/prompts/testing/testing.md` bölüm 10. Bütün adresler `@itops.local`'dır.
  Test betikleri kayıtları numarayla seçer (`tool/integration_run.py`, `write_rules.dart`). Videoda `LT-0135`'in konum geçmişi açılmaz ("Test Odasi").
- Release imza anahtarı repo dışında `~/.itops-keys/`'dedir (`tool/create_release_key.sh`); yoksa derleme debug anahtarına düşer.
- Backend değişikliği push edilirken **son commit `backend/`'e dokunmalıdır**, yoksa deploy başlamayabilir (2026-12-31, `docs/03` "Render"). Canlı sürüm davranıştan doğrulanır, yalnızca `/api/health`'ten değil.
- Prompt günlüğünde Adım 14, Kayıt 18'dir (18.1 - 18.11); 18.6 kapanış kaydıdır ve en sondadır.
- Parça 9 (2026-12-31): imzalı APK, README, Release `v1.0.0`, `tool/demo.sh`, uyanık tutma (`keep-awake.yml`, 06.00 - 22.00, 15 Ocak'a kadar; Neon kullanımı 5 Ocak'ta bakılır) yapıldı. 1811 mobil test.
- **Görsel güzelleştirme (2027-01-01):** yalnızca tema ve ortak bileşenler değişti (`docs/modules/design-system.md` aynı adlı bölüm); 1811 mobil test, emülatörde Çalışan rolüyle görüldü; ikinci turda ana sayfa kartları ve cihaz satırı dolgulu oldu. Yeni görünüm `v1.0.1`'dedir; README görüntüleri de yenilendi.
  `AppListRow`'a `MergeSemantics` geri konmaz (tema değişince Flutter hata veriyor). Release APK `--no-pub` ile derlenmez: testlerden sonra `integration_test` kaydı kalır ve derleme durur.
- Uygulama kodu (`lib/`, backend) dondurulmuştur (tek istisna yukarıdaki görünüm işi).
- **Videolar (2027-01-01):** plan `docs/videos/video-plani.md`; `tool/record_video.py` aşamaları `tool/videos/video*.json`'dan, yerleşim ve süreleri `tool/videos/ayarlar.json`'dan okur, çıktı `~/itops-videos/`. biçim telefonun kendi
  ekran kaydıdır: 1080x2400, kenar boşluğu, çerçeve ve arka plan yok, cümle yarı saydam kutuda. **Emülatörün boyutuna, yoğunluğuna, penceresine ve AVD ayarlarına dokunulmaz.** Cümle veya süre değişince `build` yeter.
  Üçü de onaylandı (yeniden kurgulanmaz). Bitmiş videolar `videolar/` klasöründe (git dışı) ve `v1.0.1` Release'indedir; ham parçalar `~/itops-videos/`'da kalır.
- Sürüm 1.0.1 (2027-01-01): sürüm numarası `pubspec.yaml` ve `lib/core/app_info.dart`'ta birlikte değişir; `tool/demo.sh` da güncellenir. QR ve README indirme bağlantısı `releases/latest`'e gider. `v1.0.0` silinmez. Gösterim planı `docs/gosterim-gunu.md`'de: yönetici canlı, diğerleri videodan.
- Sıradaki iş: Render değişkenlerinin buluttaki doğrulaması, zip teslimi (3 Ocak), 15 Ocak'a kadar her gün `tool/system_check.sh`. Ayrıntı her zaman `docs/07-requirements-checklist.md`'de.
