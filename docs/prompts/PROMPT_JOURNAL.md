# Prompt Günlüğü

> Proje boyunca verilen önemli prompt'lar: proje o an ne durumdaydı, prompt neden verildi, ne sonuç verdi.
> Prompt'lar sohbette verilen asıl isteklerin düzenlenmiş halidir.
> Tüm prompt'ların kısa listesi: [PROMPT_LOG.md](PROMPT_LOG.md)

## İçindekiler

| Kayıt | Konu | Adım |
|---|---|---|
| 1 | [Projenin analizi ve yol haritası](#kayıt-1-projenin-analizi-ve-yol-haritası) | - |
| 2 | [Prompt günlüğünün kurulması](#kayıt-2-prompt-günlüğünün-kurulması) | - |
| 3 | [Mimari ve UI/UX dokümanları](#kayıt-3-mimari-ve-uiux-dokümanları-adım-3) | Adım 3 |
| 4 | [Yetki tablosunun üç rolle denenmesi](#kayıt-4-yetki-tablosunun-üç-rolle-denenmesi-adım-4a-son-iş) | Adım 4a son iş |
| 5 | [Render deploy'unun "Live" olmaması](#kayıt-5-render-deployunun-live-olmaması-adım-4b) | Adım 4b |
| 6 | [Flutter temeli ve buluta ilk bağlantı](#kayıt-6-flutter-temeli-ve-buluta-ilk-bağlantı-adım-5) | Adım 5 |
| 7 | [Giriş, kayıt ve oturum](#kayıt-7-giriş-kayıt-ve-oturum-adım-6) | Adım 6 |
| 8 | [Kontrol listesini duyuruya birebir bağlama](#kayıt-8-kontrol-listesini-duyuruya-birebir-bağlama) | - |
| 9 | [Navigasyon, role göre menü ve ana sayfa](#kayıt-9-navigasyon-role-göre-menü-ve-ana-sayfa-adım-7) | Adım 7 |
| 10 | [Prompt standardının yazılması](#kayıt-10-prompt-standardının-yazılması) | - |
| 11 | [Cihaz modülü ve QR](#kayıt-11-cihaz-modülü-ve-qr-adım-8) | Adım 8 |
| 12 | [Tasarım sistemi ve ek ekranlar](#kayıt-12-tasarım-sistemi-ve-ek-ekranlar-adım-85) | Adım 8.5 |
| 13 | [Destek talepleri](#kayıt-13-destek-talepleri-adım-9) | Adım 9 |
| 14 | [Zimmet](#kayıt-14-zimmet-adım-10) | Adım 10 |
| 15 | [Bildirimler, profil ve ayarlar](#kayıt-15-bildirimler-profil-ve-ayarlar-adım-11) | Adım 11 |
| 16 | [Bakım ve raporlar](#kayıt-16-bakım-ve-raporlar-adım-12) | Adım 12 |
| 17 | [Yönetim ekranları ve genel arama](#kayıt-17-yönetim-ekranları-ve-genel-arama-adım-13) | Adım 13 |
| 18 | [Final](#kayıt-18-final-adım-14) | Adım 14 |
| 18.1 | [Bulutta hatırlatma üretimi](#181-bulutta-hatırlatma-üretimi-parça-2) | Parça 2 |
| 18.2 | [Uçtan uca testler ve AC-15](#182-uçtan-uca-testler-ve-ac-15-parça-3a---3b) | Parça 3a - 3b |
| 18.3 | [Erişilebilirlik ve son cila](#183-erişilebilirlik-ve-son-cila-parça-4---5) | Parça 4 - 5 |
| 18.4 | [Çevrimdışı okuma](#184-çevrimdışı-okuma-parça-7) | Parça 7 |
| 18.5 | [Bağımsız denetim](#185-bağımsız-denetim-parça-6) | Parça 6 |
| 18.7 | [Üç rol videosu: plan ve Video 3](#187-üç-rol-videosu-plan-ve-video-3-parça-9) | Parça 9 |
| 18.8 | [Görsel güzelleştirme ve dikey video](#188-görsel-güzelleştirme-ve-dikey-video-parça-9) | Parça 9 |
| 18.9 | [Video 1 ve Video 2](#189-video-1-ve-video-2-parça-9) | Parça 9 |
| 18.10 | [Sürüm 1.0.1 ve tanıtım videoları](#1810-sürüm-101-ve-tanıtım-videoları-parça-9) | Parça 9 |
| 18.11 | [Örnek hesapların parolası](#1811-örnek-hesapların-parolası-parça-10) | Parça 10 |
| 18.6 | [Kapanış ve proje özeti](#186-kapanış-ve-proje-özeti-parça-11) | Parça 11 |
| 18.12 | [Yeni plan: zip teslimi ve on günlük gösterim](#1812-yeni-plan-zip-teslimi-ve-on-günlük-gösterim-parça-11) | Parça 11 |

Eski prompt metinlerinde geçen dosya adlarının bugünkü yeri: [README.md, bölüm 9](README.md#9-eski-ve-yeni-dosya-adları).

---

## Kayıt 1: Projenin analizi ve yol haritası

**Tarih:** 2026-12-16

**Projenin durumu:** Repoda yalnızca boş Flutter iskeleti ve içi doldurulmamış doküman şablonları vardı.

**Neden verildi:** Kod yazmadan önce hocanın isterlerini eksiksiz çıkarmak ve işi adımlara bölmek için.

**Prompt:**

> Ekteki metin, Mobil Yazılım Geliştirme dersi dönem projemin duyurusu ve hocamın tüm isterlerini içeriyor.
> Proje repom: github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager
>
> Bir prompt mühendisi gibi çalışarak projeyi PDD yaklaşımıyla, isterleri en iyi karşılayacak şekilde geliştirmemiz gerekiyor.
>
> 1. Önce duyuruyu ve repodaki mevcut yapıyı incele, sistemi tam olarak anla. Gerekirse mevcut yapı değiştirilebilir.
> 2. Hocanın bütün isterlerini çıkar. Projeye her devam ettiğimizde bu isterleri kontrol et.
> 3. Projeyi nasıl anladığını açıkla ve yapılacakları adım adım sırala.

**Sonuç:** 25 maddelik ister listesi, 21 ekranlık plan ve 15 adımlık yol haritası çıktı
([07-requirements-checklist.md](../07-requirements-checklist.md)). Backend'de 4 eksik bulundu: silme işlemi, kayıt akışı,
oturum süresi ve buluta kurulum. Ardından mevcut Spring Boot backend'iyle devam etmeye karar verildi.

---

## Kayıt 2: Prompt günlüğünün kurulması

**Tarih:** 2026-12-16

**Projenin durumu:** Yol haritası ve 54 gereksinim yazılmıştı. Prompt'lar yalnızca tek satırlık özetlerle tutuluyordu.

**Neden verildi:** O özetler bir prompt'un neden verildiğini ve neyi değiştirdiğini anlatmıyordu. Hocanın prompt mühendisliği
sürecini repodan takip edebilmesi gerekiyordu.

**Prompt:**

> Proje boyunca verdiğim önemli prompt'ların tutulduğu bir dosya oluştur. Her kayıtta projenin o anki durumu, prompt'un neden
> verildiği veya neyi düzelttiği, prompt metni ve elde edilen sonuç bulunsun.
>
> Kurallar:
>
> - Her prompt'u değil, yalnızca sonuç getiren önemli adımları kaydet. Kayıtlar ne çok az ne de gereksiz fazla olsun.
> - "Bunu ekleyeyim mi?" diye sor ve yalnızca ben onaylarsam ekle.
> - Bu yöntemi bütün proje süresince uygula.

**Sonuç:** Prompt günlüğü oluşturuldu ve önemli prompt'ların onaydan sonra kaydedilmesi kuralı getirildi.

## Kayıt 3: Mimari ve UI/UX dokümanları (Adım 3)

**Tarih:** 2026-12-16

**Projenin durumu:** `01`, `02`, `04` ve `06` onaylıydı. `03`, `05` ve modül şablonları boştu, Flutter kodu yoktu.

**Neden verildi:** Kod yazmadan önce mimariyi, durum yönetimini ve 21 ekranın akışını dokümana bağlamak için
(PDD: önce doküman).

**Prompt:**

> CLAUDE.md ve docs/07'yi oku, ardından docs/01, 02, 04 ve 06'yı incele. Yalnızca Adım 3'ü yapacağız, Flutter kodu yazma.
>
> 1. Önce ana renk, genel görünüm ve durum yönetimi (Provider mı, Riverpod mu) için seçenekli sorular sor. Her soruda
>    önerini ve nedenini belirt. Sade bir yapı istiyorum.
> 2. docs/03'ü doldur: lib/ klasörleri, bir isteğin ekrandan backend'e yolculuğu (şemayla), durum yönetimi, API istemcisi,
>    401/403/409/internet yok hataları, token saklama, tek merkezi yetki dosyası, isimlendirme ve paketler (her biri neden gerekli).
> 3. docs/05'i doldur: 21 ekranın amacı, rolü ve FR numaraları, navigasyon akışı (Mermaid), role göre menü, renk ve yazı
>    kuralları, Loading/Error/Empty, 360 ve 800 dp için responsive kurallar.
> 4. Modül şablonlarına eksik olan "Kodlama standartları ve mimari kurallar" başlığını ekle.
> 5. Dokümanlarla çelişki varsa kendin karar verme, bana sor.

**Sonuç:**

- 4 karar seçenekli sorularla alındı: indigo ana renk, alt menü, Provider, go_router.
- Hata biçimi ve 401/403 davranışı backend kaynak kodundan doğrulandı; hatalı girişin de 401 döndüğü fark edildi.
- 21 ekran rota, rol ve FR ile eşlendi; 10 modül şablonu 11 başlığa tamamlandı.
- Yapay zekâ ile yapılan ikinci kontrolde iki küçük düzeltme yapıldı (AC-10'un hata kodu, hatırlatma silme notu).
  Dokümanlar onaylandı, kod yazılmadı.

## Kayıt 4: Yetki tablosunun üç rolle denenmesi (Adım 4a son iş)

**Tarih:** 2026-12-18

**Projenin durumu:** Backend bu repoya kopyalanmış, E1-E3 düzeltilmişti (180 test geçiyordu). `06`'daki yetki tablosu
koddan çıkarılmıştı ama hiç çalıştırılarak denenmemişti.

**Neden verildi:** Adım 4a'yı kapatmak ve tablonun gerçekten backend'in davranışıyla aynı olduğunu göstermek için (R15).

**Prompt:**

Asıl mesaj: "continue". Görev, docs/07'deki Adım 4a planının son maddesinden geliyordu.

Düzenlenmiş hali:

> docs/06'daki yetki tablosunun her satırını ADMIN, IT_STAFF ve EMPLOYEE rolleriyle dene; "Kendi" yazan satırlarda kendi
> kaydını ve başkasının kaydını ayrı ayrı dene; tokensız ve bozuk token isteklerini dene; uymayan satır varsa düzeltmeden bildir.

**Sonuç:**

- `PermissionMatrixIntegrationTest`: 46 satır × 3 rol. ✖ olan rol 403 almalı, ✔ olan rol rol katmanından geçmeli; her satırın
  gerçekten bir Controller ucuna karşılık geldiği de kontrol edildi.
- İlk çalıştırmada bir satır kaldı: EMPLOYEE'nin cihaz detayı Service'teki "kendi" kuralıyla 403 dönüyordu. Rol katmanı reddi
  ile "kendi kaydın değil" reddinin farklı olduğu görüldü; test iki 403'ü mesajından ayıracak şekilde düzeltildi (K işareti).
- Bir satır bilerek bozulunca testin yakaladığı görüldü. Tüm backend: 226 test geçti. Mobilden henüz denenmedi.
- "Kendi" satırlarında kendi kaydı ile başkasının kaydı bu testte ayrı ayrı denenmedi. Test yalnızca rol katmanından
  geçildiğini kontrol ediyor; ayrıntı modül testlerinde (`TicketIntegrationTest`, `AssignmentIntegrationTest`,
  `NotificationAuditIntegrationTest`).
- Tokensız ve bozuk token istekleri bu testte yok; daha önceki `SecurityWebMvcTest` bunları 401 ile deniyor (bu oturumda
  226 testin içinde geçti). Uymayan tek satırda backend değil test düzeltildi ve kullanıcıya bildirildi.
- Canlı istek denemesi yerine aynı güvenlik zincirinden geçen otomatik test yazıldı; dışarıdan canlı deneme 4b'de bulutta
  yapılacak.

## Kayıt 5: Render deploy'unun "Live" olmaması (Adım 4b)

**Tarih:** 2026-12-18

**Projenin durumu:** Backend Docker ile Render'a, veritabanı Neon'a (PostgreSQL 18.7) alınmıştı. Uygulama açılıyordu
("Started ItOpsManagerApplication in 68 seconds") ama deploy dakikalarca "In progress" kaldı; dışarıdan istekler cevapsızdı.

**Neden verildi:** Takılmanın nedenini kod değiştirmeden önce bulmak.

**Prompt (düzenlenmiş):**

> Hiçbir şeyi değiştirmeden önce takılmayı log'da görünür kılacak ayarları öner (GC log'u, Hikari ve JDBC zaman aşımları).
> Render'ın sağlık kontrolünün veritabanına bağlı olup olmaması gerektiğini, bellek ve CPU önerilerini ve Docker olmadan
> yerelde 0.15 CPU / 512 MB ile yeniden üretmenin bir yolunu açıkla. Ben onaylamadan commit atma.

**Sonuç:**

- Neon'da backend'in hiç bağlantısı yoktu ve Neon uyuyordu: veritabanında takılan bir sorgu yoktu.
- Eklenenler: veritabanına gitmeyen `/api/health/live` (Render'ın sağlık kontrolü buna alındı), JDBC `socketTimeout`,
  küçük bağlantı havuzu, GC/Hikari/erişim logları, `-Xms256m` (açılıştaki GC sayısı yerelde 183'ten 16'ya indi).
- **Test edilen ve yanlış çıkan hipotez:** Yerel testte tokensız `HEAD` isteğinin, GET için açılan güvenlik kuralına uymadığı
  ve 401 aldığı görüldü. Render'ın sağlık kontrolünü HEAD ile yaptığı ve bu yüzden Live olmadığı düşünüldü; HEAD izni
  eklendikten sonra deploy Live oldu. Ama erişim log'u Render'ın kontrolü **GET** ile yaptığını gösterdi
  (`GET /api/health/live 200 ... "Render/1.0"`, 5 saniyede bir). Yani düzeltmeyi yapan HEAD izni değildi.
- **Olası asıl neden (kesinleşmedi):** 0.15 CPU'da 68-76 saniyelik açılış ve Render'ın portu geç ya da hiç algılaması
  (log'da "No open ports detected" satırı görüldü). `-Xms256m` açılışı kısalttıysa asıl düzeltme bu olabilir. Live olan
  deploy'dan (`3a3495d`) hemen önce Render'da sağlık kontrolü yolu ve `DB_URL` de değiştirildiği için sonuç tek bir nedene
  bağlanamıyor.
- Ders: bir düzeltmeden sonra sorunun geçmesi, o düzeltmenin nedeni çözdüğünü kanıtlamaz; ölçmek gerekir. Spring Security'de
  `HttpMethod.GET` kuralı HEAD'i kapsamaz (bu doğru, ama bu sorunun nedeni değildi).

## Kayıt 6: Flutter temeli ve buluta ilk bağlantı (Adım 5)

**Tarih:** 2026-12-22

**Projenin durumu:** Backend bulutta çalışıyordu (Render + Neon), uyanma süresi 75,7 sn ölçülmüştü. İki prompt dosyası
(`project-setup.md`, `api-client.md`) onaylanmıştı. Mobilde henüz kod yoktu.

**Neden verildi:** Uygulamanın temelini yazmak ve gerçekten bulut backend'ine bağlandığını cihazda görmek.

**Prompt (düzenlenmiş):**

> İki prompt dosyasını onaylıyorum, kodu yaz. Testler ve `flutter analyze` geçince küçük commit'lerle push et; her commit
> mesajında FR/NFR numarası olsun. Bitince uygulamayı emülatörde `config/cloud.json` ile çalıştır ve açılış ekranında
> backend'in cevabını gördüğümüzü ekran görüntüsüyle doğrula. İlk Gradle derlemesinden önce ve sonra boş disk alanını söyle;
> 3 GB'ın altına düşerse dur ve bana sor.

**Sonuç:**

- 7 commit atıldı, 85 test geçti. Analiz, Dio'nun atlanan bir hata türünü (`transformTimeout`) yakaladı. Bir ekran testi,
  sayacın gerçek saatle ölçüldüğünü ortaya çıkardı. İkisi de düzeltildi.
- İlk Gradle derlemesi Android NDK dahil yaklaşık 6 GB indirdi ve boş alan 2,5 GB'a düştü. Kural gereği durulup soruldu;
  yer açıldıktan sonra devam edildi.
- Emülatörde Render uyuyordu: "Sunucu uyanıyor" mesajı göründü, 76. saniyede `neondb` / 18.7 / 10-60-7 geldi.
- Ders: tasarım aşamasında ölçülen uyanma süresi (75,7 sn), uygulamada 120 saniyelik sınırın neden gerektiğini doğruladı.
  Sınır bir tahmin değil, ölçümden geliyor.

## Kayıt 7: Giriş, kayıt ve oturum (Adım 6)

**Tarih:** 2026-12-25

**Projenin durumu:** Flutter temeli hazırdı ve uygulama buluta bağlanıyordu. Kullanıcı girişi ve korumalı ekran yoktu.

**Neden verildi:** İlk modülü PDD sırasıyla (doküman, prompt, kod, test) baştan sona yapmak ve sonraki modüllere örnek olacak
döngüyü kurmak.

**Prompt (düzenlenmiş):**

> Bu oturumda yalnızca Adım 6'yı yap: giriş, kayıt ve oturum (FR-01 - FR-08). Sırayı bozma: modül dokümanı, onayım, prompt
> dosyası, onayım, kod, test, açıklama, kapanış. API alanlarını backend kodundan doğrula, tahmin etme. Önce model ve
> repository, sonra AuthProvider, en son ekranlar. Sahte veri yok. Emülatörde üç rolle dene; parolayı ben gireceğim. Her aşama
> ayrı commit olsun, denenmeyeni açıkça yaz.

**Sonuç:**

- Üç ekran, oturum yönetimi ve korumalı rotalar yazıldı. 146 test geçti; emülatörde bulutla üç rolle denendi.
- Doküman aşamasında, giriş ekranında beklerken sunucunun uyuyabileceği fark edildi; giriş ve kayıt için 120 sn istisnası kod
  yazılmadan eklendi.
- Bir ekran testi, parola değişiminden sonra ekranın kapanmadığını yakaladı: gereksiz bir durum bildirimi router'ın kapanan
  ekranı geri getirmesine yol açıyordu.
- Ders: her parçayı ayrı test etmek yetmez; bu hata ancak ekran, oturum ve router birlikte çalıştırılınca göründü.

## Kayıt 8: Kontrol listesini duyuruya birebir bağlama

**Tarih:** 2026-12-25

**Projenin durumu:** `docs/07`'de 25 ister vardı. Her isterin duyurunun hangi maddesine dayandığı ve projede nerede
karşılandığı yazmıyordu.

**Neden verildi:** Hoca her isterin kendi duyurusundan geldiğini ve kanıtının nerede olduğunu tek tabloda görebilmeli.

**Prompt (düzenlenmiş):**

> `docs/00`'ı baştan sona oku. Eksik maddeleri yeni R satırı olarak ekle. Her satıra "Duyurudaki dayanak" ve "Kanıt"
> sütunlarını ekle. Durumları gerçek duruma göre güncelle, yapılmamış bir şeyi tamam gösterme. `CLAUDE.md`'ye "her adımın
> başında ve sonunda docs/00 ve docs/07 karşılaştırılır" kuralını ekle.

**Sonuç:**

- 9 yeni ister eklendi (R26 - R34), toplam 34 oldu ([07-requirements-checklist.md](../07-requirements-checklist.md)).
- Alıntılar ve dosya yolları betikle doğrulandı.
- Duyurunun her bölümünü R satırlarına bağlayan ters kontrol tablosu eklendi.
- Çelişen karar bulunmadı. Teslim tarihinin duyuruda yazmadığı ortaya çıktı.

## Kayıt 9: Navigasyon, role göre menü ve ana sayfa (Adım 7)

**Tarih:** 2026-12-25

**Projenin durumu:** Giriş ve oturum çalışıyordu. Girişten sonra bütün roller aynı geçici sayfayı görüyordu.

**Neden verildi:** Her rolün yalnızca kendi menüsünü ve sayılarını görmesi, yetkisiz sayfaya gidememesi için.

**Prompt (düzenlenmiş):**

> Yalnızca Adım 7'yi yap (FR-09 - FR-12, FR-42). Sıra: modül dokümanı, onayım, prompt, onayım, kod, test, açıklama, kapanış.
> Rapor alanlarını backend kodundan doğrula. Menüyü `permissions.dart`'tan üret, yetkisiz rotayı ana sayfaya yönlendir. Sahte
> veri yok. Emülatörde üç rolle dene; parolayı ben gireceğim.

**Sonuç:**

- Menü, rota koruması, ana sayfa ve rozet yazıldı. 202 test geçti, bulutla üç rolle denendi.
- Emülatör, testlerin görmediği bir yatay ekran kaymasını gösterdi; önce testi yazılıp düzeltildi.
- Ekran testleri prompt'taki sahte depo yerine sahte HTTP cevabı kullandı; böylece gerçek repository kodu da teste girdi, bu
  sapma prompt dokümanına not edildi.
- Ders: testteki ekranın çentiği yoktu, bu yüzden gerçek cihaz görünümüne ayrıca bakmak gerekiyor.

## Kayıt 10: Prompt standardının yazılması

**Tarih:** 2026-12-25

**Projenin durumu:** Adım 0-7 bitmişti. Modül prompt'ları vardı ama ortak bir kalıba göre yazılmamıştı.

**Neden verildi:** Hoca dersin en önemli kısmı olarak prompt'ları değerlendiriyor. Prompt'ların ölçülebilir, karşılaştırılabilir
ve duyuruya dayalı olması gerekiyordu.

**Prompt (düzenlenmiş):**

> `docs/00`'daki prompt maddelerine dayanan 10 bölümlük bir standart yaz. Her bölüm için projeden iyi ve kötü örnek ver. Mevcut
> prompt'ları değiştirmeden standarda göre değerlendir, boşluk tablosu çıkar, boş şablonu ekle. Bitirmeden öz denetim yap.

**Sonuç:**

- 26 duyuru alıntısına dayanan bir standart, 8 yazım kuralı ve şablon yazıldı ([PROMPT_STANDARD.md](PROMPT_STANDARD.md)).
- Boşluk tablosu en büyük eksiği gösterdi: eski prompt'ların ve günlük kayıtlarının hiçbirinde öz denetim yoktu.
- Eski dosyalar kullanıldıkları haliyle bırakıldı, standart Adım 8'den itibaren uygulanıyor.

**Öz denetim:**

- Her bölümün duyuruda dayanağı var mı? Evet; alıntılar ve bölüm eşleşmeleri betikle doğrulandı.
- Örnekler projeden mi? İyi örneklerin 7'si mevcut prompt'lardan birebir, 3'ü Adım 8'e göre yazıldı. Kötü örneklerden yalnızca
  biri gerçekten kullanılmıştı ("continue", Kayıt 4).
- Boşluk tablosu dosyalar okunarak mı çıkarıldı? Evet. "Var" ile "kısmen" ayrımı yoruma dayanır.
- Denenmeyen: bu kayıt yazılırken standartla henüz bir modül prompt'u yazılmamıştı.

## Kayıt 11: Cihaz modülü ve QR (Adım 8)

**Tarih:** 2026-12-25 / 2026-12-26

**Projenin durumu:** Navigasyon ve ana sayfa vardı. Cihaz sekmesi boş bir sayfaydı, 202 test geçiyordu.

**Neden verildi:** FR-13 - FR-21 ve QR (FR-62) yazılacaktı. Testlerin geçmesi, uygulamanın gerçek ekranda ve bulut verisiyle
doğru çalıştığını göstermiyordu.

**Prompt (düzenlenmiş):**

> `docs/prompts/assets.md`'ye birebir uy. Beş parçayı sırayla yaz, her parça testleri ve analyze geçince commit'lensin. Sonra
> emülatörde E1-E10'u bulutla dene: önce çalışan, sonra BT personeli, sonra yönetici. Parolayı yalnızca gizli dosyadan değişken
> olarak kullan, hiçbir yere yazma. Giriş iki denemede olmazsa dur ve sor.

**Sonuç:**

- 4 yeni ekran (toplam 8) ve 341 test.
- Kod aşamasında testler iki hata buldu: çift dokunmada formun çökmesi ve açık listeye yeni filtrenin uygulanmaması.
- Emülatör, testlerin göremediği üç arayüz hatasını gösterdi. Her biri için önce hatayı gösteren test yazıldı, sonra düzeltildi.
- Debug sürümde görülen "yanıt vermiyor" uyarısı incelendi: emülatörün belleği dolmuştu, profile sürümde tekrarlanmadı.
- Ders: Test verisi gerçeğe benzemeli. Kısa liste, kaydırma hatasını gizlemişti.

**Öz denetim:**

- Parola repoya girdi mi? Hayır, arandı.
- Her şey denendi mi? Hayır, gerçek telefon ve arka planda kamera denenmedi.

## Kayıt 12: Tasarım sistemi ve ek ekranlar (Adım 8.5)

**Tarih:** 2026-12-26

**Projenin durumu:** Cihaz modülü çalışıyordu ve 341 test geçiyordu. Ekranlar işlevseldi ama sadeydi; açılış, tanıtım, yardım ve
hakkında ekranları yoktu.

**Neden verildi:** Sonraki modüller aynı görünümle kurulacaktı. Tasarımı sonradan değiştirmek bütün ekranlara yeniden dokunmak
demekti.

**Prompt (düzenlenmiş):**

> Büyük firma uygulamalarının kalite ilkelerini ölçülebilir kabul kriterlerine çevir, marka veya ekran kopyalama. Önce dokümanı
> göster, onaysız kod yazma. Parça parça ilerle, görüntüleri göster. Gerçek veri yoksa grafik ekleme. Sonunda emülatörde üç rolle
> dene.

**Sonuç:**

- 4 yeni ekran (toplam 12), ortak bileşenler, 498 test ve 24 golden görüntü.
- Mini grafik tek kartta kaldı, çünkü backend'de tek gerçek zaman serisi vardı.
- İkon fontu 15,2 MB yerine 18 KB: yalnızca kullanılan ikonlar ayrıldı.
- Emülatör, testlerin görmediği üç hata gösterdi; üçü de testi yazılarak düzeltildi.
- Ders: Görünümü yazıyla tarif etmek yetmedi. Görüntüye bakarak verilen kısa geri bildirimler (başlığı kaldır, ünlemi kaldır)
  tasarımı en çok ilerleten prompt'lar oldu.

**Öz denetim:**

- Renkler okunuyor mu? Evet, en düşük kontrast 5,12 (sınır 4,5).
- Davranış bozuldu mu? Hayır, değişen test beklentileri yalnızca görünümle ilgiliydi.
- Her şey denendi mi? Hayır, gerçek telefon ve ekran okuyucu denenmedi.

## Kayıt 13: Destek talepleri (Adım 9)

**Tarih:** 2026-12-26

**Projenin durumu:** Cihaz modülü ve tasarım sistemi hazırdı, 498 test geçiyordu.

**Neden verildi:** Talep, üç rolün aynı kayıt üzerinde çalıştığı ilk modüldü: çalışan açar, BT çözer, yönetici atar ve kapatır.

**Prompt (düzenlenmiş):**

> Kuralları backend kodundan doğrula, uyumsuzlukları listele ve sor. Onaydan sonra parça parça yaz, görüntüleri göster. Emülatörde üç
> rolle, yalnızca `MOB-TEST` talepleriyle dene.

**Sonuç:**

- 3 yeni ekran (toplam 15) ve 608 test.
- Kod yazılmadan beş backend uyumsuzluğu bulundu; hiçbiri backend değişikliği gerektirmedi.
- Emülatör, testlerin görmediği iki hata gösterdi: panel kapanınca açılan klavye ve üst üste binen onay işareti. İkisi de testi
  yazılarak düzeltildi.
- Emülatör betiği bir kez giriş ekranını doğrulamadan demo parolasını giriş ekranı dışında gönderdi; olay araştırıldı ve odağın bir
  düğmede olduğu, parolanın hiçbir alana girmediği, bulut kayıtlarında da bulunmadığı görüldü. Betik artık giriş ekranını görmeden
  parola yazmıyor.
- Ders: Deneme sırası da planlanmalı. Talepler erken kapatıldığı için internetsiz yorum emülatörde denenemedi.
- Ders: Otomasyon, girdi yazmadan önce ekranın durumunu doğrulamalı.

**Öz denetim:**

- Ana sayfa kartları listelerle aynı mı? Evet, beşi de.
- Başka talebe dokunuldu mu? Hayır.
- Her şey denendi mi? Hayır; internetsiz yorum yalnızca testli, gerçek telefon ve ekran okuyucu denenmedi.

## Kayıt 14: Zimmet (Adım 10)

**Tarih:** 2026-12-27

**Projenin durumu:** 15 ekran ve 608 test vardı. Zimmet sekmesi "sonraki adımda eklenecek" sayfasıydı.

**Neden verildi:** Zimmet, cihazı, çalışanı ve onayı birbirine bağlar; geri alınamayan işlemler içerir.

**Prompt (düzenlenmiş):**

> Kuralları backend kodundan doğrula, uyumsuzlukları listele ve sor. Parça parça yaz, görüntüleri göster, onaysız canlı veriye dokunma. Emülatörde yalnızca `MOB-TEST-002` ile dene; beklenmeyen kayıt oluşursa dur.

**Sonuç:**

- 3 yeni ekran (toplam 18) ve 727 test.
- Yedi backend uyumsuzluğu, backend değişmeden mobilde karşılandı.
- Çifte zimmet bulutta denendi: ikinci istek reddedildi, kayıt oluşmadı.
- Üç görünüm hatası emülatörden önce, görüntülere bakılırken bulundu.
- Ders: Kalıcı kayıt sayısını baştan yazmak, canlı denemeyi denetlenebilir yaptı.
- Ders: Bozuk yazılan metin uygulama hatası gibi göründü, nedeni emülatörün belleğiydi. Düzeltmeden önce neden ölçülmeli.

**Öz denetim:**

- Başka cihazın zimmetine dokunuldu mu? Hayır.
- Parola, giriş ekranı doğrulanmadan yazıldı mı? Hayır.
- Her şey denendi mi? Hayır; bakımdaki ve arızalı cihaz yalnızca testli, gerçek telefon denenmedi.

## Kayıt 15: Bildirimler, profil ve ayarlar (Adım 11)

**Tarih:** 2026-12-28

**Projenin durumu:** 18 ekran ve 741 test vardı. Bildirimler, Profil ve Ayarlar "sonraki adımda eklenecek" sayfasıydı.

**Neden verildi:** Mobilde bildirim silme eksikti; bildirimler talep ve cihaz ekranlarını birbirine bağlıyordu.

**Prompt (düzenlenmiş):**

> Kuralları backend kodundan doğrula, uyumsuzlukları listele ve sor. Silmede onay yerine "Geri al" kullan; uygulama kapanırsa bekleyen silme hemen gitsin. Parça parça yaz, görüntüleri göster. Emülatörde demo parolasını değiştirme, telefonu eski değerine döndür, beklenmeyen kalıcı değişiklikte dur.

**Sonuç:**

- 3 yeni ekran (toplam 21) ve 846 test.
- Backend değişmedi; ham durum adları ve eskiyen gün sayıları mobilde düzeltildi.
- Emülatörde üç rolle denendi, düzeltme gerektiren hata çıkmadı.
- Bir bildirim planlandığı gibi kalıcı silindi; telefon eski değerinde, parola aynı.
- Ders: Deneme aracı "Geri al" süresinden yavaştı ve tek silme hakkı erken harcandı. Süreli işlemler önce internetsiz prova edilmeli.
- Ders: Betik 25 bildirimin 24'ünü gördü; hata uygulamada değil, hızlı kaydıran betikteydi. Düzeltmeden önce ikinci bir ölçüm yapılmalı.

**Öz denetim:**

- Planlanandan fazla kayıt silindi mi? Hayır.
- Parola, giriş ekranı doğrulanmadan yazıldı mı? Hayır.
- Her şey denendi mi? Hayır; arka planda silme internet açıkken yalnızca testli, gerçek telefon denenmedi.

## Kayıt 16: Bakım ve raporlar (Adım 12)

**Tarih:** 2026-12-28

**Projenin durumu:** 21 ekran ve 846 test vardı. Bakımlar ve Raporlar "sonraki adımda eklenecek" sayfasıydı.

**Neden verildi:** Cihazın bakım süreci mobilde izlenemiyordu; toplanan veriyi özetleyen bir rapor ekranı da yoktu.

**Prompt (düzenlenmiş):**

> Kuralları backend kodundan doğrula, uyumsuzlukları listele ve sor. Parça parça yaz; bakım ekranlarında ve rapor grafiklerinde dur, görüntüleri göster. Rapor değerleri yalnızca backend'den gelsin. Emülatörde yalnızca `MOB-TEST-002`'yi kullan; iki bakım kaydından fazlası oluşursa dur, sonunda cihaz Müsait ve İyi kalsın.

**Sonuç:**

- 3 yeni ekran (toplam 24), dokuz grafik ve 1024 test.
- Backend değişmedi; altı uyumsuzluk mobilde karşılandı.
- İncelemede iki rötuş yapıldı: son satır artık yüzen düğmenin altında kalmıyor, rapor özetleri istatistik kutusu oldu.
- Emülatörde iki hata bulundu ve düzeltildi: seçimden sonra kalan tarih hatası ve yanlış "açık bakım" metni.
- Ders: Testler geçtiği hâlde "açık bakım" metni yanlıştı; sayının anlamı ancak gerçek veriyle karşılaştırınca anlaşıldı.
- Ders: Betik klavye açıkken kaydırınca açıklamaya harf yazdı. Göndermeden önceki denetim bunu yakaladı, bozuk kayıt oluşmadı.

**Öz denetim:**

- Planlanandan fazla kayıt oluştu mu? Hayır, tam iki kayıt (#200, #201).
- Rapor değerleri API ile aynı mı? Evet.
- Her şey denendi mi? Hayır; internetsiz durum değiştirme ve talebe bağlı bakım yalnızca testli, gerçek telefon denenmedi.

---

## Kayıt 17: Yönetim ekranları ve genel arama (Adım 13)

**Tarih:** 2026-12-28

**Projenin durumu:** 24 ekran ve 1024 test vardı. Kullanıcılar "sonraki adımda eklenecek" sayfasıydı; kategori, departman, denetim kaydı ve genel arama yoktu.

**Neden verildi:** Başvurular ve roller telefondan yönetilemiyor, kimin neyi değiştirdiği görülemiyordu.

**Prompt (düzenlenmiş):**

> Kuralları backend kodundan doğrula, uyumsuzlukları listele ve sor. Önce backend yetki testini tek başına gönder, Render'ın CI'ı beklediğini birlikte doğrulayalım. Ekranları parça parça yaz, DUR noktalarında görüntüleri göster. Emülatörde yalnızca Fatma'nın hesabını değiştir ve sonunda aktif Çalışan bırak; bir kategori ve bir departmandan fazlası oluşursa dur.

**Sonuç:**

- 8 yeni ekran (toplam 32) ve 1229 test; yetki testi 46 satırdan 59'a çıktı.
- Backend'de yalnızca test dosyası değişti. Render, deploy'a CI'ın son işiyle aynı dakikada başladı.
- Emülatörde yatay hizalama hatası bulundu ve düzeltildi.
- Ders: 106 golden görüntü bu hatayı yakalamadı, çünkü hiçbirinde kamera çentiği yoktu.
- Ders: Silinemeyen kayıt riski olan ret denemesi internet kapalıyken yapıldı; kontrol çalışmasaydı bile kayıt oluşmazdı.

**Öz denetim:**

- Planlanandan fazla kayıt oluştu mu? Hayır.
- Başka hesap değişti mi? Hayır, 59 hesap başlangıçla aynı.
- Her şey denendi mi? Hayır; reddetme ve hesap açmanın gönderimi yalnızca testli, gerçek telefon denenmedi.

---

## Kayıt 18: Final (Adım 14)

**Tarih:** 2026-12-28'de başladı, sürüyor

**Projenin durumu:** Bütün modüller bitmişti: 32 ekran, 1229 test. Teslime dört gün vardı.

**Neden verildi:** Kalan işler birbirinden çok farklıydı: eksik isterler, bulut görevleri, uçtan uca testler, cila, ek özellikler ve teslim paketi. Plansız yapılırsa zorunlu olanlar sona kalabilirdi.

**Prompt (düzenlenmiş):**

> Teslimden sorumlu proje lideri gibi davran. Bugün yalnızca plan ve prompt yaz, kod yazma. İşleri risk kuralına göre sırala: zorunlu kapanış, uçtan uca testler, erişilebilirlik, son cila, ek özellikler, bağımsız denetim, teslim paketi. Kararları önerinle birlikte sor.

**Sonuç:** İş parçalara bölündü, altı karar (S1 - S6) onaylandı. Arıza kaydı, gerekçesi yazılarak kapsam dışı bırakıldı.

**Parça 1, zorunlu kapanış:**

- Doküman ile kod karşılaştırıldı. Eskimiş satırlar düzeltildi, `testing.md` gerçek test stratejisiyle dolduruldu.
- R02, R27 ve R29 kapandı. Üç kabul kriteri eksik çıktı: AC-15, AC-20, AC-21.
- Ders: Her adımda güncellenen dokümanlar bile eskiyebiliyor. Silinmiş bir ekran üç dokümanda hâlâ duruyordu.

### 18.1 Bulutta hatırlatma üretimi (Parça 2)

**Tarih:** 2026-12-28

**Durum:** Bakım ve garanti hatırlatmaları her sabah 07.00'de üretilecek biçimde yazılmıştı. Ücretsiz sunucu o saatte uyuduğu için bulutta hiç üretilmiyordu.

**Neden verildi:** Bildirim modülünün bir gereksinimi canlıda çalışmıyordu.

**Prompt (düzenlenmiş):**

> Hatırlatmalar sunucu açılınca günde bir kez üretilsin. Önce oluşacak bildirim sayısını yalnızca okuyarak hesapla ve göster. Testleri yaz, onayım olmadan push etme. Sonra CI'ı, deploy'u ve sunucunun sağlığını izle; oluşan sayıyı hesabınla karşılaştır.

**Sonuç:**

- Beklenen 135 bildirim oluştu; altı alıcının her birinde de sayı aynıydı.
- 246 backend testi geçti (5 yeni).
- Ders: Buluta yazan bir değişiklikte sayıyı önceden hesaplamak, sonucu tahminle değil karşılaştırmayla doğrulattı.

**Öz denetim:**

- Beklenenden fazla kayıt oluştu mu? Hayır: 135 bildirim ve 1 denetim satırı.
- Her şey bulutta görüldü mü? Hayır; aynı gün ikinci açılışta üretim olmaması ve silinen hatırlatmanın ertesi gün dönmesi o gün yalnızca testliydi.

### 18.2 Uçtan uca testler ve AC-15 (Parça 3a - 3b)

**Tarih:** 2026-12-28 ve 2026-12-29

**Durum:** Roller emülatörde elle denenmişti ama tekrar çalıştırılabilen bir uçtan uca senaryo yoktu. AC-15 (talepten bakıma tek akış) hiç denenmemişti.

**Neden verildi:** R09, R13 ve R15'in son kanıtı eksikti. Senaryolar canlı veriye yazacağı için yarıda kalma da planlanmalıydı.

**Prompt (düzenlenmiş):**

> Parçayı ikiye böl. Önce emülatörü açmadan senaryoları yaz ve yarıda kalırsa bulutta beklenmeyen kayıt bırakmayacak biçimde tasarla. Sonra yerel sunucuyla prova et; prova geçmeden buluta geçme. Bulutta en fazla bir `MOB-TEST` talep ve bir bakım oluşsun, cihaz sonunda aynı kişide ve Zimmetli kalsın. Giriş 401 alırsa tekrar deneme, dur.

**Sonuç:**

- Üç rolün senaryosu bulutta iki kez, AC-15 bir kez geçti. R09, R13 ve R15 kapandı.
- Yazma bekçisi, plan dışı bir yazma isteğini sunucuya gitmeden durduruyor.
- Provada test robotunun form alanlarına yazamadığı bulundu ve düzeltildi. Uygulama kodu değişmedi.
- Elif'in girişi bulutta 401 aldı. Tekrar denenmedi; senaryolar daha önce kullanılan Deniz ve Kerem hesaplarına geçirildi.
- Ders: Yerelde geçen senaryo bulutta geçmeyebilir; hesapların parolası iki ortamda aynı değildi.
- Ders: Sunucu bir kez yaklaşık 13 dakika uyanmadı. Teslim planına nedenini araştırma ve uyanık tutma maddesi eklendi.

**Öz denetim:**

- Planlanandan fazla kayıt oluştu mu? Hayır: talep #311 (Kapalı) ve bakım #202 (Tamamlandı).
- Cihaz eski haline döndü mü? Evet, `LT-0126` aynı kişide ve Zimmetli.
- Her şey denendi mi? Hayır; senaryolar test klavyesi kullanıyor, telefonun klavyesi bu senaryolarda denenmedi.

### 18.3 Erişilebilirlik ve son cila (Parça 4 - 5)

**Tarih:** 2026-12-29

**Durum:** 1235 test vardı ama ekran okuyucu hiç denenmemişti. Uygulama hâlâ Flutter logosuyla açılıyordu ve biriken bir cila listesi vardı.

**Neden verildi:** NFR-10 ve R08'in kanıtı eksikti; ilk izlenimi bozan küçük kusurlar kalmıştı.

**Prompt (düzenlenmiş):**

> Dokunma alanı, etiket ve kontrastı otomatik denetle; %130 ve %200 yazıda taşma ara. Emülatörde TalkBack ile giriş, ana sayfa, bir liste, bir detay ve bir formu gez; çalışmazsa "denenmedi" yaz. Her sorunu önce testini yazarak düzelt. Sonra cila listesinin tamamını bitir, değişen görüntüleri göster ve dur. Buluta yazma.

**Sonuç:**

- 31 ekran otomatik denetleniyor; altı erişilebilirlik sorunu bulundu ve düzeltildi.
- Kendi ikonumuz ve açılış işaretimiz, role göre avatar rengi ve yatay hizalar tamamlandı. Uzun dosyalar bölündü.
- 1710 test. Cila, 106 golden görüntüden 6'sını değiştirdi.
- Ders: Otomatik denetim, satırların "düğme" diye okunmadığını kaçırdı; TalkBack buldu. Kural teste eklenince aynı sorun 15 sahnede çıktı.
- Ders: Kontrast testleri Mac'te geçti, CI'da kaldı; Linux yazının kenarını farklı çiziyor. Bu testler artık yalnızca Mac'te çalışıyor.

**Öz denetim:**

- Davranış testleri değişti mi? Hayır; yalnızca bir testteki dosya adı istisnası taşındı.
- Buluta yazıldı mı? Kayıt değiştirilmedi. Yanlış yazılan bir adresle bir başarısız, ardından bir başarılı giriş kaydı oluştu.
- Her şey denendi mi? Hayır; TalkBack beş ekranda denendi, gerçek telefon denenmedi. Mesaj şeridindeki bir kusur (C7) tekrar oluşturulamadı.

### 18.4 Çevrimdışı okuma (Parça 7)

**Tarih:** 2026-12-29

**Durum:** İnternet yokken listeler hata ekranına dönüyordu. AC-20 eksikti. Plandan önde olunduğu için parça bir gün öne alındı.

**Neden verildi:** Depoda veya zayıf bağlantıda son görülen listeye bakabilmek için. Asıl risk, saklanan verinin yanlış kişiye görünmesiydi.

**Prompt (düzenlenmiş):**

> Son görülen beş listeyi telefonda sakla; internet yokken son güncelleme zamanıyla göster, yazma işlemlerini kapat. Oturum doğrulanmadan gösterme; çıkışta ve kullanıcı değişince sil. Parola, token ve maliyet gibi hassas alanlar yetkisiz kullanıcıya görünmesin. Önce testleri yaz, sonra kodu. Emülatör açma, buluta yazma.

Sonuç görülünce eklenen istek:

> Çevrimdışıyken aranan alanların ipucu yanıltıcı olmasın: ya ipucu değişsin ya arama kapansın. Hangisi daha tutarlıysa onu yap.

**Sonuç:**

- Beş liste çevrimdışı okunuyor; kopya kullanıcıya ve role bağlı, hassas alanlar hiç yazılmıyor.
- 1799 test (89 yeni). Release APK, arama değişikliğinden önce derlendi.
- İlk çözüm listeyi her dönüşte yeniden yüklüyordu. Var olan altı test bunun eski bir kararı bozduğunu gösterdi; testler değil, tasarım değiştirildi.
- Arama ve filtreler çevrimdışıyken kapatıldı, çünkü 20 satırlık kopyada "bulunamadı" demek yanlış olabilirdi.
- QR simgesi de çevrimdışıyken kapalı görünüyor ve dokununca nedenini söylüyor; toplam 1800 test oldu, release APK son haliyle yeniden derlendi.
- Ders: Eski testler yalnızca hatayı değil, unutulan kararları da yakalıyor.
- Ders: Bütün testler geçtiği hâlde yanıltıcı ipucunu kullanıcının sorusu ortaya çıkardı.

**Öz denetim:**

- Başka kullanıcının verisi görünebilir mi? Testlere göre hayır: çıkış, 401, 403, rol ve kullanıcı değişimi ayrı ayrı denendi.
- Var olan bir testin beklentisi değişti mi? Evet, bir tane; ağ hatasından sonra bildirim menüsü artık kapanıyor. Gerekçesi `final-release.md`'de.
- Her şey denendi mi? Hayır; emülatör denemesi 31 Aralık'ta, AC-20 o zamana kadar yalnızca testli.

### 18.5 Bağımsız denetim (Parça 6)

**Tarih:** 2026-12-30 (denetim), 2026-12-31 (kapanış)

**Durum:** Modüller ve testler bitmişti, ama projeyi yalnızca onu yazan oturum kontrol etmişti.

**Neden verildi:** Kendi işini denetleyen, kendi varsayımlarını göremez. Hocanın gözüyle bakan ayrı bir oturum istendi.

**Prompt (düzenlenmiş):**

> Projeyi ilk kez gören bir denetçi gibi incele. Beklentileri duyurudan çıkar, her birini dosya kanıtıyla değerlendir, kod değiştirme. Raporu yaz.

Rapor gelince verilen istek:

> Bulguları şu kararlarla kapat. Buluta eklemeden önce ne ekleyeceğini göster. Token için önce testi yaz. Yetişmeyecek işi önceden söyle.

**Sonuç:**

- Kritik bulgu çıkmadı; 7 önemli, 4 küçük bulgu ve 2 öneri vardı. 8'i kapandı, 4'ü teslim paketine kaldı, 1 öneri yapılmadı.
- Parola değişince eski oturumlar artık kapanıyor. Form taslağı kapsam dışı bırakıldı.
- Çevrimdışı okuma emülatörde release sürümüyle denendi. 1805 mobil, 252 backend testi.
- Ders: 1800 test geçerken README'deki komut uygulamayı açmıyordu. Testler, projeyi ilk kez açan kişinin yolunu denemez.
- Ders: `/api/health` 200 dönerken eski sürüm çalışıyordu. Deploy, yeni davranış görülerek doğrulanır.

**Öz denetim:**

- Planlanandan fazla kayıt oluştu mu? Hayır; üç demo çalışan ve giriş kayıtları.
- Var olan testlerin beklentisi değişti mi? Evet; parola ucu 204 yerine 200 ve yeni token döner, eski token 401 alır.
- Her şey denendi mi? Hayır; parolanın bulutta değişmesi, demo çalışanlarla kayıt ve diğer iki rolle çevrimdışı okuma denenmedi.

### 18.7 Üç rol videosu: plan ve Video 3 (Parça 9)

**Tarih:** 2027-01-01

**Durum:** İmzalı APK, README ve Release hazırdı; kod dondurulmuştu. Uygulamanın çalıştığını emülatör kurmadan gösterecek bir kanıt yoktu. 18.6, Parça 9 - 11'in kapanışı için ayrılmıştır.

**Neden verildi:** Üç rolün farkı ve yetki sınırları izlenerek anlaşılsın; internet veya emülatör sorununda da gösterilebilsin. Risk iki taneydi: parolanın görünmesi ve canlı veriye gereksiz kayıt düşmesi.

**Prompt (düzenlenmiş):**

> Üç ayrı video olacak; bugün yalnızca Video 3'ü (Çalışan) çek, sonra dur. Önce planı yaz: amaç, hesap, aşamalar, gereksinim numaraları, yöntem, güvenlik. Videonun üstünde hangi aşamada ne yapıldığını ve nedenini söyleyen bir bant olsun, uygulamayı kapatmasın.
> Çekim betikle yapılsın; aşamalar ve cümleler ayrı dosyada dursun ki diğer iki videoda da kullanılsın. Parola görünmesin. Buluta kayıt yazma: form gönderme, onay verme, yorum ekleme. Verisi olmayan aşamayı uydurma, atla ve yaz. Bitince her aşamadan kare çıkarıp kendin kontrol et, raporla ve onay bekle.

**Sonuç:** `docs/videos/video-plani.md`, `tool/record_video.py` (5 test) ve `tool/videos/video3.json` yazıldı; Video 3 çekildi: 11 dk 22 sn, 1920x1080, H.264, 11,6 MB. Kullanıcı bu videoyu beğenmedi (yavaş, boş, kalabalık); biçim değişti, güncel durum video planının 8. bölümündedir.
- Atlanan: "Teslim aldım" penceresi, çünkü Kerem'in onay bekleyen zimmeti yok; bantta ve kapanış kartında yazar.
- Çekimden sonra veri aynıydı: 3 talep, 4 zimmet, 2 okunmamış bildirim. Giriş ve çıkışlar denetim kaydına satır ekledi.
- Denetimde iki kusur bulundu ve kurguda düzeltildi: "uyarı kalkar" cümlesi ekranla uyuşmuyordu (uyarı, form yeniden gönderilene kadar durur); büyütülen bölüm gereksinim listesinin üstüne biniyordu.
- Ders: cümle önceden yazılınca ekranda olanla karşılaştırılmalı; yalnızca aşama başına bir kare yetmedi, her adımın karesine bakıldı.

### 18.8 Görsel güzelleştirme ve dikey video (Parça 9)

**Tarih:** 2027-01-01

**Durum:** Uygulama çalışıyor ve testleri yeşildi, ama ekranlar düz duruyordu. Video 3'ün yeni biçimi yataydı; telefon ekranının iki yanı boş kalıyordu. Uygulama kodu dondurulmuştu; dondurma yalnızca görünüm için açıldı.

**Neden verildi:** Teslimden ve videodan önce uygulama daha canlı görünsün, ama iki gün kala davranış bozulmasın. Video telefonda izlenir gibi dikey olsun.

**Prompt (düzenlenmiş):**

> İki iş var, arada dur ve onayımı bekle. Önce uygulamada küçük görsel güzelleştirmeler: kartlarda hafif gölge, hafif tonlu zemin, indigo degrade, dengeli liste satırları, renkli etiketler, boş durumda büyük modül ikonu, yumuşak geçişler. Ekran, gezinme, yerleşim, paket ve iş mantığı değişmesin;
> değişiklik tema ve ortak bileşenlerde olsun ki bütün ekranlara tek yerden yansısın. Önce doküman ve prompt, sonra kod. Bütün testler, golden ve kontrast testleri geçsin, koyu tema da düzgün olsun. Önce/sonra görüntülerini koy.
> Onayımdan sonra Video 3'ü dikey (1080x1920) çek: uygulamanın hiçbir yeri kesilmesin, üstte ince bir açıklama şeridi olsun, dokuz aşama 3 - 4 dakikada bitsin. Buluta kayıt yazılmasın, parola ve telefon numarası görünmesin.

**Sonuç:** Ortak bileşenler ve tema değişti, ekran dosyaları değişmedi. 1811 mobil testin hepsi geçti (110 golden yenilendi ve farklarına bakıldı, 82 kontrast ve erişilebilirlik denetimi dahil). İmzalı release APK emülatörde Çalışan rolüyle açıldı, altı ekranın önce/sonra görüntüsü alındı. Testler iki şeyi yakaladı: durum etiketine eklenen ince çerçeve kontrast denetimini bozdu ve geri alındı; yeni satır yüksekliğinde, satırın bir kısmı ekran dışındayken tema değişince Flutter hata verdi, satırdaki `MergeSemantics` kaldırılarak çözüldü. Bildirim testindeki satır arası çizgi beklentisi yeni görünüme göre güncellendi, silme testi satıra önce kaydırır. **İkinci tur:** ana sayfa ve Cihazlarım neredeyse aynı kaldığı için sayı kartları modül rengine çalan zemin, 36'lık sayı ve dolgulu ikon aldı; hızlı işlemler ve cihaz satırı aynı dile geçti, cihaz detayının degradesi belirginleşti, talep satırındaki süre ayrı satıra alındı ve artık kesilmiyor. 28 golden yenilendi, 1811 mobil test geçti.

**İkinci tur prompt'u (düzenlenmiş):**

> Boş durum ve liste kartları iyi, ama ana sayfa ve Cihazlarım neredeyse değişmemiş, Taleplerim'de de metin kesiliyor. Sayı kartlarına modül renginde hafif zemin, büyük kalın sayı ve dolgulu ikon ver; hızlı işlemler aynı dilde olsun.
> Cihaz ikonu büyüsün, model adı kalınlaşsın, detay başlığı degrade kart olsun. Süre metni kesilmesin. Aynı denetimleri yap, sonra durmadan dikey videoya geç.

**Video sonucu:** `docs/videos/video-plani.md` bölüm 8.

### 18.9 Video 1 ve Video 2 (Parça 9)

**Tarih:** 2027-01-01

**Durum:** Video 3 (Çalışan) telefonun kendi ekran kaydı biçimiyle çekilmiş ve onaylanmıştı. Yönetici ve BT personelinin videoları yoktu. Bu iki rolün ekranlarında canlı veriyi değiştiren çok sayıda düğme vardır.

**Neden verildi:** Üç rol aynı biçimde gösterilsin, ama çekim sırasında canlı kayıtlar değişmesin ve bitmiş videolar kolay bulunan tek bir klasörde dursun.

**Prompt (düzenlenmiş):**

> Video 3 onaylandı, olduğu gibi kalsın. Video 1 ve 2 birebir aynı biçimde olsun; `tool/videos/ayarlar.json`'daki ayarları değiştirme. Aşamaları `docs/prompts/roles/admin.md` ve `it-staff.md`'den çıkar; her video 3 - 4 dakika sürsün ve sonunda yetki sınırları aşaması olsun.
> Yazı kutusu başlığın, form alanının veya klavyenin üstüne binmesin; her adımda ekranın boş bölgesine yerleştir.
> Bulutta yeni kayıt yok: atama, durum değişikliği, iade, devir, rol değişikliği, silme ve form gönderme yapılmaz. Onay penceresini göster, Vazgeç'e bas, kutuda "Canlı veri değişmesin diye onaylanmadı" yaz. Telefon numaraları kapalı olsun; parola kuralları aynı.
> Bitmiş videolar repo klasöründeki `videolar/` altında dursun ve git'e girmesin; ham parçalar `~/itops-videos/`'da kalsın. Dokümanlardaki yolları güncelle, commit'le, push'la, CI'ı izle; sonra yolları, süreleri ve aşama zamanlarını yazıp dur.

**Sonuç:** Video 1 on aşamada 3 dk 11 sn, Video 2 dokuz aşamada 3 dk 2 sn sürüyor. Betik, onay penceresi açıkken "Vazgeç"ten başka düğmeye basmayı reddeder; onay sormadan kaydeden işlemler ("İşleme al" gibi) hiç gösterilmedi. Çekimden önceki ve sonraki canlı kayıtlar karşılaştırıldı, aynı çıktı. İlk kurgular 3 dakikanın altında kaldı, formlar ve filtreler eklenip ilgili aşamalar yeniden çekildi. Kare denetiminde kutunun bazı form alanlarına ve onay pencerelerine bindiği görüldü; yerleşim kuralı düzeltildi, uzun cümleler kısaltıldı. Yoğun sayfalarda kutu kısa süre bir kart başlığına veya ikincil yazıya değebiliyor. Ayrıntı: `docs/videos/video-plani.md` bölüm 8.

### 18.10 Sürüm 1.0.1 ve tanıtım videoları (Parça 9)

**Tarih:** 2027-01-01

**Durum:** Üç video onaylanmıştı. Release'teki APK, README görüntüleri ve QR kodu 1.0.0 sürümündendi; görsel güzelleştirmeler indirilen uygulamada yoktu.

**Neden verildi:** Hocanın indireceği uygulama, README'de gördüğü ekranlar ve videolar aynı görünümde olsun; gösterimde hangi rolün canlı, hangisinin videodan gösterileceği belli olsun.

**Prompt (düzenlenmiş):**

> Üç video onaylandı, yayını güncelle. Sürümü 1.0.1 yap, APK'ları mevcut imza anahtarıyla derle ve v1.0.1 Release'ini oluştur; notlarda yalnızca görsel iyileştirmeler ve videolar olduğunu, işlevin değişmediğini yaz. v1.0.0 silinmesin. Üç videoyu Release'e ekle, repoya koyma.
> README görüntülerini yeni görünümle yenile; veriler gerçekçi olsun, telefon numarası görünmesin. "Tanıtım videoları" bölümüne bağlantıları ve aşama zamanlarını yaz. Gösterim planını ekle: yönetici canlı (ekleme, güncelleme, silme dahil), diğer iki rol videodan, yönetici videosu yedek.
> QR kodunun son sürüme gittiğini doğrula. Bağlantıları betikle denetle, CI'ı izle, APK'nın ve videoların giriş yapmadan indirilebildiğini doğrula.

**Sonuç:** `v1.0.1` yayımlandı: üç imzalı APK, özet dosyası ve üç video. Yedi dosya giriş yapılmadan indirildi; APK özetleri tuttu, videolar yereldekilerle aynı çıktı. arm64 APK emülatörde 1.0.0'ın üstüne kuruldu ve çalışan hesabıyla denendi; 1811 mobil test geçti. Eski QR kodu doğrudan 1.0.0 sayfasına gidiyordu, `releases/latest` bağlantısıyla değiştirildi; sonraki sürümde yenilenmesi gerekmez. Sürüm numarası uygulamada ayrı bir sabitte de durduğu için `pubspec.yaml` ile birlikte değişti; ikisini karşılaştıran test zaten vardı. Yönetici ve BT personeli görüntüleri yeniden giriş yapılmadan, videoların ham kayıtlarından alındı. Canlı gösterim akışı yazıldı ama baştan sona prova edilmedi, çünkü her prova bulutta silinemeyen bir talep bırakır.

### 18.11 Örnek hesapların parolası (Parça 10)

**Tarih:** 2027-01-01

**Durum:** 61 örnek hesap geliştirme boyunca kullanılan kısa bir parolayı veya yaygın bir örnek özeti taşıyordu. Videolar ve Release tamamdı; parola artık hiçbir çekimi bozmadan değişebilirdi.

**Neden verildi:** Teslimde yalnızca hocanın bileceği güçlü bir parola olsun; değişim yarıda kalamasın, geri alınabilsin ve parola hiçbir çıktıda görünmesin.

**Prompt (düzenlenmiş):**

> 61 hesabın parolasını tek işlemde değiştir. Önce planı yaz: neden, nasıl, nasıl doğrulanacak, geri dönüş yolu. Yeni parolayı ben terminalde gizli gireceğim; ekrana, log'a, komut satırına, commit'e veya rapora girmesin.
> Backend'de yönetici sıfırlama ucu varsa onu kullan, yoksa tek transaction: her hesaba backend'in maliyetiyle ayrı tuzlu BCrypt özeti. Hesapları numarayla seç, listeyi önce bana göster. Eski özetleri repo dışına yedekle. Kilitli hesap kalmasın, zorunlu değişim bayrağına dokunma. Denetim kaydına gerçek bir kişi adına satır ekleme; "Sistem" adına tek satır olabilir.
> Önceden alınan token'ların 401 aldığını, yeni parolayla girişi ve rolleri, eski parolanın reddini (hesap başına bir deneme) ve rastgele beş hesabı doğrula. Entegrasyon testini salt okuma kipinde çalıştır, repoda eski parolayı ara. Raporda parola olmasın.

**Nasıl yapılacak:** `docs/prompts/release/final-release.md` Parça 10. Araç önce geçici bir yerel veritabanında, geri dönüşüyle birlikte prova edildi.

**Sonuç:** 61 hesabın parolası bulutta tek işlemde değişti. Değişimden önce alınan üç token 401 aldı. Ahmet, Deniz ve Kerem'de eski parola bir kez denendi ve reddedildi, yeni parola doğru rolle girdi; rastgele beş hesap daha girdi. Rol, durum ve zorunlu değişim bayrağı aynı kaldı, sayacı dolu hesap kalmadı (önceden iki hesapta birer hatalı deneme vardı). Denetim kaydına "Sistem" adına tek satır eklendi (#308). Salt okuma entegrasyon testi emülatörde üç rolle geçti, canlı kayıt sayıları değişmedi. Eski ve yeni parola repoda, git geçmişinde ve Release metinlerinde yok.

### 18.6 Kapanış ve proje özeti (Parça 11)

Numara en başta kapanış için ayrılmıştı; bu yüzden 18.11'den sonra gelir.

**Tarih:** 2027-01-01

**Durum:** Uygulama, üç video, `v1.0.1` Release'i ve yeni parolalar tamamdı. Kontrol listesinde yedi ister hâlâ "kısmen" görünüyordu ve sunucuyu uyanık tutan GitHub işi güvenilir çalışmıyordu.

**Neden verildi:** Teslimden önce her isterin kanıtla kapandığını görmek, dokümanları son duruma getirmek ve gösterim gününü planlamak için.

**Prompt (düzenlenmiş):**

> Parça 11'e başla: kapanış ve teslim. Dış izleme servisini (cron-job.org) kurdum; dokümanlara işle, GitHub işinin güvenilir çalışmadığını dürüstçe yaz, onu yedek olarak bırak. Yönetici canlı gösterilecek: bulutta iz bırakmaması için oluşturulup düzenlenip silinebilen bir kayıt türü seç, koddan doğrula; yoksa prova yapma, seçenekleri yaz. Backend'in çalışanı reddettiği bir örnek ekle.
> Duyurunun her maddesini `docs/07` ile karşılaştır, açık kalanı kanıtla kapat veya nedenini yaz. Bütün testleri çalıştır. Repoda ve git geçmişinde gizli bilgi tara. Release dosyaları girişsiz insin. Kapanış özetini yaz, commit'le, CI'ı izle, sonra dur.

**Nasıl yapıldı:** Her kontrol bir komut veya betikle yapıldı; sonuçlar `docs/prompts/release/final-release.md` Parça 11'dedir.

**Sonuç:**

- Yedi ister (R01, R18, R21 - R24, R33) kanıtla kapandı; zorunlu isterlerin hepsi ✅. Açık kalan tek satır, zorunlu olmayan iOS'tur (R34).
- Gizli bilgi taraması temiz, Release'in yedi dosyası girişsiz iniyor, QR son sürüme gidiyor.
- **Beklenenden farklı çıkan iki şey:** oluşturma, düzenleme ve silmenin üçünü de destekleyen tek bir kayıt türü yokmuş; canlı prova yapılmadı, seçenekler yazıldı. Uyanık tutma isteği veritabanına gitmiyor, ama sunucu uyanık kaldığı için Neon da uyanık kalıyor; kota hesabı düzeltildi.

**Projenin özeti (2026-12-06 - 2027-01-01)**

| Ne? | Sayı |
|---|---|
| Yol haritası adımı | 18 (0 - 14; 4, 8 ve 14 alt adımlı), hepsi tamam |
| Commit | 222 (bu kapanış commit'inden önce), 11 ayrı günde |
| Gereksinim | 76 FR; 73'ü kapsamda, 3'ü gerekçesiyle kapsam dışı |
| Ekran | 32 |
| Tablo | 22 tablo, 45 yabancı anahtar |
| Test | 1811 mobil (110 golden), 252 backend, 36 betik |
| Modül dokümanı | 13, her birinde 11 başlık |
| Prompt | 91 prompt dosyası, kayıt defterinde 58 satır, günlükte 18 kayıt |
| Yayın | `v1.0.0`, `v1.0.1`; üç rol videosu |

**Öğrenilen:** en çok zaman kazandıran şey, kod yazmadan önce kuralın dokümanda net olmasıydı. En çok hatayı ise "çalışıyor" yazmadan önce bulutta ve emülatörde denemek yakaladı.

### 18.12 Yeni plan: zip teslimi ve on günlük gösterim (Parça 11)

**Tarih:** 2027-01-01

**Durum:** Kapanış bitmişti, ama plan değişti: proje 3 Ocak'ta zip olarak gönderilecek, hoca 3 - 13 Ocak arasında haber vermeden gösterim isteyebilecek. Sunucu sürekli açık kalınca Neon kotasının 90 / 100'e dayandığı bir önceki kayıtta ortaya çıkmıştı.

**Neden verildi:** Sistem tek bir gün değil on gün boyunca her an gösterilebilir olsun; kota gösterim sırasında bitmesin.

**Prompt (düzenlenmiş):**

> Bütün sistemi yeni plana göre ayarla. Kod değiştirmeden, yalnızca Render ortam değişkenleriyle sunucu uyanıkken Neon'un uyuyabilmesi mümkün mü araştır; belgelerden ve yapılandırmadan doğrula. Ayarı sen değiştirme, güvenliyse adımlarını bana yaz; değilse saat aralığını hesapla.
> Canlı akışı bulutta bir kez prova et, kayıt sayılarını karşılaştır. 15 dakikalık bir hazırlık listesi ve tek komutluk bir durum betiği yaz. Prompt dosyalarındaki bozuk metinleri üreten betiği düzelt ve test ekle. Temiz klondan README'yi harfiyen izle. Teslim zip'ini son commit'ten hazırla ve içini betikle denetle.

**Nasıl yapıldı:** Havuz ayarı önce yerelde geçici bir veritabanıyla ölçüldü; prova yalnızca izin verilen düğmelere basan bir betikle yapıldı.

**Sonuç:**

- İki değişkenle havuz, sunucu uyanık kalırken bağlantıyı bırakıyor (yerelde 143 saniye). Beklenen kullanım 90'dan yaklaşık 20 CU-saate iniyor. Proje sahibi değişkenleri ekledikten sonra bulutta da doğrulandı: Neon uyudu, ilk istekte 1,7 saniyede uyandı.
- Prova geçti, kayıt sayıları değişmedi. Bir beklenti yanlış çıktı: departman listesi açıklamayı göstermiyormuş, yalnızca formda görünüyor; gösterim adımı düzeltildi.
- Bozuk metinlerin nedeni, çıkarma betiğinin `${...}` içindeki tırnağı metnin sonu sanmasıydı. Yeni betik iç içe tırnakları okur; CI eski veya bozuk satırı yakalar.
- README'de klonlama, test ve debug APK adımları eksikti, eklendi.

**Öğrenilen:** "veritabanına gitmeyen istek" ile "veritabanını uyandırmayan sistem" aynı şey değil; kotayı istek değil, açık kalan bağlantı tüketiyordu.
