# Fonksiyonel Gereksinimler

> Uygulamanın yapması gerekenler. Prompt, test ve commit'lerde bu numaralar kullanılır.

**Durum:** Onaylandı · **Tarih:** 2026-12-16 · **Karşıladığı isterler:** R19, R22 (bkz. `07-requirements-checklist.md`)

## Nasıl okunur?

- **Roller:** A = `ADMIN`, B = `IT_STAFF`, Ç = `EMPLOYEE`
- **Öncelik:** **Z** = zorunlu, **İ** = zaman kalırsa
- **Backend:** ✔ = API ucu kodda var (FR-06, FR-33, FR-44 Adım 4a'da eklendi) · — = yalnızca mobil iş
- **Ekran:** `07-requirements-checklist.md` bölüm 3'teki ekran numarası
- Numaralar sonradan değiştirilmez; silinen gereksinimin numarası yeniden kullanılmaz.

## Gereksinim listesi

### Kimlik doğrulama ve oturum

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-01 | Kullanıcı e-posta ve parolayla giriş yapar. | Hepsi | 1 | Z | ✔ |
| FR-02 | Kullanıcı e-posta ve parolayla kayıt başvurusu yapar; hesap Admin onayından sonra açılır. | Hepsi | 2 | Z | ✔ |
| FR-03 | Kayıt sonrası "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz" bilgisi gösterilir. | Hepsi | 2 | Z | — |
| FR-04 | Geçici parolayla giren kullanıcı, parolasını değiştirmeden başka ekrana geçemez. | Hepsi | 3 | Z | ✔ |
| FR-05 | Kullanıcı istediğinde parolasını değiştirir. | Hepsi | 3 | Z | ✔ |
| FR-06 | Uygulama kapatılıp açıldığında geçerli oturum devam eder. | Hepsi | 1 | Z | ✔ |
| FR-07 | Oturum süresi dolunca kullanıcı açıklama mesajıyla giriş ekranına döner. | Hepsi | 1 | Z | ✔ |
| FR-08 | Çıkış yapılınca telefondaki oturum bilgisi silinir. | Hepsi | 21 | Z | ✔ |

### Ana sayfa ve navigasyon

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-09 | Menü ve ekranlar kullanıcının rolüne göre gösterilir. | Hepsi | 4 | Z | — |
| FR-10 | Çalışan ana sayfasında kendi cihaz ve talep özetini görür. | Ç | 4 | Z | ✔ |
| FR-11 | Admin ve BT ana sayfasında kurum özetini (cihaz, talep, bakım sayıları) görür. | A, B | 4 | Z | ✔ |
| FR-12 | Özet kartına dokununca ilgili liste açılır. | Hepsi | 4 | İ | — |

### Cihazlar

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-13 | Tüm cihazlar sayfa sayfa listelenir. | A, B | 5 | Z | ✔ |
| FR-14 | Çalışan yalnızca kendisine zimmetli cihazları görür. | Ç | 5 | Z | ✔ |
| FR-15 | Cihazlar metinle aranır; durum ve kategoriye göre filtrelenir. | A, B | 5 | Z | ✔ |
| FR-16 | Cihaz detayında teknik özellik, sahip, konum ve garanti bilgisi görülür. Çalışan fiyat ve maliyeti görmez. | Hepsi | 6 | Z | ✔ |
| FR-17 | Yeni cihaz eklenir. | A, B | 7 | Z | ✔ |
| FR-18 | Cihaz bilgileri güncellenir. | A, B | 7 | Z | ✔ |
| FR-19 | Cihaz durumu elle "Müsait", "Arızalı" veya "Emekli" yapılır. Zimmetli, bakımda veya emekli cihazda bu işlem kapalıdır. | A, B | 6 | Z | ✔ |
| FR-20 | Cihazın konumu (bina, kat, oda) değiştirilir. | A | 6 | İ | ✔ |
| FR-21 | Cihazın yaşam döngüsü (zimmet, bakım, arıza olayları) zaman sırasıyla görülür. | A, B | 6 | İ | ✔ |

### Zimmet

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-22 | Tüm zimmetler listelenir; aktif olanlar filtrelenir. | A, B | 8 | Z | ✔ |
| FR-23 | Çalışan kendi aktif ve geçmiş zimmetlerini görür. | Ç | 8 | Z | ✔ |
| FR-24 | Müsait bir cihaz aktif bir çalışana zimmetlenir. | A, B | 10 | Z | ✔ |
| FR-25 | Çalışan kendisine teslim edilen cihazı onaylar. | Hepsi | 9 | Z | ✔ |
| FR-26 | Zimmet, fiziksel durum belirtilerek iade alınır; hasarlıysa açıklama zorunludur. | A, B | 10 | Z | ✔ |
| FR-27 | Cihaz bir çalışandan diğerine tek işlemle devredilir. | A, B | 10 | İ | ✔ |

### Destek talepleri

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-28 | Talepler listelenir. Çalışan yalnızca kendi taleplerini görür. | Hepsi | 11 | Z | ✔ |
| FR-29 | Talepler metinle aranır; durum, öncelik ve "bana atanan" seçeneğine göre filtrelenir. | A, B | 11 | Z | ✔ |
| FR-30 | Yeni talep açılır. Çalışan öncelik seçemez ve yalnızca kendi cihazını bağlayabilir. | Hepsi | 13 | Z | ✔ |
| FR-31 | Talep detayında açıklama, yorumlar ve durum geçmişi görülür. | Hepsi | 12 | Z | ✔ |
| FR-32 | Kapatılmamış talebe yorum yazılır. | Hepsi | 12 | Z | ✔ |
| FR-33 | Kullanıcı kapatılmamış talepteki **kendi yorumunu siler**; Admin herkesin yorumunu silebilir. | Hepsi | 12 | Z | ✔ |
| FR-34 | Talebin önceliği ve kategorisi değiştirilir. | A, B | 12 | Z | ✔ |
| FR-35 | Talep bir BT personeline atanır. | A, B | 12 | Z | ✔ |
| FR-36 | Talebin durumu değiştirilir; çözerken ve kapatırken açıklama zorunludur. Kapalı talep yeniden açılmaz. | A, B | 12 | Z | ✔ |

### Bakım

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-37 | Bakımlar listelenir; geciken bakımlar ayırt edilir. | A, B | 14 | Z | ✔ |
| FR-38 | Bir cihaz için önleyici veya düzeltici bakım planlanır. | A, B | 15 | Z | ✔ |
| FR-39 | Bakımın durumu değiştirilir; cihaz durumu buna göre otomatik güncellenir. | A, B | 15 | Z | ✔ |
| FR-40 | Bakıma maliyet, değişen parça ve açıklama girilir. Tamamlanan veya iptal edilen bakım değiştirilemez. | A, B | 15 | İ | ✔ |

### Bildirimler

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-41 | Kullanıcı yalnızca kendi bildirimlerini görür. | Hepsi | 16 | Z | ✔ |
| FR-42 | Okunmamış bildirim sayısı menüde gösterilir. | Hepsi | 4 | Z | ✔ |
| FR-43 | Bildirim tek tek veya topluca okundu yapılır. | Hepsi | 16 | Z | ✔ |
| FR-44 | Kullanıcı **kendi bildirimini siler**. | Hepsi | 16 | Z | ✔ |
| FR-45 | Bildirime dokununca ilgili talep, cihaz veya bakım açılır. | Hepsi | 16 | İ | ✔ |

### Raporlar

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-46 | Cihaz, talep ve bakım istatistikleri grafikle gösterilir. | A, B | 17 | Z | ✔ |
| FR-47 | Maliyet raporunu yalnızca Admin görür. | A | 17 | İ | ✔ |

### Kullanıcı ve rol yönetimi

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-48 | Kullanıcılar listelenir; onay bekleyenler filtrelenir. BT personeli yalnızca görüntüler. | A, B | 18 | Z | ✔ |
| FR-49 | Admin bekleyen başvuruyu onaylar veya reddeder. | A | 19 | Z | ✔ |
| FR-50 | Admin kullanıcının rolünü değiştirir. | A | 19 | Z | ✔ |
| FR-51 | Admin hesabı pasifleştirir veya yeniden açar. Son aktif Admin pasifleştirilemez, rolü düşürülemez. | A | 19 | Z | ✔ |
| FR-52 | Admin, kayıtlı bir çalışana geçici parolayla hesap açar. | A | 19 | İ | ✔ |

### Profil ve ayarlar

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-53 | Kullanıcı kendi profilini görür ve telefon numarasını günceller. | Hepsi | 20 | Z | ✔ |
| FR-54 | Kullanıcı açık, koyu veya sistem temasını seçer; seçim telefonda saklanır. | Hepsi | 21 | Z | — |

## Tüm ekranlar için ortak gereksinimler

| No | Gereksinim |
|---|---|
| NFR-01 | Veri çeken her ekranda yükleniyor, hata (tekrar dene düğmesiyle) ve boş durum gösterilir. |
| NFR-02 | Listeler aşağı çekerek yenilenir. |
| NFR-03 | Form hataları alanın altında, Türkçe ve anlaşılır gösterilir. |
| NFR-04 | Sunucu hataları teknik ayrıntı olmadan, Türkçe mesajla gösterilir. |
| NFR-05 | Ekranlar küçük telefonda (360 dp) ve tablette (800 dp) taşma olmadan çalışır. |
| NFR-06 | Yayın sürümü backend ile yalnızca HTTPS üzerinden konuşur; token güvenli depoda saklanır, parola saklanmaz. |
| NFR-07 | Uygulama Android'de çalışır. iOS şimdilik hedef dışı; disk yeri açılırsa projenin sonunda bir kez denenir. |
| NFR-08 | Silme ve geri alınamayan işlemlerden önce onay istenir. |

## Rol bazlı özet

C = oluştur, R = oku, U = güncelle, D = sil, — = erişim yok. Ayrıntılı yetki tablosu: `06-authentication-authorization.md`.

| Modül | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Cihazlar | C R U | C R U (konum hariç) | R (kendi) |
| Zimmet | C R U | C R U | R (kendi) + teslim onayı |
| Destek talepleri | C R U | C R U | C R (kendi) |
| Talep yorumları | C R D | C R, D (kendi) | C R (kendi talebi), D (kendi) |
| Bakım | C R U | C R U | — |
| Bildirimler | R U D (kendi) | R U D (kendi) | R U D (kendi) |
| Raporlar | R | R (maliyet hariç) | — (kendi özeti ana sayfada) |
| Kullanıcı ve rol | C R U | R | — |
| Profil | R U (kendi) | R U (kendi) | R U (kendi) |

Cihaz, zimmet, talep, bakım ve kullanıcı kayıtları **bilerek silinmez**: geçmişin kaybolmaması için durumları değiştirilir
(emekli, kapalı, iptal, pasif). Gerçek silme yorumlarda ve bildirimlerde yapılır.

## Kabul kriterleri

Adım 14'teki son testte hepsi gerçek backend ile denenir.

| No | Senaryo | Beklenen sonuç | Gereksinim |
|---|---|---|---|
| AC-01 | Yanlış parolayla giriş | Girilmez, hangi bilginin yanlış olduğu söylenmez | FR-01 |
| AC-02 | Kayıt ol, Admin onaylamadan giriş dene | Girilmez; onaydan sonra girilir | FR-02, FR-49 |
| AC-03 | Uygulamayı kapatıp aç | Oturum devam eder | FR-06 |
| AC-04 | Süresi dolmuş token ile işlem | Mesajla giriş ekranına dönülür | FR-07 |
| AC-05 | Üç rolle ayrı ayrı giriş | Her rol kendi menüsünü görür | FR-09 |
| AC-06 | `EMPLOYEE` token'ıyla `GET /api/v1/users` isteği | Backend 403 döner | FR-48 |
| AC-07 | `EMPLOYEE` başkasının talebini ister | Backend 403 döner | FR-28 |
| AC-08 | Zimmetli cihazı ikinci kişiye zimmetle | Reddedilir, anlaşılır mesaj gösterilir | FR-24 |
| AC-09 | Cihazı iade al | Cihaz "Müsait" olur, geçmişte görünür | FR-26 |
| AC-10 | Talebi açıklamasız kapat | Reddedilir | FR-36 |
| AC-11 | `EMPLOYEE` ve `ADMIN` ile kendi ve başkasının yorumunu silmeyi dene | `EMPLOYEE` yalnızca kendisininkini, `ADMIN` ikisini de silebilir | FR-33 |
| AC-12 | Bakımı başlat ve tamamla | Cihaz "Bakımda" olur, sonra önceki haline uygun duruma döner | FR-39 |
| AC-13 | Son aktif Admin'in rolünü düşür | Reddedilir | FR-51 |
| AC-14 | İnternet kapalıyken liste aç | Hata ekranı ve "Tekrar dene" görünür | NFR-01 |
| AC-15 | `01-project-overview.md`'deki örnek senaryo baştan sona | Her adım hatasız tamamlanır | Ana akış |
