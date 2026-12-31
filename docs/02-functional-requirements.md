# Fonksiyonel Gereksinimler

> Uygulamanın yapması gerekenler. Prompt, test ve commit'lerde bu numaralar kullanılır.

**Durum:** Onaylandı (2026-12-16); kapsam eki FR-55 - FR-66, NFR-09, NFR-10, AC-16 - AC-23 onaylandı (2026-12-25); FR-67 - FR-71, NFR-11 - NFR-13, AC-24 - AC-28 onaylandı (2026-12-26); FR-72 - FR-76, AC-29 - AC-31 onaylandı (2026-12-26) · **Karşıladığı isterler:** R19, R22 (bkz. `07-requirements-checklist.md`)

## Nasıl okunur?

- **Roller:** A = `ADMIN`, B = `IT_STAFF`, Ç = `EMPLOYEE`
- **Öncelik:** **Z** = zorunlu (A katmanı), ertelenmez · **F** = fark yaratan (B katmanı); ertelenme sırası `07` bölüm 4'te ·
  **K** = kapsam dışı; numarası korunur.
  FR-12, FR-20, FR-21, FR-27, FR-40, FR-45, FR-47 ve FR-52 önceden "zaman kalırsa" idi; 2026-12-25'te zorunlu oldu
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
| FR-12 | Özet kartına dokununca ilgili liste açılır. | Hepsi | 4 | Z | — |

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
| FR-20 | Cihazın konumu (bina, kat, oda) değiştirilir. | A | 6 | Z | ✔ |
| FR-21 | Cihazın yaşam döngüsü (zimmet, bakım, arıza olayları) zaman sırasıyla görülür. | A, B | 6 | Z | ✔ |

### Zimmet

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-22 | Tüm zimmetler listelenir; aktif olanlar filtrelenir. | A, B | 8 | Z | ✔ |
| FR-23 | Çalışan kendi aktif ve geçmiş zimmetlerini görür. | Ç | 8 | Z | ✔ |
| FR-24 | Müsait bir cihaz aktif bir çalışana zimmetlenir. | A, B | 10 | Z | ✔ |
| FR-25 | Çalışan kendisine teslim edilen cihazı onaylar. | Hepsi | 9 | Z | ✔ |
| FR-26 | Zimmet, fiziksel durum belirtilerek iade alınır; hasarlıysa açıklama zorunludur. | A, B | 10 | Z | ✔ |
| FR-27 | Cihaz bir çalışandan diğerine tek işlemle devredilir. | A, B | 10 | Z | ✔ |

