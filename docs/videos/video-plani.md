# Video planı

**Durum:** Üç video da onaylandı ve `v1.0.1` Release'ine yüklendi · **Tarih:** 2027-01-01 · **İsterler:** R18, R23 (kanıt), gösterilen modüllerin isterleri aşağıdadır

Üç kısa video, uygulamayı üç rolün gözünden gösterir. Çekim ve kurgu betikle yapılır; aynı plan yeniden çalıştırılınca aynı video çıkar.

## 1. Üç video

| Video | Rol ve hesap | Amaç |
|---|---|---|
| 1/3 Yönetici | `ADMIN`, Ahmet Yılmaz, `ahmet.yilmaz@itops.local` | Kurumun tamamını yönetme: kullanıcı, departman, maliyet, denetim kaydı |
| 2/3 BT personeli | `IT_STAFF`, Deniz Kurt, `deniz.kurt@itops.local` | Günlük BT işi: talep, bakım, zimmet; yönetim yetkisinin olmaması |
| 3/3 Çalışan | `EMPLOYEE`, Kerem Erdoğan, `kerem.erdogan@itops.local` | Çalışanın yalnızca kendi kayıtlarını görmesi, sorun bildirmesi; sınırları |

Hesaplar `docs/gosterim-gunu.md`, `README.md` "Giriş hesapları" ve `database/07_demo_data.sql` ile aynıdır. Kişiler örnektir.

## 2. Biçim

Bütün ölçüler, renkler ve süreler tek dosyadadır: `tool/videos/ayarlar.json`. Üç video da bunu kullanır.

- **Telefonun kendi ekran kaydı:** `adb screenrecord` ile, cihazın özgün çözünürlüğünde (1080 x 2400). Ölçekleme, kırpma, kenar boşluğu, arka plan ve telefon çerçevesi yoktur; durum çubuğundan hareket çubuğuna kadar her piksel uygulamadır.
- **Emülatörün boyutuna, yoğunluğuna, penceresine ve AVD ayarlarına dokunulmaz.** Betik boyutu yalnızca okur; özgün değilse durur.
- H.264 (`-preset veryfast`, CRF 20), 30 kare/sn, ses yok. Yazı tipi repodaki Inter. Her videonun hedefi 3 - 4 dakika.
- **Yazı kutusu:** yarı saydam koyu, yuvarlak; kısa cümle (en fazla 10 kelime) ve altında "3/9 · Cihazlarım". Yeri durum çubuğunun hemen altı, ortadır. Orada başlık veya düğme varsa o adımda menünün hemen üstüne iner; orası da doluysa yukarı doğru en boş yere. Video 1 ve 2'de ortada boş yer yoksa yana yaslanır ve açık klavye de kapatılmayacak yer sayılır. Yer, her işlemden sonra ekrandaki düğme, alan ve başlıklardan ve karedeki yazılardan hesaplanır.
- **Dokunma işareti:** dokunulan yer kısa süre halkayla gösterilir (kurguda çizilir).
- **Tempo:** yeni ekran 1,5 sn, küçük değişiklik 1 sn durur. 1 saniyeden uzun yüklemenin ilk tepkisi ve sonucu kalır, arası kesilir. Uzun yazı hızlandırılır.
- **Kartlar:** açılış 2,5 sn, kapanış 3,5 sn; aynı çözünürlükte, düz indigo; yalnızca başlık ve bir iki satır.
- Gereksinim numaraları videoda görünmez; eşleşme yalnızca bu dokümandadır.

## 3. Video 3 aşamaları (Çalışan, Kerem)

| No | Aşama | Gösterilen | Gereksinimler |
|---|---|---|---|
| 1 | Giriş | Giriş ekranı, rol bazlı oturum açılışı | FR-01, FR-09 · AC-05 · R11, R12, R16 |
| 2 | Ana sayfa | Çalışanın üç kartı, varsa onay bekleyen zimmet uyarısı, arama çubuğu | FR-10, FR-72, FR-73, FR-74 · AC-29 · R06, R14 |
| 3 | Cihazlarım | Liste, cihaz detayı (fiyat ve yönetim düğmeleri yok), QR okutma ekranının açılışı | FR-14, FR-16, FR-62 · R05, R09, R14 |
| 4 | Zimmetlerim | Durum filtresi, zimmet detayı; bekleyen zimmet varsa "Teslim aldım" onay penceresi açılır ve Vazgeç'e basılır | FR-23, FR-25 · R05, R14 |
| 5 | Taleplerim | Liste, durum filtresi, talep detayı ve yorumlar | FR-28, FR-29, FR-31, FR-32 · R05, R09 |
| 6 | Yeni talep | Form doldurulur, validasyon hatası ve "Önceliği BT ekibi belirler" notu gösterilir; gönderilmez, vazgeçilir | FR-30 · NFR-03 · R03, R14 |
| 7 | Bildirimler ve hesap | Bildirimler, Profil, Ayarlar, Yardım, Hakkında | FR-41, FR-42, FR-53, FR-54, FR-69, FR-70 · AC-25 · R05 |
| 8 | Yetki sınırları | Menüde bakım, rapor, kullanıcı yönetimi yok; `/reports` adresine derin bağlantıyla gidince ana sayfaya dönüş | FR-09, FR-46, FR-48 · AC-05 · R13, R14, R17 |
| 9 | Çıkış | Oturumun kapanması ve giriş ekranına dönüş | FR-08 · R11, R12 |

