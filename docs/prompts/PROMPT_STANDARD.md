# Prompt Standardı

> Modül prompt'larının ortak kalıbı. Adım 8'den itibaren `docs/prompts/` altındaki her modül prompt'u buna uyar.

**Durum:** Onaylandı · **Tarih:** 2026-12-25 · **İlgili isterler:** R21, R22, R24, R31, R32

## 1. Neden var?

Hoca prompt'ların rastgele komutlar değil, belgeye dayanan ve izlenebilir gereksinimler olmasını istiyor. İlk dört prompt
dosyamız ayrıntılıydı ama her biri biraz farklı yazıldı ve hiçbirinde öz denetim listesi yoktu (bkz. bölüm 6).

**Nasıl kullanılır?**

1. Modül dokümanı (`docs/modules/`) yazılır ve onaylanır. Modülün **ne** yaptığı oradadır.
2. Ekteki şablon kopyalanır ve doldurulur. Prompt, işin **nasıl** yürütüleceğini söyler; modül dokümanını tekrar etmez,
   ilgili bölümüne gönderme yapar.
3. Prompt onaylanır, sonra kod yazılır. Onaydan sonra 1-9. bölümler değiştirilmez; fark çıkarsa 10. bölüme yazılır.
4. Uymayan bölüm silinmez, altına "Uygulanmadı: {gerekçe}" yazılır.

## 2. Duyurudaki dayanak

`docs/00-hoca-duyurusu.md` içindeki prompt'la ilgili maddeler. Alıntılar birebirdir; sağdaki sütun, maddeyi karşılayan
bölümü gösterir (B1-B10: bölüm 3, Kural 1-8: bölüm 4).

| No | Duyuru bölümü | Alıntı | Standartta karşılığı |
|---|---|---|---|
| D01 | Giriş | "yapay zekâya verilen rastgele komutlarla yürütmek yerine, önceden tanımlanmış, dokümante edilmiş ve belirli standartlara bağlanmış gereksinimler üzerinden yönetmektir" | Standardın kendisi, B2 |
| D02 | Giriş | "oluşturulan bu dokümanlar yapay zekâya verilecek prompt'ların temelini oluşturacaktır" | B3, Kural 2 |
| D03 | 3 | "gereksinimlerin unutulması, mimari tutarsızlıklar, farklı modüllerin birbiriyle uyumsuz çalışması ve beklenmeyen kod değişiklikleri" | B1, B4, B9 |
| D04 | 3 | "komutların belirli bir dokümantasyon ve gereksinim yönetimi sürecine dayanması" | B2, B3 |
| D05 | 3 | "yapay zekâya verilecek prompt'ları içeren, düzenli ve sürdürülebilir bir dokümantasyon yapısı" | Ek: şablon |
| D06 | 3 | "yalnızca "Bana bir login ekranı oluştur" gibi basit komutlardan oluşması beklenmemektedir" | B2, B6, Kural 1 |
| D07 | 3 | "Her modül veya özellik için mümkün olduğunca detaylı gereksinimler tanımlanmalıdır." | B3, B5 |
| D08 | 3 | "Beklenen test senaryoları" | B7 |
| D09 | 3 | "Yapay zekâya hangi aşamada, hangi komutların verildiğinin kayıt altına alınması." | B1, B10 |
| D10 | 3 | "Farklı modüllerin aynı mimari ve kodlama standartlarına göre geliştirilmesinin sağlanması." | B3, B4 |
| D11 | 3 | "Aynı dokümanlar kullanılarak benzer geliştirme çıktılarının elde edilebilmesi." | B6, Ek: şablon |
| D12 | 3 | "Yapay zekânın belirsiz yorumlar yapmasını azaltarak daha öngörülebilir ve kontrollü çıktılar üretmesinin sağlanması." | B4, B6, Kural 1, 2 |
| D13 | 3 | "mevcut mimarinin ve gereksinimlerin korunabilmesi" | B4, B9 |
| D14 | 3 | "Gereksinimlerden prompt'lara, prompt'lardan kodlara ve testlere kadar geliştirme sürecinin takip edilebilmesi." | B2, B7, B10, Kural 7 |
| D15 | 3 | "PDD, yapay zekânın her zaman aynı veya hatasız kodu üreteceği anlamına gelmez." | B8, B9 |
| D16 | 3 | "Amacımız belirsizliği azaltmak, çıktıları kontrol edilebilir hâle getirmek" | B5, B8, Kural 4 |
| D17 | 4 | "Modül ve özellik bazında AI prompt dokümanlarının oluşturulması." | Kural 3 |
| D18 | 4 | "Hazırlanan dokümanlar referans alınarak Flutter uygulamasının geliştirilmesi." | B3 |
| D19 | 5 | "Yapay zekâya verilen prompt'ların takip edilebildiği düzenli bir doküman yapısı" | B10, Ek: şablon |
| D20 | 6 | "Yapay zekâ çıktılarının doğrulanması ve yönetilmesi" | B7, B8, Kural 8 |
| D21 | 7 | "Önce gereksinimler netleştirilmeli, sonra kod üretimine geçilmelidir." | B5, Kural 4 |
| D22 | 7 | "Her modülün prompt dokümanı ilgili modülün kapsamını açıkça tanımlamalıdır." | B2, B4, Kural 3 |
| D23 | 7 | "Yapay zekâ tarafından üretilen kodlar mutlaka incelenmeli ve test edilmelidir." | B7, B8, Kural 8 |
| D24 | 7 | "Mevcut mimariyi etkileyen değişikliklerde ilgili dokümanlar güncellenmelidir." | B8, B10 |
| D25 | 7 | "Prompt dokümanları ile uygulamanın gerçek durumu arasında tutarlılık korunmalıdır." | B10, Kural 6 |
| D26 | 7 | "Proje boyunca kullanılan prompt'lar ve bunların geliştirme sürecindeki etkileri takip edilebilir olmalıdır." | B10 |