### Destek talepleri

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-28 | Talepler listelenir. Çalışan yalnızca kendi taleplerini görür. | Hepsi | 11 | Z | ✔ |
| FR-29 | Talepler metinle aranır ve filtrelenir: durum (hepsi, çalışan kendi taleplerinde), öncelik ve "atanmamış" (A, B), "bana atanan" (B; Admin'e talep atanamaz). | Hepsi | 11 | Z | ✔ |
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
| FR-40 | Bakıma maliyet, değişen parça ve açıklama girilir. Tamamlanan veya iptal edilen bakım değiştirilemez. | A, B | 15 | Z | ✔ |

### Bildirimler

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-41 | Kullanıcı yalnızca kendi bildirimlerini görür. | Hepsi | 16 | Z | ✔ |
| FR-42 | Okunmamış bildirim sayısı menüde gösterilir. | Hepsi | 4 | Z | ✔ |
| FR-43 | Bildirim tek tek veya topluca okundu yapılır. | Hepsi | 16 | Z | ✔ |
| FR-44 | Kullanıcı **kendi bildirimini siler**. | Hepsi | 16 | Z | ✔ |
| FR-45 | Bildirime dokununca ilgili talep, cihaz veya bakım açılır. | Hepsi | 16 | Z | ✔ |

### Raporlar

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-46 | Cihaz, talep ve bakım istatistikleri grafikle gösterilir. | A, B | 17 | Z | ✔ |
| FR-47 | Maliyet raporunu yalnızca Admin görür. | A | 17 | Z | ✔ |

### Kullanıcı ve rol yönetimi

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-48 | Kullanıcılar listelenir; onay bekleyenler filtrelenir. BT personeli yalnızca görüntüler. | A, B | 18 | Z | ✔ |
| FR-49 | Admin bekleyen başvuruyu onaylar veya reddeder. | A | 19 | Z | ✔ |
| FR-50 | Admin kullanıcının rolünü değiştirir. | A | 19 | Z | ✔ |
| FR-51 | Admin hesabı pasifleştirir veya yeniden açar. Son aktif Admin pasifleştirilemez, rolü düşürülemez. | A | 19 | Z | ✔ |
| FR-52 | Admin, kayıtlı bir çalışana geçici parolayla hesap açar. | A | 19 | Z | ✔ |

### Profil ve ayarlar

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-53 | Kullanıcı kendi profilini görür ve telefon numarasını günceller. | Hepsi | 20 | Z | ✔ |
| FR-54 | Kullanıcı açık, koyu veya sistem temasını seçer; seçim telefonda saklanır. | Hepsi | 21 | Z | — |

### Kategori, departman ve denetim kaydı

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-55 | Cihaz kategorileri, cihaz sayısı ve bakım aralığıyla listelenir. | A, B | 23 | Z | ✔ |
| FR-56 | Kategori eklenir ve güncellenir. İçinde cihaz olan kategorinin teknik özellik türü değiştirilemez. | A, B | 24 | Z | ✔ |
| FR-57 | Departmanlar listelenir; aktif ve pasif olanlar ayırt edilir. | A | 25 | Z | ✔ |
| FR-58 | Departman eklenir ve güncellenir. | A | 26 | Z | ✔ |
| FR-59 | Departman pasife alınır veya yeniden açılır. Aktif çalışanı olan departman pasife alınamaz. | A | 26 | Z | ✔ |
| FR-60 | Denetim kaydı sayfa sayfa listelenir; işlem, kayıt türü ve tarih aralığına göre filtrelenir. | A | 27 | Z | ✔ |
| FR-61 | Denetim kaydında işlemi yapan, zamanı, eski ve yeni değerler görülür. Kayıt değiştirilemez. | A | 27 | Z | ✔ |

### Fark yaratan özellikler

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-62 | Cihazın etiketindeki QR kod veya barkod kamerayla okutulur ve cihazın detayı açılır. Çalışan yalnızca kendi cihazını bulur. | Hepsi | 22 | F | ✔ |
| FR-63 | İnternet yokken son görülen cihaz, zimmet, talep, bakım ve bildirim listesi "son güncelleme" zamanıyla okunur. Ekleme ve değiştirme yalnızca çevrimiçi yapılır. **Oturum doğrulanmadan saklı veri gösterilmez**, çünkü oturumu kapanmış ya da rolü değişmiş bir kullanıcıya eski ve yetkisiz veri gösterilebilir. | Hepsi | 5, 8, 11, 16 | F | — |
| FR-64 | (**Kapsam dışı**, karar 2026-12-31) Yeni cihaz, yeni talep ve yeni bakım formunda girilenler, uygulama arka plana geçip kapatılsa da taslak olarak kalır. | Hepsi | 7, 13, 15 | F | — |

**FR-64 neden yapılmadı?** Zorunlu bir ister değildir. Risk kuralında gün kayarsa ilk ertelenecek iş oydu (`07`). Son gün üç forma birden dokunmak, kod dondurmadan hemen önce çalışan
ekranları bozabilirdi; süre bağımsız denetimin bulgularına ve teslim paketine ayrıldı. Formdan geri çıkarken "Değişiklikler kaybolacak" uyarısı vardır; uygulama tamamen kapanırsa yazılanlar kaybolur.

### Tanıtım, yardım ve genel arama

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-67 | Açılış ekranı uygulamanın kimliğini ve bağlantı durumunu gösterir; kontrol bitince bekletmeden geçer. | Hepsi | 30 | F | ✔ |
| FR-68 | İlk açılışta üç sayfalık tanıtım bir kez gösterilir, atlanabilir ve Yardım'dan yeniden açılır. | Hepsi | 31 | F | — |
| FR-69 | Kullanıcı rolüne ait sık sorulan soruları okur ve bunlarda arama yapar. | Hepsi | 32 | F | — |
| FR-70 | Uygulamanın sürümü, geliştiricisi, proje ve ders bilgisi ile kullanılan açık kaynakların lisansları görülür. | Hepsi | 33 | F | — |
| FR-71 | Cihaz, talep, zimmet ve bakım kayıtları tek kutudan aranır; sonuçlar türüne göre gruplanır, dokununca detayı açılır. | A, B | 34 | F | ✔ |
| FR-72 | Ana sayfadaki arama çubuğundan aramaya, yanındaki simgeden QR okutmaya geçilir. | Hepsi (hedef role göre) | 4 | F | ✔ |
| FR-73 | Ana sayfa günün saatine göre selamlar, tarihi ve role göre kısa özeti gerçek sayılarla gösterir. | Hepsi | 4 | F | ✔ |
| FR-74 | Ana sayfada yalnızca kullanıcının yetkili olduğu hızlı işlemler görünür. | Hepsi | 4 | F | — |
| FR-75 | Cihaz satırı türünün ikon ve rengiyle görünür; yetkili kullanıcı satırı kaydırarak durum değiştirmeyi açar. | Hepsi (kaydırma A, B) | 5 | F | ✔ |
| FR-76 | Açık talep kartında son 6 ayda açılan taleplerin mini grafiği görünür. | A, B | 4 | F | ✔ |

### Arıza kaydı (kapsam dışı)

**Karar (2026-12-28): yapılmadı.** En düşük öncelikli işti; kalan süre test, erişilebilirlik ve teslim paketine ayrıldı. Kullanıcı arızayı destek talebiyle bildirir
(FR-30), onarım bakım kaydıyla izlenir (FR-38 - FR-40), arıza olayları cihazın yaşam döngüsünde okunur (FR-21). Uçlar backend'de vardır ve testlidir.

| No | Gereksinim | Roller | Ekran | Öncelik | Backend |
|---|---|---|---|---|---|
| FR-65 | Arıza kayıtları sayfa sayfa listelenir; metinle aranır, durum ve önem derecesine göre filtrelenir. | A, B | 28 | K | ✔ |
| FR-66 | Bir cihaz için arıza kaydı açılır ve güncellenir. Kapatırken sonuç açıklaması zorunludur; kapatılmış kayıt değiştirilemez. Kayıt, cihazın durumunu kendiliğinden değiştirmez. | A, B | 29 | K | ✔ |

## Tüm ekranlar için ortak gereksinimler

| No | Gereksinim |
|---|---|
| NFR-01 | Veri çeken her ekranda yükleniyor, hata (tekrar dene düğmesiyle) ve boş durum gösterilir. |
| NFR-02 | Listeler aşağı çekerek yenilenir. |
| NFR-03 | Form hataları alanın altında, Türkçe ve anlaşılır gösterilir. |
| NFR-04 | Sunucu hataları teknik ayrıntı olmadan, Türkçe mesajla gösterilir. |
| NFR-05 | Ekranlar küçük telefonda (360 dp) ve tablette (800 dp) taşma olmadan çalışır. |
| NFR-06 | Yayın sürümü backend ile yalnızca HTTPS üzerinden konuşur; token güvenli depoda saklanır, parola saklanmaz. |
| NFR-07 | Uygulama Android'de çalışır. iOS süre nedeniyle kapsam dışıdır. |
| NFR-08 | Silme ve geri alınamayan işlemlerden önce onay istenir. İstisna: bildirim silmede onay yerine "Geri al" sunulur; silme isteği bu süre dolunca gider (karar 2026-12-27). |
| NFR-09 | Backend'in sayfalı döndüğü listelerde (cihaz, zimmet, talep, bakım, bildirim, denetim kaydı) sona yaklaşınca sonraki sayfa kendiliğinden yüklenir. |
| NFR-10 | Ekranlar erişilebilirdir: ikon düğmelerinin sesli okuma etiketi vardır, dokunma alanı en az 48 dp'dir, renk tek başına anlam taşımaz, %130 yazıda taşma olmaz. |
| NFR-11 | Renk, boşluk, köşe, gölge ve yazı ölçüleri tek yerdeki tasarım değişkenlerinden gelir; açık ve koyu temada yazılar en az 4,5:1 (WCAG AA) kontrast taşır. |
| NFR-12 | Geçişler 200-350 ms sürer; telefonun "animasyonları kaldır" ayarı açıksa animasyon çalışmaz. |
| NFR-13 | Animasyonlar listede kaydırmayı yavaşlatmaz; veri yüklendikten sonra sürekli çalışan animasyon kalmaz. |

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
| Kategoriler | C R U | C R U | — |
| Departmanlar | C R U (pasife alma dahil) | — | — |
| Denetim kaydı | R | — | — |
| Arıza kaydı (yalnızca backend, ekranı yok) | C R U | C R U | — |
| Genel arama | R | R | — |
| Profil | R U (kendi) | R U (kendi) | R U (kendi) |

Cihaz, zimmet, talep, bakım, kullanıcı, kategori ve departman kayıtları **bilerek silinmez**: geçmişin kaybolmaması için durumları değiştirilir
(emekli, kapalı, iptal, pasif; kategori yalnızca güncellenir). Gerçek silme yorumlarda ve bildirimlerde yapılır.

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
| AC-14 | Telefonda saklı kopyası olmayan bir listeyi internet kapalıyken aç | Hata ekranı ve "Tekrar dene" görünür | NFR-01 |
| AC-15 | `01-project-overview.md`'deki örnek senaryo baştan sona | Her adım hatasız tamamlanır | Ana akış |
| AC-16 | Etiketinde cihazın demirbaş numarası olan QR kodu okut; sonra kayıtlı olmayan bir kod okut | İlkinde cihaz detayı açılır, ikincisinde "bulunamadı" mesajı görünür | FR-62 |
| AC-17 | Var olan adla kategori ekle; cihazı olan kategorinin türünü değiştir | İkisi de reddedilir, girilenler kalır | FR-56 |
| AC-18 | Aktif çalışanı olan departmanı pasife al | Reddedilir, anlaşılır mesaj gösterilir | FR-59 |
| AC-19 | Kullanıcının rolünü değiştir, denetim kaydına bak; `IT_STAFF` token'ıyla `GET /api/v1/audit-logs` iste | `ADMIN` eski ve yeni rolü görür; `IT_STAFF` 403 alır | FR-60, FR-61 |
| AC-20 | Cihaz listesini aç, interneti kapat, listeyi yeniden aç | Son liste ve "son güncelleme" zamanı görünür; ekleme düğmesi kapalıdır | FR-63 |
| AC-21 | (Kapsam dışı) Yeni talep formunu yarıda bırak, uygulamayı kapat, formu yeniden aç | Girilenler geri gelir; gönderince taslak silinir | FR-64 |
| AC-22 | Koyu temayı seç, uygulamayı kapatıp aç | Koyu tema sürer | FR-54 |
| AC-23 | (Kapsam dışı) Arızayı sonuç yazmadan kapat; kapatılmış arızayı değiştir | İkisi de reddedilir | FR-66 |
| AC-24 | Uygulamayı ilk kez aç, tanıtımı bitir veya atla; kapatıp yeniden aç | Tanıtım ilkinde görünür, ikincisinde görünmez | FR-67, FR-68 |
| AC-25 | Üç rolle Yardım'ı aç | Her rol yalnızca kendi sorularını görür | FR-69 |
| AC-26 | Hakkında'yı ve lisansları aç | Sürüm `pubspec.yaml` ile aynıdır, Inter'in OFL metni listededir | FR-70 |
| AC-27 | Telefonda animasyonları kapat, ekranlar arasında gezin | Geçişler anında olur, hiçbir bilgi eksilmez | NFR-12 |
| AC-28 | `IT_STAFF` bir cihazın demirbaş numarasını arar; `EMPLOYEE` `/search` adresine gider | İlkinde cihaz ve ona bağlı kayıtlar gruplu çıkar, ikincisi ana sayfaya yönlenir | FR-71 |
| AC-29 | Üç rolle ana sayfayı aç | Arama çubuğu, özet ve hızlı işlemler role göre değişir; yetkisiz işlem görünmez | FR-72, FR-73, FR-74 |
| AC-30 | `IT_STAFF` müsait cihazı sola kaydırıp "Arızalı" seçer; zimmetli cihazı kaydırmayı dener | İlkinde durum değişir, ikincisinde satır kaymaz | FR-75 |
| AC-31 | Mini grafiği `GET /reports/overview` cevabındaki `ticketTrend` ile karşılaştır | Noktalar aynı sayılardır | FR-76 |
