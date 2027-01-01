# Gösterim günü

**Plan:** 3 Ocak 2027'de proje zip olarak teslim edilir. **3 - 13 Ocak arasında hoca herhangi bir gün, haber vermeden gösterim isteyebilir.** Bu sürede sistem her gün hazır tutulur; güvenlik payıyla hedef 15 Ocak'tır.
Uygulama Mac'teki Android emülatöründen gösterilir. Kısa liste: `README.md` "Gösterim günü kontrol listesi".

## Hoca bugün gösterim istedi (15 dakika)

| Dakika | Ne yapılır? | Görülmesi gereken |
|---|---|---|
| 0 | Mac şarja takılır. Docker Desktop (menü → **Quit Docker Desktop**), tarayıcı sekmeleri ve gereksiz uygulamalar kapatılır. Bildirimler sessize alınır | - |
| 1 | `zsh tool/system_check.sh` | "SONUÇ: sistem hazır." Bu komut sunucuyu ve Neon'u da uyandırır |
| 2 | `zsh tool/demo.sh` | "Sunucu: hazır" ve "Hazır"; emülatörde giriş ekranı. İlk kurulumda tanıtım çıkar, **Atla** |
| 5 | Kerem, sonra Deniz ile girip çıkılır (Diğer → Ayarlar → **Çıkış yap**) | Ana sayfada sayılar. Acele varsa yerine `zsh tool/system_check.sh giris` |
| 9 | Ahmet ile girilir, açık bırakılır | Ana sayfa; talepler, cihazlar sayılı |
| 11 | `videolar/2-bt-personeli.mp4` ve `3-calisan.mp4` açılıp duraklatılır; `1-yonetici.mp4` yedekte | Üç video da açılıyor |
| 12 | Terminalde `source ~/.itops-env` yazılır, ekran temizlenir (`clear`) | Parola ekranda yok |
| 13 | Aşağıdaki canlı akışa bir kez göz gezdirilir | - |

- **İnternet sorunu:** telefonda kişisel erişim noktası (hotspot) açılır, Mac ona bağlanır; emülatör Mac'in internetini kullandığı için ayrıca ayar gerekmez. Sonra 1. dakikadaki komut yeniden çalıştırılır.
- **Parola** yazılırken ekran paylaşımı veya projeksiyon duraklatılır; "göster" düğmesine basılmaz. Art arda 5 hatada hesap 15 dakika kilitlenir.
- **Videolar** bu bilgisayarda `videolar/` klasöründe, teslim zip'inde ve [Release sayfasındadır](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/latest).

## Her gün (1 dakika)

`zsh tool/system_check.sh` çalıştırılır; "SORUN" yazan satır varsa aşağıdaki tabloya bakılır. Neon kullanımının ne sıklıkla ve nereden izleneceği: `03` "Uyanık tutma".

**Sunucu:** cron-job.org'daki "Sunucu uyanık" işi 15 Ocak 2027'ye kadar 5 dakikada bir, gece gündüz istek atar; GitHub'daki iş yedektir ve güvenilir çalışmadı. 15 Ocak'ta ikisi de biter.

## Gösterim planı (yaklaşık 13 dakika)

| Sıra | Rol | Nasıl? | Süre |
|---|---|---|---|
| 1 | Yönetici (Ahmet) | **Canlı**, emülatörde; ekleme, okuma, güncelleme ve silme dahil | 6 - 7 dk |
| 2 | BT personeli (Deniz) | Video: `videolar/2-bt-personeli.mp4` | 3 dk 2 sn |
| 3 | Çalışan (Kerem) | Video: `videolar/3-calisan.mp4` | 3 dk 3 sn |
| Yedek | Yönetici | Video: `videolar/1-yonetici.mp4`; yalnızca internet, sunucu veya emülatör çalışmazsa | 3 dk 11 sn |

Videolar `README.md` "Tanıtım videoları" bölümünden de indirilir; aşamaların zamanları oradadır. Hoca başka bir rolü canlı görmek isterse çıkış yapılıp o hesapla girilir.

### Yönetici, canlı akış

**Prova:** 2027-01-01'de bu akışın 1. ve 3 - 8. adımları bulutta, emülatörde yapıldı; kayıt sayıları öncekiyle aynı kaldı. 2. ve 9. adım daha önce ayrı denendi. Oluşturulup düzenlenip silinebilen **tek** bir kayıt türü yok (aşağıda);
bu yüzden ekleme ve silme yorumla, düzenleme departman açıklamasıyla gösterilir.

