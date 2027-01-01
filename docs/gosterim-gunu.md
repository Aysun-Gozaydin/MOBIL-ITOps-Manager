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

## Kısa senaryo (yaklaşık 6 dakika)

Bu akış kalıcı kayıt oluşturmaz; yalnızca giriş kayıtları eklenir.

| Hesap | Ekranda | Anlatılacak |
|---|---|---|
| Çalışan (Kerem) | Ana sayfa, Cihazlarım, bir cihazın detayı, Taleplerim | Çalışan yalnızca kendi kayıtlarını görür |
| BT personeli (Deniz) | Talepler, filtre, talep detayı; Diğer menüsü | Menü role göre değişir; yönetim işlemleri yoktur |
| Yönetici (Ahmet) | Genel arama, Kullanıcılar, Raporlar ve Maliyet, Denetim kaydı | Yetki backend'de de denetlenir |
| Yönetici | Uçak modu, Cihazlar listesi, uçak modunu kapatma | İnternetsizken son görülen liste okunur, yazma kapalıdır |

## Bir şey ters giderse

| Sorun | Ne yapılır? |
|---|---|
| "Sunucu uyanıyor" uzun sürüyor | Beklenir; 2 dakikayı geçerse "Tekrar dene" |
| Emülatör açılmıyor veya takılıyor | Emülatör kapatılıp `zsh tool/demo.sh` yeniden çalıştırılır |
| İnternet yok | `videolar/` klasöründeki üç video gösterilir: `1-yonetici.mp4`, `2-bt-personeli.mp4`, `3-calisan.mp4` |
| Oturum süresi doldu | Yeniden girilir (oturum 8 saat sürer) |
