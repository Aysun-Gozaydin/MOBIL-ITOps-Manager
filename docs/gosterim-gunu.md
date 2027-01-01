# Gösterim günü

Uygulama Mac'teki Android emülatöründen gösterilir. Kısa liste: `README.md` "Gösterim günü kontrol listesi".

## Hazırlık

| Ne zaman | Ne yapılır? |
|---|---|
| Bir gün önce | Mac'i şarja takıp `zsh tool/demo.sh` bir kez çalıştırılır; APK iner. Üç hesapla giriş denenir. `videolar/` klasöründeki üç video birer kez açılır |
| 15 dakika önce | Docker Desktop ve gereksiz uygulamalar kapatılır. Bildirimler sessize alınır |
| 5 dakika önce | `zsh tool/demo.sh`: sunucuyu uyandırır, emülatörü açar, imzalı APK'yı kurar, uygulamayı başlatır. 2026-12-31'de denendi, sunucu uyanıkken 49 saniye sürdü |
| Hemen önce | Yönetici hesabıyla girilir; ana sayfadaki sayıların geldiği görülür |

**Sunucu:** cron-job.org'daki "Sunucu uyanık" işi 15 Ocak 2027'ye kadar 5 dakikada bir, gece gündüz istek atar; GitHub'daki iş yedektir ve güvenilir çalışmadı (`03` "Uyanık tutma"). Yine de 5 dakika önce
`tool/demo.sh` ile denetlenir. Gösterim 15 Ocak'tan sonraysa iş kapatılmaz, önce Neon kotasına bakılır.

## Gösterim planı (yaklaşık 13 dakika)

| Sıra | Rol | Nasıl? | Süre |
|---|---|---|---|
| 1 | Yönetici (Ahmet) | **Canlı**, emülatörde; ekleme, okuma, güncelleme ve silme dahil | 6 - 7 dk |
| 2 | BT personeli (Deniz) | Video: `videolar/2-bt-personeli.mp4` | 3 dk 2 sn |
| 3 | Çalışan (Kerem) | Video: `videolar/3-calisan.mp4` | 3 dk 3 sn |
| Yedek | Yönetici | Video: `videolar/1-yonetici.mp4`; yalnızca internet, sunucu veya emülatör çalışmazsa | 3 dk 11 sn |

Videolar `README.md` "Tanıtım videoları" bölümünden de indirilir; aşamaların zamanları oradadır. Hoca başka bir rolü canlı görmek isterse çıkış yapılıp o hesapla girilir.

### Yönetici, canlı akış

> **Öneri; bulutta prova edilmedi.** Oluşturulup düzenlenip silinebilen **tek** bir kayıt türü yok (aşağıda). Bu yüzden ekleme ve silme yorumla, düzenleme departman açıklamasıyla gösterilir. Adımlar modül denemelerinde ve testlerde ayrı ayrı denendi.

| No | Ekranda | Anlatılacak |
|---|---|---|
| 1 | Giriş, ana sayfa | Rolü sunucu belirler; sayılar canlı veritabanından gelir |
| 2 | Cihazlar: arama, bir cihazın detayı | **Okuma (R).** Fiyatı çalışan göremez |
| 3 | Talepler → #174 "Monitör görüntü vermiyor" (açık) → yorum: "Monitör kablosu kontrol edilecek." → gönder | **Ekleme (C).** Yorum listede yazarı ve saatiyle görünür |
| 4 | Aynı yorumda çöp kutusu → **Sil** | **Silme (D).** Onay sorulur; yorum veritabanından gerçekten silinir, silme denetim kaydına geçer |
| 5 | Diğer → Departmanlar → Lojistik → açıklama "Sevkiyat, depo ve kargo" → **Kaydet** | **Güncelleme (U).** Yeni açıklama kaydedilir |
| 6 | Aynı formda açıklama yeniden "Sevkiyat ve depo" → **Kaydet** | Kayıt eski haline döner. **Atlanmaz.** Departman değişikliği denetim kaydında görünmez (bilinen eksik, `06`) |
| 7 | Diğer → Denetim kaydı | 4'teki silme görünür; bu ekran yalnızca yöneticidedir |
| 8 | Terminal: yetki reddi (aşağıda) | Yetki yalnızca ekranda gizlenmez, backend de reddeder |
| 9 | Uçak modu, Cihazlar listesi, uçak modunu kapatma | İnternetsizken son görülen liste okunur, yazma kapalıdır |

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

2027-01-01'de bulutta denendi, sonuç tablodaki gibiydi. Betik parola veya token yazmaz ve kayıt oluşturmaz; yalnızca iki giriş kaydı eklenir.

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
| Sunucu 5 dakika sonra da cevap vermiyor | Yönetici de videodan gösterilir. Sonra `https://mobil-itops-manager.onrender.com/api/health` tarayıcıda denenir; 200 gelirse canlıya dönülür |
| `/api/health/live` 200 ama `/api/health` hata veriyor | Veritabanı cevap vermiyordur (Neon kotası dolmuş olabilir); yönetici videodan gösterilir |
| Emülatör açılmıyor veya takılıyor | Emülatör kapatılıp `zsh tool/demo.sh` yeniden çalıştırılır. İkinci kez de açılmazsa yönetici videosuna geçilir |
| İnternet yok | Yönetici de videodan gösterilir: `videolar/1-yonetici.mp4`; diğer iki video zaten bilgisayardadır |
| Canlı akış 5. adımdan sonra kesildi | Gösterimden sonra Lojistik'in açıklaması "Sevkiyat ve depo" yapılır, silinmemiş yorum varsa silinir |
| Oturum süresi doldu | Yeniden girilir (oturum 8 saat sürer) |