Bir aşamanın verisi yoksa atlanır, yazı kutusunda ve raporda yazılır; veri uydurulmaz.

**Çekimden önceki durum (2027-01-01, yalnızca okunarak):** 1 aktif cihaz (`LT-0126`), 3 kapalı talep, 2 okunmamış bildirim. **Bekleyen zimmet yok:** "Teslim aldım" penceresi gösterilemez; filtre "Onay bekleyen"e alınır, boş liste görünür.

## 4. Video 1 ve 2

Kaynak: `docs/prompts/roles/admin.md` ve `docs/prompts/roles/it-staff.md`. Ayrıntılı adımlar `tool/videos/video1.json` ve `video2.json` dosyalarındadır.

| No | Video 1: Yönetici (Ahmet) | Onaylanmadan kapatılan | Gereksinimler |
|---|---|---|---|
| 1 | Giriş | | FR-01, FR-09 |
| 2 | Ana sayfa: cihaz, talep ve bakım özeti, yönetim menüsü | | FR-09, FR-11 |
| 3 | Kullanıcılar ve roller: filtre, arama, hesap detayı, hesap açma formu (gönderilmez) | Rol değiştirme, hesap kapatma | FR-48 - FR-52 |
| 4 | Kategori ve departman: liste, ekleme ve düzenleme formları (gönderilmez), pasife alma kuralı | | FR-55 - FR-59 |
| 5 | Cihaz yönetimi: arızalı filtresi, arama, detay, fiyat, yaşam döngüsü | Konum değiştirme | FR-13, FR-15, FR-16, FR-20, FR-21 |
| 6 | Zimmet yönetimi: liste, yeni zimmet formu | Yeni zimmet | FR-22, FR-24 |
| 7 | Raporlar: cihaz, talep, bakım, maliyet grafikleri | | FR-46, FR-47 |
| 8 | Denetim kaydı: filtre, eski ve yeni değer | | FR-60, FR-61 |
| 9 | Yetki sınırları: kendi rolünü değiştiremez, talebi üstlenemez, yalnızca BT personeline atar | Talep atama | FR-35, FR-50, FR-51 |
| 10 | Çıkış | | FR-08 |

| No | Video 2: BT personeli (Deniz) | Onaylanmadan kapatılan | Gereksinimler |
|---|---|---|---|
| 1 | Giriş, ana sayfa özeti | | FR-01, FR-09, FR-11 |
| 2 | Genel arama | | FR-71 |
| 3 | Talep kuyruğu: yeni talep formu (gönderilmez), öncelik ve atama filtreleri | | FR-28, FR-29 |
| 4 | Atama ve durum akışı, durum geçmişi | Talep atama, çözme | FR-31, FR-35, FR-36 |
| 5 | Bakım: bana atananlar, planlama formu (gönderilmez), planlı ve süren bakım | Başlatma, tamamlama | FR-37, FR-39 |
| 6 | Zimmet, iade ve devir | İade, devir | FR-22, FR-26, FR-27 |
| 7 | Cihazlar ve QR: arızalı filtresi, kodla cihaz bulma, oradan zimmet verme | Yeni zimmet | FR-24, FR-62 |
| 8 | Yetki sınırları: menüde departman ve denetim kaydı yok; kullanıcılar salt okunur; maliyet sekmesi yok; `/audit-logs` ve `/departments` ana sayfaya döner | | FR-47, FR-48, FR-60 · AC-19 |
| 9 | Çıkış | | FR-08 |

- Onay penceresi açılır, "Vazgeç"e basılır, kutuda "Canlı veri değişmesin diye onaylanmadı" yazar. "Vazgeç" düğmesi olmayan panel (talep atama, çözme) ve form geri tuşuyla kapatılır.
- **Onay penceresi olmadan hemen kaydeden işlemler gösterilmez:** "İşleme al", "Beklemeye al", öncelik değiştirme. Bakım gerçekten başlatılmaz ve tamamlanmaz (karar 2027-01-01).
- Onay bekleyen Burak Arslan yalnızca listede görünür, hesabı açılmaz. Örnek hesap Selim Aydoğan'dır, çünkü kayıtlı telefonu yoktur.