Duyurunun 3. bölümünde sayılan 11 başlık (amaç, veri modelleri, tablolar, ekranlar, iş kuralları, API, yetki, hata yönetimi,
modül ilişkileri, testler, kod standartları) modül dokümanlarındadır. Prompt onları B3'te girdi olarak alır.

## 3. Bölümler

Sıra değişmez. İyi örneklerin kaynağı yanında yazar. Kötü örnekler aynı işin kötü yazılmış halidir; kaynağı yazmayanlar
kullanılmadı, karşılaştırma için yazıldı.

### B1. Rol ve bağlam

- **Amaç:** Yapay zekâya hangi rolde çalıştığını ve projenin o an nerede olduğunu söylemek.
- **Dayanak:** D03, D09
- **İçerik:** rol, biten adım, hazır olan kod, henüz olmayanlar.
- **İyi:** "Flutter geliştiricisi olarak çalışıyorsun. Adım 7 bitti: giriş, role göre menü ve ana sayfa çalışıyor, 202 test
  geçiyor. `/assets` şu an `ComingSoonScreen` gösteriyor." (Adım 8 için yazıldı)
- **Kötü:** "continue" (Kayıt 4'ün asıl mesajı). İşe yaradı, çünkü görev `docs/07`'de yazılıydı; prompt tek başına okununca
  ne istendiği anlaşılmıyor.

### B2. Amaç

- **Amaç:** İşin bitince ne kazandıracağını ve hangi gereksinimleri karşıladığını tek paragrafta söylemek.
- **Dayanak:** D01, D04, D06, D14, D22
- **İçerik:** bir veya iki cümle amaç; FR, AC ve R numaraları. Karşılığı olmayan tür için "yok" yazılır.
- **İyi:** "Her rolün yalnızca kendi menüsünü ve sayılarını görmesi, yetkisiz sayfaya gidememesi için." ve FR-09 - FR-12, FR-42
  (Kayıt 9)
- **Kötü:** "Menüyü yap." Hangi rolün ne göreceği ve hangi gereksinimin kapanacağı belli değil.

### B3. Girdiler

- **Amaç:** Cevabın dayanacağı kaynakları dosya adıyla vermek, böylece tahmine yer bırakmamak.
- **Dayanak:** D02, D04, D07, D10, D18
- **İçerik:** tablo: doküman, kullanılacak bölüm. Backend dosyaları **adıyla** yazılır.
- **İyi:** "Backend'in `ErrorResponse`, `HealthResponse` ve `SecurityConfig` sınıflarındaki alan adlarını ve mesajları kaynak
  koddan doğrula; tahmin etme." (`api-client.md`)
- **Kötü:** "Backend'e bak." Hangi sınıfa bakılacağı yazmıyor.

### B4. Kısıtlar

- **Amaç:** Yapılmayacakları açıkça yazarak kapsamın büyümesini ve beklenmeyen kod değişikliklerini önlemek.
- **Dayanak:** D03, D10, D12, D13, D22
- **İçerik:** kapsam dışı işler, dokunulmayacak dosyalar, eklenmeyecek paketler, sahte veri yasağı.
- **İyi:** "`flutter_localizations` dışında paket eklenmez. Backend değiştirilmez." (`navigation-and-roles.md`)
- **Kötü:** "Gereksiz şey ekleme." Neyin gereksiz olduğuna yapay zekâ karar verir.

### B5. Adımlar ve onay noktaları

- **Amaç:** İşi kontrol edilebilir parçalara bölmek ve nerede durulup sorulacağını belirtmek.
- **Dayanak:** D07, D16, D21
- **İçerik:** numaralı parçalar; her parçanın testi ve commit'i; **DUR** ile işaretli onay noktaları; çelişkide yapılacak.
- **İyi:** "İlk Gradle derlemesinden önce ve sonra boş disk alanını söyle; 3 GB'ın altına düşerse dur ve bana sor." (Kayıt 6)
- **Kötü:** "Bütün cihaz modülünü yaz, bitince haber ver." Hata ilk parçadaysa hepsi yeniden yazılır.

### B6. Beklenen çıktı biçimi

- **Amaç:** Teslim edilecek dosyaları ve cevabın biçimini önceden sabitlemek.
- **Dayanak:** D06, D11, D12
- **İçerik:** tablo: parça, dosya yolları. Sohbette ne gösterileceği (fark, özet, ekran görüntüsü).
- **İyi:** "`lib/models/user.dart`, `lib/models/enums.dart`, `lib/repositories/auth_repository.dart`,
  `lib/services/api_client.dart`" (`authentication.md`, Parça 1)
- **Kötü:** "Gerekli dosyaları oluştur." Dosya adları ve katmanlar her seferinde farklı çıkar.

### B7. Kabul kriterleri ve test planı

- **Amaç:** İşin bittiğinin nasıl ölçüleceğini koddan önce yazmak.
- **Dayanak:** D08, D14, D20, D23
- **İçerik:** kabul kriterleri; otomatik testler; emülatör senaryoları; çalıştırılacak komutlar. Modül dokümanındaki test
  numaralarına gönderme yeterlidir.
- **İyi:** "Üç rolün menüsü yetki tablosuyla birebir karşılaştırılır; beklenen listeler testte elle yazılır, koddan
  üretilmez." (`navigation-and-roles.md`)
- **Kötü:** "Test de yaz." Neyin deneneceği belli değil; kodu tekrarlayan, hatayı yakalamayan test çıkabilir.

### B8. Öz denetim listesi

- **Amaç:** Yapay zekânın işi teslim etmeden önce kendi çıktısını kontrol etmesini sağlamak.
- **Dayanak:** D15, D16, D20, D23, D24
- **İçerik:** evet / hayır ile cevaplanan maddeler. Cevaplar kanıtıyla (komut çıktısı, dosya, satır) yazılır; "hayır" gizlenmez.
- **İyi:** "Düzenleme isteği `purchaseId` değerini geri gönderiyor mu? Hangi test bunu deniyor?" (Adım 8 için yazıldı;
  `modules/assets.md` iş kuralı 6)
- **Kötü:** "Her şeyi kontrol et." Neyin kontrol edildiği görülmez, cevap her zaman "evet" olur.

### B9. Bilinen riskler

- **Amaç:** Yanlış gitme ihtimali yüksek noktaları ve önlemini önceden söylemek.
- **Dayanak:** D03, D13, D15
- **İçerik:** tablo: risk, etkisi, önlemi. Önceki adımların dersleri de buraya taşınır.
- **İyi:** "`screenSizeInch` istekte sayı, cevapta metin olarak gelir. Model ikisini de okur, testi vardır." (Adım 8 için yazıldı;
  `modules/assets.md`)
- **Kötü:** "Dikkatli ol." Neye dikkat edileceği yazmıyor.

### B10. Sonuç ve sapmalar

- **Amaç:** Prompt'tan ne çıktığını, nerede farklı davranıldığını ve neyin denenmediğini kaydetmek.
- **Dayanak:** D09, D14, D19, D24, D25, D26
- **İçerik:** iş bitince doldurulur: tarih, commit'ler, test sayısı, sapmalar (ne değişti, neden), bulunan hatalar,
  denenmeyenler, güncellenen dokümanlar.
- **İyi:** "Ekran testlerinde sahte rapor deposu yerine sahte HTTP cevabı kullanıldı; böylece gerçek repository kodu da testten
  geçiyor." (`navigation-and-roles.md`)
- **Kötü:** "Hepsi çalışıyor." Neyin, nerede, ne zaman denendiği yazmıyor.

## 4. Yazım kuralları

| No | Kural | Yanlış | Doğru | Dayanak |
|---|---|---|---|---|
| 1 | **Ölçülebilir yaz.** Sonucu evet / hayır ile kontrol edilebilen kriter ver. | "Liste doğru çalışsın" | "Filtre değişince ilk sayfa (`page=0`) istenir" | D06, D12 |
| 2 | **Tahmin ettirme, kaynaktan doğrulat.** Dosya adını ver; bulunamayan bilgi için "sor" de. | "API alanlarını ekle" | "Alanları `AssetDtos.java`'dan doğrula" | D02, D12 |
| 3 | **Tek prompt, tek adım.** Bir prompt dosyası yol haritasındaki tek adımı kapsar. | "Cihazları ve talepleri yaz" | "Yalnızca Adım 8'i yap" | D17, D22 |
| 4 | **Onay noktası olmadan commit yok.** Commit'in neye bağlı olduğu prompt'ta yazar. | "Bitince gönder" | "Prompt onaylandıktan sonra, testi ve analizi geçen her parça commit'lenir" | D16, D21 |
| 5 | **Gizli bilgi yazılmaz.** Parola, token ve bağlantı adresindeki kimlik bilgisi prompt'a, örneğe ve ekran görüntüsüne girmez. | Parolayı metne yazmak | "Parolayı kullanıcı girer" | Duyuru 2.4: "Kullanıcı kimlik bilgilerinin güvenli şekilde yönetilmesi" |
| 6 | **Tekrar etme, gönderme yap.** Modül dokümanındaki kural kopyalanmaz; iki kopya zamanla farklılaşır. | Form kurallarını yeniden yazmak | "`modules/assets.md`, Form kuralları" | D25 |
| 7 | **Numara ver.** FR, AC, R ve test numaraları prompt'ta, commit'te ve test adında aynıdır. | "Arama özelliği" | "FR-15" | D14 |
| 8 | **Denenmeyeni söylet.** Denenmemiş şey "çalışıyor" diye yazılmaz, ayrıca listelenir. | "Sorun yok" | "Gerçek tablette denenmedi" | D20, D23 |

**Kural 4'ün projedeki anlamı:** doküman ve prompt içeriği için kullanıcı onayı her zaman beklenir. Onaylanan prompt'ta parça
commit'leri yazıyorsa, testler ve analiz geçince o parça için yeniden sorulmaz.

## 5. Onaydan önce kontrol

Prompt kullanıcıya gösterilmeden önce:

- [ ] On bölüm de var; uygulanmayanın gerekçesi yazılı.
- [ ] FR, AC ve R numaraları `02` ve `07`'de var.
- [ ] Girdi olarak yazılan her dosya repoda var.
- [ ] En az bir onay noktası **DUR** ile işaretli.
- [ ] Her FR için en az bir test yazılı.
- [ ] Belirsiz ifade yok ("doğru", "uygun", "gerekirse", "güzel").
- [ ] Gizli bilgi yok.

## 6. Mevcut prompt'ların değerlendirmesi

2026-12-25'te bütün dosyalar baştan sona okunarak yapıldı. Dosyalar **değiştirilmedi**, çünkü bu halleriyle kullanıldılar.

✔ içerik var (başlığı farklı olabilir) · ◐ kısmen · ✖ yok

**Modül prompt dosyaları**

| Bölüm | `project-setup` | `api-client` | `authentication` | `navigation-and-roles` |
|---|---|---|---|---|
| B1 Rol ve bağlam | ✖ | ◐ | ◐ | ✖ |
| B2 Amaç | ◐ | ◐ | ◐ | ◐ |
| B3 Girdiler | ✔ | ✔ | ◐ | ◐ |
| B4 Kısıtlar | ✔ | ✔ | ✔ | ✔ |
| B5 Adımlar ve onay | ◐ | ◐ | ◐ | ◐ |
| B6 Çıktı biçimi | ✔ | ✔ | ✔ | ✔ |
| B7 Kriter ve test | ◐ | ✔ | ✔ | ✔ |
| B8 Öz denetim | ✖ | ✖ | ✖ | ✖ |
| B9 Riskler | ✖ | ✖ | ◐ | ◐ |
| B10 Sonuç ve sapmalar | ✔ | ✔ | ✔ | ✔ |

**◐ ve ✖ işaretlerinin nedeni**

| Bölüm | Neden |
|---|---|
| B1 | Hiçbirinde rol yok. `api-client` ve `authentication` yalnızca önceden hazır olan parçaları söylüyor |
| B2 | Numaralar başlıkta veya girdi tablosunda var, amaç cümlesi yok. `project-setup`'ta AC numarası yok |
| B3 | `authentication` "backend/ kodundan doğrula" diyor ama dosya adı vermiyor; `navigation-and-roles` yalnızca modül dokümanına dayanıyor |
| B4 | İçerik var ama maddelerin arasına dağılmış, ayrı bölüm değil |
| B5 | Adımlar açık, onay noktası işaretli değil. İkisinde yalnızca "çelişirse dur ve sor" var |
| B7 | `project-setup`'ta testler ve komutlar var, kabul kriteri numarası yok |
| B8 | Dört dosyada da hiç yok. En büyük eksik bu |
| B9 | Ayrı bölüm yok. `authentication` (72 bayt sınırı) ve `navigation-and-roles` (iki ayrı `openTickets`) birer tuzağı madde içinde uyarıyor |

`testing.md` boş şablondur (on bölümün hepsi ✖); Adım 14'te bu standarda göre yazılacak.

**Prompt günlüğü kayıtları**

Kayıtlar modül prompt'u değil, sohbet isteklerinin düzenlenmiş halidir; "durum, neden, prompt, sonuç" biçimleri korunur ve on
bölümün hepsi beklenmez. Tablo yalnızca neyin eksik kaldığını gösterir.

| Kayıt | B1 | B2 | B3 | B4 | B5 | B6 | B7 | B8 | B9 | B10 |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 Analiz ve yol haritası | ✔ | ◐ | ✔ | ✖ | ◐ | ◐ | ✖ | ✖ | ✖ | ✔ |
| 2 Günlüğün kurulması | ◐ | ◐ | ✖ | ✔ | ◐ | ✔ | ✖ | ✖ | ✖ | ✔ |
| 3 Mimari ve UI/UX | ◐ | ◐ | ✔ | ✔ | ✔ | ✔ | ✖ | ✖ | ✖ | ✔ |
| 4 Yetki tablosu denemesi | ◐ | ✔ | ✔ | ✔ | ◐ | ✖ | ◐ | ✖ | ✖ | ✔ |
| 5 Render sorunu | ◐ | ◐ | ✖ | ✔ | ✔ | ◐ | ✖ | ✖ | ✖ | ✔ |
| 6 Flutter temeli | ◐ | ◐ | ✔ | ✖ | ✔ | ◐ | ✔ | ✖ | ✔ | ✔ |
| 7 Giriş ve oturum | ◐ | ✔ | ◐ | ✔ | ✔ | ◐ | ◐ | ✖ | ✖ | ✔ |
| 8 Kontrol listesi | ◐ | ◐ | ✔ | ✔ | ◐ | ✔ | ✖ | ✖ | ✖ | ✔ |
| 9 Navigasyon ve menü | ◐ | ✔ | ◐ | ✔ | ✔ | ◐ | ◐ | ✖ | ✖ | ✔ |

- **Güçlü yön:** sonuç her kayıtta yazılı; yanlış çıkan tahmin bile gizlenmemiş (Kayıt 5).
- **Ortak eksik:** öz denetim hiçbir kayıtta, risk yalnızca Kayıt 6'da var (disk alanı); rol yalnızca Kayıt 1'de yazılı.
- B1'de ◐: projenin durumu yazılı, rol yazılı değil. B2'de ◐: neden yazılı, gereksinim numarası yok.

`PROMPT_LOG.md` bir prompt değil, kayıt defteridir; bu tabloya girmez.

## Ek: Boş modül prompt şablonu

Yeni dosya `docs/prompts/<modül>.md` adıyla açılır, aşağıdaki metin kopyalanır.

```markdown
# Prompt: {Modül adı}

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanı: `docs/modules/{modül}.md`

**Durum:** Onay bekliyor · **Tarih:** {YYYY-AA-GG} · **Adım:** {no}

## 1. Rol ve bağlam

{Rol. Biten adım, hazır olan kod, test sayısı, henüz olmayanlar.}

## 2. Amaç

{Bir veya iki cümle.}

- **FR:** {numaralar}
- **AC:** {numaralar veya "yok"}
- **R:** {numaralar}

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/{modül}.md` | {bölümler} |
| `backend/.../{Dosya}.java` | {alanlar, kurallar, mesajlar} |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- {Kapsam dışı iş}
- {Dokunulmayacak dosya}
- {Eklenmeyecek paket}
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır.

## 5. Adımlar ve onay noktaları

1. **Parça 1: {ad} ({FR})**: {yapılacaklar}. Test: {T no}. Testler ve analiz geçince commit.
2. **Parça 2: {ad} ({FR})**: ...
3. **DUR:** {neyin onayı bekleniyor}

Doküman ile kod çelişirse **DUR** ve sor.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | {yollar} |
| Test | {yollar} |

Sohbette gösterilecekler: {fark, özet, ekran görüntüsü}

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** {AC / K numaraları}
- **Otomatik testler:** {T numaraları}
- **Emülatör:** {E numaraları}; parolaları kullanıcı girer.
- **Komutlar:** `flutter analyze` 0 sorun, `flutter test` tamamı geçer.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt yazılır.

- [ ] Her FR'nin kodu ve testi var mı?
- [ ] Alan adları ve mesajlar backend kodundan doğrulandı mı?
- [ ] Kısıtların hepsine uyuldu mu?
- [ ] Doküman ile kod aynı mı?
- [ ] Gizli bilgi veya sahte veri sızdı mı?
- [ ] {Modüle özel madde}

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| {risk} | {etki} | {önlem ve testi} |

## 10. Sonuç ve sapmalar

_İş bitince doldurulur._

- **Tarih ve commit'ler:**
- **Test sonucu:**
- **Sapmalar (ne değişti, neden):**
- **Bulunan ve düzeltilen hatalar:**
- **Öz denetim cevapları:**
- **Denenmeyenler:**
- **Güncellenen dokümanlar:**
```