| No | Ne yapılır? | Ekranda ne görünür? | Anlatılacak |
|---|---|---|---|
| 1 | Giriş | Ana sayfa, canlı sayılar | Rolü sunucu belirler |
| 2 | Cihazlar: arama, bir cihazın detayı | Liste daralır; detayda fiyat ve geçmiş | **Okuma (R).** Fiyatı çalışan göremez |
| 3 | Talepler → arama kutusuna "Monitör" → **Monitör görüntü vermiyor** (#174, Açık) → en alta kaydır → "Yorum yaz": "Monitör kablosu kontrol edilecek." → gönder simgesi | "Yorumlar (1)"; altında Ahmet Yılmaz, Yönetici, tarih ve metin | **Ekleme (C)** |
| 4 | Yorumun yanındaki çöp kutusu → **Sil** | "Yorum silinsin mi? Bu işlem geri alınamaz."; sonra "Yorum silindi" ve başlık yeniden "Yorumlar" | **Silme (D).** Kayıt veritabanından gerçekten silinir |
| 5 | Diğer → Departmanlar → Lojistik → açıklama "Sevkiyat, depo ve kargo" → **Kaydet**; sonra Lojistik yeniden açılır | "Kaydedildi"; form yeni açıklamayla açılır. Listede yalnızca çalışan sayısı yazar, açıklama formdadır | **Güncelleme (U)** |
| 6 | Açıklama yeniden "Sevkiyat ve depo" → **Kaydet** | "Kaydedildi" | Kayıt eski hâline döner. **Atlanmaz** |
| 7 | Diğer → Denetim kaydı | Üstte giriş satırı, altında "Silindi · Talep yorumu" ve Ahmet Yılmaz | Kim, ne zaman, ne yaptı. Departman değişikliği burada görünmez; ekranda da yazar |
| 8 | Terminal: yetki reddi (aşağıda) | Yönetici 200, çalışan 403 | Yetki yalnızca ekranda gizlenmez, backend de reddeder |
| 9 | Uçak modu, Cihazlar listesi, uçak modunu kapatma | "İnternet yok" şeridi ve son görülen liste; ekleme düğmesi kapalı | İnternetsizken yalnızca okunur |

3'teki talep o gün kapanmışsa açık başka bir talep seçilir; kapalı talebe yorum yazılamaz ve yorumu silinemez.

**Kalan iz:** denetim kaydında bir silme satırı ve giriş kayıtları (denetim kaydı değiştirilemez). Talep, yorum ve departman sayısı gösterimden önceki gibi kalır.

### Yetki reddi: çalışan, backend

Uygulama çalışana bu bölümleri hiç göstermez. Backend'in de reddettiği, uygulama dışından istek göndererek gösterilir:

```
source ~/.itops-env && python3 tool/show_forbidden.py
```

| İstek | Yönetici | Çalışan |
|---|---|---|
| Kullanıcı listesi, maliyet raporu, denetim kaydı (okuma) | 200 | **403** |
| Departman ekleme | gönderilmez | **403** |

2027-01-01'de bulutta denendi, iki kez, sonuç tablodaki gibiydi. Betik parola veya token yazmaz ve kayıt oluşturmaz; yalnızca iki giriş kaydı eklenir.

### Hangi kayıt silinebilir?

Backend'de yalnızca iki silme ucu var (`TicketController`, `NotificationController`):

| Kayıt | Oluştur | Düzenle | Sil |
|---|---|---|---|
| Talep yorumu | ✓ | Ucu yok | ✓ yazan veya yönetici, talep kapalı değilse |
| Bildirim | Elle oluşturulamaz, sistem üretir | Yalnızca "okundu" | ✓ yalnızca kendi bildirimi |
| Kategori, departman | ✓ | ✓ | Silme ucu yok; departman pasife alınır |
| Cihaz, zimmet, talep, bakım, kullanıcı | ✓ | ✓ | Silme ucu yok; veritabanı da silmeyi reddeder (`05_triggers.sql`) |

Geçmiş kaybolmasın diye bu kayıtlar silinmez; emekliye ayrılır, kapatılır, iptal edilir veya pasife alınır.

**Dokunulmayanlar:** Burak Arslan'ın başvurusu onaylanmaz, `LT-0136` emekliye ayrılmaz, `LT-0135`'in konum geçmişi açılmaz.

## Bir şey ters giderse

| Sorun | Ne yapılır? |
|---|---|
| "Sunucu uyanıyor" uzun sürüyor | Beklenir; 2 dakikayı geçerse "Tekrar dene". Beklerken 2. sıradaki BT personeli videosu açılır |
| Yorum gönderilirken hata çıktı | Metin alanda kalır. Sayfa aşağı çekilip yenilenir; yorum göründüyse yeniden gönderilmez, görünmediyse bir kez daha gönderilir |
| "Kaydet" hata verdi | Formdan çıkılıp Lojistik yeniden açılır, hangi açıklamanın kayıtlı olduğuna bakılır |
| Yetki betiği "DEMO_PASSWORD yok" diyor | Aynı terminalde `source ~/.itops-env` çalıştırılır |
| Yetki betiği "giremedi" diyor | Yeniden denenmez (5 hatada kilit). Yerine çalışanın menüsünde Kullanıcılar ve Denetim kaydı olmadığı videodan gösterilir |
| Sunucu 5 dakika sonra da cevap vermiyor | Yönetici de videodan gösterilir. Sonra `https://mobil-itops-manager.onrender.com/api/health` tarayıcıda denenir; 200 gelirse canlıya dönülür |
| `/api/health/live` 200 ama `/api/health` hata veriyor | Veritabanı cevap vermiyordur (Neon kotası dolmuş olabilir). Bir dakika sonra bir kez daha denenir, olmazsa yönetici videodan gösterilir |
| Emülatör açılmıyor veya takılıyor | Emülatör kapatılıp `zsh tool/demo.sh` yeniden çalıştırılır. İkinci kez de açılmazsa yönetici videosuna geçilir |
| İnternet yok | Telefonun erişim noktasına geçilir. O da yoksa yönetici de videodan gösterilir: `videolar/1-yonetici.mp4`; diğer iki video zaten bilgisayardadır |
| Canlı akış 5. adımdan sonra kesildi | Gösterimden sonra Lojistik'in açıklaması "Sevkiyat ve depo" yapılır, silinmemiş yorum varsa silinir |
| Oturum süresi doldu | Yeniden girilir (oturum 8 saat sürer) |