## 5. Araçlar ve çekim yöntemi

| Araç | Görevi |
|---|---|
| `tool/demo.sh` | Sunucuyu uyandırır, emülatörü (Pixel 8, API 36) açar, imzalı `v1.0.1` APK'sını özetini doğrulayarak kurar |
| `tool/record_video.py` | Çekim ve kurgu; üç videoda aynı betik |
| `tool/videos/ayarlar.json` | Yerleşim, renk, bekleme süreleri (üç videoda ortak) |
| `tool/videos/video1.json`, `video2.json`, `video3.json` | Aşamalar, cümleler, dokunuşlar, beklenen yazılar |
| `tool/record_video_test.py` | Yasak düğmelerin ve onay penceresinin reddi, kutunun yeri, aşama dosyası, tempo ve kesme kuralları (emülatörsüz) |
| `adb`, `uiautomator`, `screenrecord` | Dokunma, kaydırma, koordinatın ekrandaki yazıdan bulunması, kayıt |
| Pillow, numpy, `ffmpeg`, `ffprobe` | Yazılar ve yerleşim, ekranın durulduğu anın ölçülmesi, kurgu, doğrulama |

1. `/api/health` 200 olmadan çekim başlamaz. Çekim sürerken arka planda 5 dakikada bir `/api/health/live` istenir; bitince yalnızca bu döngü durdurulur.
2. Her aşama ayrı parça olarak kaydedilir, çünkü `screenrecord` en fazla 3 dakika sürer. Uzun aşama yarısında bölünür.
3. Betik sabit koordinat kullanmaz: yazıyı ekranda arar, ortasına dokunur, sonra **beklenen yazıyı** görmeden sonraki adıma geçmez. Görmezse durur.
4. Her dokunuş, yazı ve kaydırmanın zamanı parçayla birlikte saklanır. Kurgu, kareleri karşılaştırıp ekranın ne zaman durulduğunu bulur ve aradaki boş beklemeyi atar; çekimin yavaşlığı videoya yansımaz.
5. Kayıtla betiğin saati arasındaki küçük fark, dokunuşlar ekranın ilk tepkisiyle eşleştirilerek bulunur (`sync`).
6. Cümle veya süre değişince yeniden çekim gerekmez, `build` yeter.

```bash
brew install ffmpeg
python3 -m venv ~/itops-videos/.venv && ~/itops-videos/.venv/bin/pip install pillow numpy
zsh tool/demo.sh                                                # emülatör, imzalı APK, sunucu
source ~/.itops-env
py=~/itops-videos/.venv/bin/python
$py tool/record_video.py prepare tool/videos/video3.json   # sunucu, uygulama, giriş ekranı
$py tool/record_video.py shoot   tool/videos/video3.json   # çekim; aşama numarası verilirse yalnızca o aşama
$py tool/record_video.py build   tool/videos/video3.json   # kurgu; numara verilirse yalnızca o aşamalardan örnek
$py tool/record_video.py check   tool/videos/video3.json   # kareler ve ffprobe
```

## 6. Güvenlik kuralları

- Parola `DEMO_PASSWORD` değişkeninden, giriş ekranı ve parola alanının odağı doğrulandıktan sonra yazılır. **O sırada kayıt durdurulur**; video, alan maskeli dolduktan sonra devam eder. "Göster" düğmesine basılmaz. Parola betiğin çıktısına, dosyaya ve videodaki yazılara girmez. İki başarısız girişte durulur.
- **Buluta kalıcı kayıt yazılmaz.** Betik "Teslim aldım", "Yorumu gönder", "Sil", "İşleme al" gibi düğmelere dokunmayı reddeder. Pencere veya form açan düğmeye ("İade al", "Hesabı kapat") yalnızca `open` işlemiyle ve o pencere kapalıyken basılır; onay penceresi açıkken "Vazgeç"ten, kaydedilmemiş form uyarısında "Çık"tan başka yere dokunulmaz. Satırına dokununca kaydeden panelde (talep atama) hiçbir yere dokunulmaz. Validasyon hatası için "Talebi gönder"e yalnızca başlık boşken ve **emülatörün interneti kapalıyken** basılır; istek çıksa bile sunucuya ulaşamaz. Bildirime dokunulmaz, çünkü okundu yapar.
- Giriş ve çıkış denetim satırı üretir; bu kaçınılmazdır. Çekimden önce ve sonra bütün talep, bakım, zimmet, cihaz, hesap, kategori ve departman kayıtları alan alan karşılaştırılır.
- Profildeki ve kullanıcı detayındaki telefon numarası düz bir kutuyla kapatılır. Kullanıcı listesinde telefon zaten yazmaz. Örnek kişi adları ve "Hakkında"daki geliştirici adı görünür, çünkü uygulamanın parçasıdır. Parola, token ve sır görünmez.
- Bitmiş üç video repo klasöründeki `videolar/` altındadır: `1-yonetici.mp4`, `2-bt-personeli.mp4`, `3-calisan.mp4`. Klasör `.gitignore`'dadır, repoya girmez; videolar `v1.0.1` Release'ine ek dosya olarak yüklenir. Ham parçalar, kareler ve eski videolar `~/itops-videos/` altında kalır.

