# Gösterim günü

Uygulama Mac'teki Android emülatöründen gösterilir. Kısa liste: `README.md` "Gösterim günü kontrol listesi".

## Hazırlık

| Ne zaman | Ne yapılır? |
|---|---|
| Bir gün önce | Mac'i şarja takıp `zsh tool/demo.sh` bir kez çalıştırılır; APK iner. Üç hesapla giriş denenir. `videolar/` klasöründeki üç video birer kez açılır |
| 15 dakika önce | Docker Desktop ve gereksiz uygulamalar kapatılır. Bildirimler sessize alınır |
| 5 dakika önce | `zsh tool/demo.sh`: sunucuyu uyandırır, emülatörü açar, imzalı APK'yı kurar, uygulamayı başlatır. 2026-12-31'de denendi, sunucu uyanıkken 49 saniye sürdü |
| Hemen önce | Yönetici hesabıyla girilir; ana sayfadaki sayıların geldiği görülür |

**Sunucu saatleri:** 15 Ocak 2027'ye kadar Türkiye saatiyle 06.00 - 22.00 arasında uyanık tutulur. 22.00 - 06.00 arasında uyur; o saatlerde ilk açılış 1 - 2 dakika sürebilir. GitHub zamanlanmış işleri
geciktirebildiği için gündüz de 5 dakika önceden uyandırılır.

## Gösterim planı (yaklaşık 13 dakika)

| Sıra | Rol | Nasıl? | Süre |
|---|---|---|---|
| 1 | Yönetici (Ahmet) | **Canlı**, emülatörde; ekleme, okuma, güncelleme ve silme dahil | 6 - 7 dk |
| 2 | BT personeli (Deniz) | Video: `videolar/2-bt-personeli.mp4` | 3 dk 2 sn |
| 3 | Çalışan (Kerem) | Video: `videolar/3-calisan.mp4` | 3 dk 3 sn |
| Yedek | Yönetici | Video: `videolar/1-yonetici.mp4`; yalnızca internet, sunucu veya emülatör çalışmazsa | 3 dk 11 sn |

Videolar `README.md` "Tanıtım videoları" bölümünden de indirilir; aşamaların zamanları oradadır. Hoca başka bir rolü canlı görmek isterse çıkış yapılıp o hesapla girilir.

### Yönetici, canlı akış

| No | Ekranda | Anlatılacak |
|---|---|---|
| 1 | Giriş, ana sayfa | Rolü sunucu belirler; sayılar canlı veritabanından gelir |
| 2 | Cihazlar: arama, bir cihazın detayı | **Okuma.** Fiyatı çalışan göremez |
| 3 | Talepler → **Talep aç**: başlık "Toplantı odasındaki ekran bağlanmıyor", kategori Donanım; gönder | **Ekleme (C).** Boş başlıkla gönderince validasyon hatası görünür |
| 4 | Açılan talep: **İşlemler** → Önceliği değiştir → Yüksek | **Güncelleme (U)** |
| 5 | **Ata** → Deniz Kurt | Yönetici talebi üstlenemez, yalnızca BT personeline atar |
| 6 | Yorum yazıp gönder, sonra çöp kutusuyla sil | **Silme (D).** Kapalı talepte yorum silinemez, bu yüzden 7'den önce yapılır |
| 7 | **İşlemler** → Kapat | Durum akışı; kapanan talep bir daha değişmez |
| 8 | Diğer → Kullanıcılar, Raporlar (Maliyet), Denetim kaydı | Yalnızca yöneticide olanlar; yetki backend'de de denetlenir |
| 9 | Uçak modu, Cihazlar listesi, uçak modunu kapatma | İnternetsizken son görülen liste okunur, yazma kapalıdır |

- **Kalıcı iz:** her gösterim bulutta bir kapalı talep bırakır, çünkü talepler silinemez. Akış baştan sona prova edilirse ikinci bir talep oluşur; provada 3. adım gönderilmeden bırakılabilir.
- **Neden silme yorumda?** Cihaz, zimmet, talep ve hesap silinmez; geçmiş kaybolmasın diye emekliye ayrılır, kapatılır veya pasife alınır. Silme yorumda ve kendi bildiriminde vardır.
- **Dokunulmayanlar:** Burak Arslan'ın başvurusu onaylanmaz, `LT-0136` emekliye ayrılmaz, `LT-0135`'in konum geçmişi açılmaz.
- Bu sıra tek parça olarak prova edilmedi; adımların her biri modül denemelerinde veya testlerde ayrı ayrı denendi.

## Bir şey ters giderse

| Sorun | Ne yapılır? |
|---|---|
| "Sunucu uyanıyor" uzun sürüyor | Beklenir; 2 dakikayı geçerse "Tekrar dene" |
| Emülatör açılmıyor veya takılıyor | Emülatör kapatılıp `zsh tool/demo.sh` yeniden çalıştırılır |
| İnternet yok | Yönetici de videodan gösterilir: `videolar/1-yonetici.mp4`; diğer iki video zaten bilgisayardadır |
| Oturum süresi doldu | Yeniden girilir (oturum 8 saat sürer) |