## 7. Denetim

Her 5 saniyeden bir kare çıkarılır (`~/itops-videos/<video adı>-kareler/`) ve bakılır: ekran büyük mü, yazılar okunuyor mu, cümle ekranla uyuşuyor mu, parola maskeli mi, telefon numarası kapalı mı? Geçişler için saniyede üç kareyle bir kez daha bakılır. Süre, boyut, çözünürlük ve kodek `ffprobe` ile doğrulanır.

## 8. Sonuç

| Tarih | Dosya (`~/itops-videos/`) | Süre | Durum |
|---|---|---|---|
| 2027-01-01 | `itops-video-3-calisan-eski.mp4` | 11 dk 22 sn | **Beğenilmedi:** yavaş, boş ve kalabalık; saklanır |
| 2027-01-01 | `ornek-yeni-bicim.mp4` | - | Yatay ve çerçeveli dikey denemeler; kullanılmaz |
| 2027-01-01 | `itops-video-3-calisan.mp4` | 3 dk 3 sn | **Onaylandı.** Dokuz aşama; kopyası `videolar/3-calisan.mp4` |
| 2027-01-01 | `itops-video-1-yonetici.mp4` | 3 dk 11 sn | On aşama; kopyası `videolar/1-yonetici.mp4`. **Onaylandı** |
| 2027-01-01 | `itops-video-2-bt-personeli.mp4` | 3 dk 2 sn | Dokuz aşama; kopyası `videolar/2-bt-personeli.mp4`. **Onaylandı** |

Üç video da 1080 x 2400, H.264, 30 kare/sn'dir.

- **Video 1 aşamaları:** Giriş 00:02, Ana sayfa 00:13, Kullanıcılar ve roller 00:22, Kategori ve departman 00:51, Cihaz yönetimi 01:15, Zimmet yönetimi 01:44, Raporlar 02:08, Denetim kaydı 02:28, Yetki sınırları 02:41, Çıkış 03:00.
- **Video 2 aşamaları:** Giriş 00:02, Genel arama 00:12, Talep kuyruğu 00:21, Atama ve durum akışı 00:40, Bakım 01:05, Zimmet, iade ve devir 01:34, Cihazlar ve QR 02:06, Yetki sınırları 02:24, Çıkış 02:52.
- **Canlı veri:** Video 1 ve 2'nin çekiminden önce ve sonra 160 talep, 104 bakım, 204 zimmet, 151 cihaz, 61 hesap, 8 kategori ve 11 departman karşılaştırıldı; kayıtlar aynı (geçen süreyle artan `ageHours` dışında).
- Video 3'te "Hakkında" sayfası 1.0.0 gösterir: çekim, sürüm numarası artırılmadan önceki aynı görünümlü derlemeyle yapıldı. `video3.json` bu yüzden "Sürüm 1.0.0" bekler; yeniden çekilirse güncellenir.
- QR aşamasında emülatörün sanal kamerası görünür; gerçek etiket okutulmaz, kod elle yazılır.

- **Video 3 aşamaları:** Giriş 00:02, Ana sayfa 00:12, Cihazlarım 00:21, Zimmetlerim 00:48, Taleplerim 01:08, Yeni talep 01:36, Bildirimler ve hesap 02:08, Yetki sınırları 02:45, Çıkış 02:54.
- Yoğun sayfalarda boş yer olmadığı için yazı kutusu kısa süre bir kart kenarına, kart başlığına veya ikinci derecede bir yazıya değebilir. Panel veya klavye açılıp kapanırken kutu bir an eski yerinde kalabilir.
- "Teslim aldım" penceresi gösterilemez: Kerem'in onay bekleyen zimmeti yok. Yazı kutusunda ve kapanış kartında yazar.
- Ham parçalarda (`~/itops-videos/video*/parcalar/`) telefon numarası açıktır; yalnızca kurgulanmış video paylaşılır.
