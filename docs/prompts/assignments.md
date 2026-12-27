# Prompt: Zimmet İşlemleri

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanı: `docs/modules/assignments.md`

**Durum:** Onaylandı · **Tarih:** 2026-12-27 · **Adım:** 10

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-9 ve ana sayfanın kendiliğinden yenilenmesi. 15 ekran, 613 mobil test (32'si golden), CI yeşil.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow`, `StatusChip`, `ActionBar`, `showAppSheet`, `AppTimeline`, `ModuleFab`,
  `GradientHeader`, iskeletler, `FormCard`, `SubmitButton`, `showConfirmDialog`, `can()`, zimmet `AppAction`'ları, `PhysicalCondition`.
  Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/assignments` şu an `ComingSoonScreen` gösteriyor. Ana sayfadaki teslim onayı uyarısı da oraya gidiyor. Cihaz detayında
  "Zimmetle" düğmesi yok. Ana sayfa yenilemesi emülatörde denenmedi.
- **Backend:** Render'da canlı; zimmet uçları hazır ve testli.

## 2. Amaç

BT ekibi cihazı telefondan zimmetlesin, devretsin, iade alsın; cihazı alan kişi teslim aldığını onaylasın ve kendi zimmetlerini görsün.

- **FR:** FR-22 - FR-27 (zorunlu); FR-12 ve FR-74'ün zimmet kısmı, FR-69'un zimmet soruları. Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** AC-08, AC-09. Modülün kendi kriterleri: K1 - K13 (`docs/modules/assignments.md`)
- **R:** R03, R05, R06, R07, R08, R13, R14, R17, R27

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assignments.md` | Tamamı. Alanlar, ekranlar, 12 iş kuralı, form kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, P4 (hızlı işlem), P7 (işlem çubuğu), golden kuralları |
| `docs/modules/dashboard.md` | Kartlar ve "Kendiliğinden yenileme" |
| `docs/modules/assets.md` | Cihaz detayı, durum değiştirme kuralları |
| `docs/02-functional-requirements.md` | FR-22 - FR-27, NFR'ler, AC-08, AC-09 |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, hataların ele alınması |
| `docs/05-ui-ux-guidelines.md` | Renk tablosu, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Zimmet" yetki tablosu |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/AssignmentController.java`, `controller/EmployeeController.java` | Yollar, metotlar, parametreler |
| `dto/AssignmentDtos.java` | Alan adları, sınırlar, mesajlar |
| `service/AssignmentService.java` | "Kendi" kuralı, `markFaulty`, hasar açıklaması |
| `repository/query/AssignmentQueryRepository.java` | Arama alanları, sıra, filtreler |
| `exception/DatabaseErrorMapper.java` | 400, 404 ve 409 mesajları |
| `database/04_functions.sql`, `database/05_triggers.sql` (repo kökünde) | Durum etkileri |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- Yalnızca Adım 10. Bildirim, bakım, kullanıcı ekranlarına, çevrimdışı okumaya ve genel aramaya geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- Yeni paket ve yeni ikon eklenmez.
- Zimmet silme veya düzenleme düğmesi yazılmaz. "Geri al" konmaz (iş kuralı 10).
- `EMPLOYEE`'de `GET /assignments`, `GET /assets/{id}/assignments` ve `GET /employees` çağrılmaz.
- Başkasının teslimini onaylama düğmesi hiçbir rolde gösterilmez.
- Ekranda `role == ...`, renk kodu, sabit `fontSize`, `returnedAt == null` ve değişken dışı ölçü yazılmaz.
- Cihaz seçme paneli taşınırken talep testlerinin hiçbir beklentisi değişmez. Cihaz detayının çubuğunda yalnızca modül dokümanındaki
  tablonun değiştirdiği beklentiler değişir; her biri bölüm 10'a yazılır.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır. Testler gerçek sunucuya istek atmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya ekran görüntüsüne girmez.
- Bulutta yalnızca `MOB-TEST-002` cihazının zimmeti değişir.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve
CI'ın yeşil olduğu görülür.

1. **Parça 1: Modeller, repository, kurallar (FR-22 - FR-27)**
   1. Bölüm 3'teki backend dosyalarını `docs/modules/assignments.md` ile karşılaştır.
   2. `assignment.dart`, `employee.dart`, `ReturnType`, `OrgSummary`'nin iki sayısı, iki repository.
   3. `permissions.dart`: alt rotalar ve dört yardımcı.
   4. Test: T01, T02, T03.
2. **Parça 2: Liste ve ana sayfa kartları (FR-12, FR-22, FR-23)**
   1. `StatusChip.assignment`, `assignment_list_provider.dart`, liste ekranı, filtre paneli, `/assignments` rotası.
   2. Ana sayfada uyarı, "Aktif zimmet" kartı, "Müsait" kartının açıklaması; `AssignmentRepository.changes` bağlanır.
   3. Test: T04, T06, T07; T05'in liste, T15'in kart, T17'nin liste kısmı.
3. **Parça 3: Detay ve teslim onayı (FR-23, FR-25)**
   1. `/assignments/:id`, `assignment_detail_provider.dart`, bölümler, akış, cihazın zimmet geçmişi, onay.
   2. Test: T08, T09, T10; T05'in detay, T15'in "onaydan sonra uyarı kalkar", T17'nin detay kısmı.
   3. İade ve devir düğmeleri rotaları Parça 4'te geldiği için o parçada eklenir; ara commit'te boş düğme bırakılmaz.
4. **DUR 1:** Liste ve detayın açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız Parça 4'e geçme.
5. **Parça 4: Zimmetle, iade, devir (FR-24, FR-26, FR-27)**
   1. `asset_picker_sheet.dart` `lib/widgets/` altına taşınır (ayrı commit, talep testleri değişmeden geçer); sonra "müsait" kipi eklenir.
   2. `text_search.dart`, çalışan paneli, üç kipli form. `/assignments/new`, `/assignments/:id`'den önce tanımlanır.
   3. Test: T11, T12, T13, T14; T05, T09 ve T17'nin kalanı.
6. **Parça 5: Bağlantılar ve golden (FR-12, FR-69, FR-74)**
   1. "Zimmetle" hızlı işlemi; cihaz detayının çubuğu ve "Zimmet detayını aç"; cihaz ekranlarının zimmet değişikliğini dinlemesi.
   2. Yardım'a dört soru. Golden G9, G10; sekiz görüntünün her birine bak.
   3. Test: T15'in kalanı, T16, T18.
7. **DUR 2:** Üç form kipinin, iki panelin ve müsait cihaz detayının görüntüsünü göster. Onaysız emülatöre geçme; canlı veri bundan sonra değişir.
8. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın
   altındaysa **DUR** ve sor. Ana sayfa yenilemesi E1 ve E2'de denenir.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`),
     `ahmet.yilmaz@itops.local` (`ADMIN`).
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: ekranın öğe listesini al (`uiautomator dump`) → "Giriş yap" düğmesi ve parola alanı
     var mı bak → parola alanına dokun → listeyi yeniden al, odağın **parola alanında** olduğunu gör → ancak o zaman
     `source ~/.itops-env` ile `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
     Çıkıştan sonra da aynı kontrol yapılır.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz.
   - Aynı hesapta iki giriş başarısız olursa **DUR** ve sor.
   - Bulunan her hata için önce testi yaz, sonra düzelt.
9. **Bitiş kontrolü (E9):** `MOB-TEST-002` Müsait, fiziksel durumu "İyi", aktif zimmeti yok. Değilse önce bu düzeltilir.
10. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
11. **DUR 3:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 11'e geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'teki cihaz çubuğu dışında).

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/assignment.dart`, `employee.dart`, `enums.dart`, `dashboard_summary.dart`; `lib/repositories/assignment_repository.dart`, `employee_repository.dart`; `lib/core/permissions.dart`; `lib/main.dart` |
| 2 | `lib/providers/assignment_list_provider.dart`; `lib/screens/assignments/assignment_list_screen.dart`; `lib/widgets/status_chip.dart`; `lib/screens/home/`; `lib/core/app_router.dart`, `app_menu.dart` |
| 3 | `lib/providers/assignment_detail_provider.dart`; `lib/screens/assignments/assignment_detail_screen.dart`, `lib/screens/assignments/widgets/` |
| 4 | `lib/screens/assignments/assignment_form_screen.dart`, `widgets/employee_picker_sheet.dart`; `lib/widgets/asset_picker_sheet.dart`; `lib/core/text_search.dart` |
| 5 | `lib/screens/home/widgets/`, `lib/screens/assets/asset_detail_screen.dart`, `lib/providers/asset_*.dart`, `lib/screens/help/help_topics.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/fakes/sample_assignments.dart`; `test/golden/` |
| Görüntü | `docs/screenshots/adim10-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1 ve DUR 2'de görüntüler; emülatörde
senaryo başına sonuç; en sonda öz denetim cevapları ve denenmeyenler.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K13; AC-08, AC-09
- **Otomatik testler:** T01 - T18, G9, G10. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-22 | K1 | T02, T04, T06 | E1, E6 |
| FR-23 | K2, K3 | T01, T04, T07, T08 | E2, E3 |
| FR-24 | K4, K5, AC-08 | T02, T03, T11, T12 | E1, E5 |
| FR-25 | K6 | T03, T09, T10 | E2, E4 |
| FR-26 | K7, K8, AC-09 | T02, T13 | E4, E5 |
| FR-27 | K9 | T02, T03, T14 | E3 |
| FR-12, FR-74 | K10, K11 | T15, T16 | E1, E2, E6 |
| FR-69 | — | T18 | — |
| R13, R14, R17 | K2, K11 | T03, T05, T07, T09 | E2 |
| R27 | K5, K9 | T12, T14 | E3, E5 |
| NFR-01, NFR-02, NFR-05, NFR-09 - NFR-13 | K12 | T04, T06, T08, T17, G9, G10 | E7, E8 |
| NFR-03, NFR-04 | K7, K13 | T11, T12, T13, T17 | E4, E7 |
| NFR-08 | K6 | T10 | E2 |

FR-69 için emülatör senaryosu yoktur: Yardım ekranı Adım 8.5'te üç rolle denendi, bu adımda yalnızca metin eklenir.

**Emülatörde kalıcı kayıt:** zimmet silinemez. `MOB-TEST-002` üzerinde üç zimmet kaydı kalır, hepsi kapalı; başka cihaza ve üç demo hesabı
dışında kişiye dokunulmaz. E5'te ikinci zimmet, "başka biri önce davrandı" durumunu kurmak için betikle API'den yapılır; bu, üç kayıttan
biridir. Uygulamadan giden ikinci istek reddedilir ve kayıt bırakmaz: geçmiş önce ve sonra sayılır, fazla kayıt varsa **DUR** ve sor.
Deneme yarıda kesilirse ilk iş açık zimmeti iade almaktır.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, sınırlar, mesajlar ve durum etkileri backend dosyalarıyla karşılaştırıldı mı?
- [x] `EMPLOYEE`'de bütün zimmetler, cihaz geçmişi veya çalışan ucu çağrılıyor mu? (Beklenen: hayır)
- [x] `ADMIN` başkasının zimmetinde "Teslim aldım" görüyor mu? (Beklenen: hayır)
- [x] Onay sorusunda "Vazgeç" istek gönderiyor mu? (Beklenen: hayır)
- [x] İade veya devirde fiziksel durum seçilmeden istek gidiyor mu? (Beklenen: hayır)
- [x] Bakımdaki cihazda "Devret" veya "Arızalı yap" görünüyor mu? (Beklenen: hayır)
- [x] `AVAILABLE` veya `DAMAGED` metni herhangi bir ekranda görünüyor mu? (Beklenen: hayır)
- [x] "Aktif zimmet", "Zimmetli" ve "Müsait" kartlarının sayısı açtığı listenin toplamıyla aynı mı? Emülatördeki sayılar kaç?
- [x] Zimmet değişince ana sayfa, cihaz detayı ve cihaz listesi elle yenilenmeden değişti mi?
- [x] Panel taşınınca talep testleri beklentisi değişmeden geçti mi?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] `docs/modules/assignments.md` ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] `MOB-TEST-002` Müsait, "İyi" ve zimmetsiz mi? Bulutta başka cihazın zimmeti değişti mi? (Beklenen: evet; hayır)
- [x] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [x] Gizli bilgi veya sahte veri `lib/`, `test/` ve görüntülere girdi mi? (Beklenen: hayır)
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Bakımdaki cihazın da aktif zimmeti olabilir | Devir 409 alır, kullanıcı nedenini anlamaz | Düğme gizlenir, neden yazılır (iş kuralı 5); T03, T09 |
| `markFaulty` bakımdaki cihazda sessizce atlanır | "Arızalı yapıldı" yanlış mesajı | Mesaj cevaptaki `assetStatus`'tan; T13 |
| Fiziksel durum gönderilmezse "İyi" yazılır | Hasar kaydı kaybolur | Her istekte gönderilir; T02 |
| Durum alanının üç ayrı adı var | Alan sessizce yok sayılır | T02 gövdeyi birebir karşılaştırır |
| Devir **yeni** kaydı döner | Ekranda kapanmış zimmet kalır | Eski detayın yerine yenisi açılır; T14, E3 |
| "Zimmetli" ile "Aktif zimmet" farklı sayıdır | Hata sanılır | İş kuralı 9, kart açıklaması; T15, E6 |
| Onay düğmesi yanlış kişide görünür | 403 | `employeeId` ile karşılaştırma; T03'te `userId` farklı seçilir |
| İade edilmiş cihaz `EMPLOYEE`'ye 403 döner | Bağlantı hata ekranına götürür | Bağlantı yalnızca aktif zimmette; T08 |
| Cihaz panelinin taşınması talep formunu bozar | Adım 9 geriler | Ayrı commit, testler değişmeden geçer |
| Cihaz detayının çubuğu değişir | Durum değiştirme bulunamaz | "İşlemler" altında kalır; T16 |
| `/assignments/new`, `:id` ile eşleşir | "new" numara sanılır | Önce tanımlanır, `:id` yalnızca rakam; T05 |
| Türkçe "I / ı / İ / i" araması | "ışık" yazınca "Işık" bulunmaz | Ortak `text_search.dart`; T11 |
| Testte ağ isteği doğrudan `await` edilir | Test takılır (2026-12-27'de oldu) | Önce başlat, `pumpAndSettle`, sonra `await`; `--timeout 60s` |
| Render uykuda | İlk istek 75 sn sürebilir | Denemeden önce sunucu uyandırılır |
| Parola yanlış alana gider (Adım 9'da oldu) | Gizli bilgi sızar | Giriş ekranı ve odak kontrolü; bölüm 5, madde 8 |
| Deneme yarıda kesilir | `MOB-TEST-002` zimmetli kalır, Adım 12 tıkanır | E9; önce iade |
| Bir günden uzun sürer | Adım 11 kayar | Parça 1-4 önce biter; cihaz detayının yeni çubuğu ve Yardım soruları ertelenebilir, ertelenirse yazılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-27. `0483dab`, `d70fecf` (dokümanlar), `50ddb37` (model, repository, kurallar), `5041971` (liste, kart),
  `2a33b39` (detay, onay), `61eeff3` (DUR 1 düzeltmeleri), `fc7b602` (cihaz panelinin taşınması), `a9d1a46` (üç form), `239598c`
  (bağlantılar) ve kapanış commit'i.
- **Test sonucu:** 727 test geçti, analiz 0 sorun, CI yeşil. Emülatör denemesinden sonra kod değişmedi.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol)

| No | Sonuç |
|---|---|
| E0 | Geçti; cihaz Müsait, "İyi", geçmişi boş |
| E1 | Geçti; #394. Ana sayfaya dönünce Müsait 60 → 59, Zimmetli 62 → 63, Aktif zimmet 65 → 66, elle yenilemeden |
| E2 | Geçti; "Vazgeç" sonrası sunucuda onay yok, "Teslim aldım" sonrası var. Uyarı kartı kalktı, iade ve devir düğmesi yok |
| E3 | Geçti; #394 "Devredildi" olarak kapandı, #395 açıldı, geçmişte iki kayıt |
| E4 | Geçti; yönetici kendi teslimini onayladı, açıklamasız "Hasarlı" iade gönderilmedi, "İyi" ile iade edildi |
| E5 | Geçti; betiğin kaydı #396, formdaki ikinci istek "Bu cihaz artık zimmetlenemez" ile reddedildi. Kayıt sayısı 2 → 3, dördüncü kayıt yok |
| E6 | Geçti; Müsait 60, Zimmetli 62, Aktif zimmet 65: hepsi açılan listenin toplamıyla aynı |
| E7 | Geçti; internetsiz form ve onay mesaj verdi, kayıt değişmedi; liste "Tekrar dene" ile geldi |
| E8 | Geçti; koyu tema, 800 dp, yatay, animasyonsuz. Açık temada tablet ve yatay ayrıca denenmedi |
| E9 | Geçti; cihaz Müsait, "İyi", aktif zimmeti yok |

- **Sapmalar:**
  - Liste ve detay golden'ları DUR 1'de göstermek için Parça 5'ten öne alındı.
  - İki yeni ortak bileşen yazıldı: `CardAction` ve `SearchPicker`. Doküman yeni bileşen beklemiyordu.
  - Müsait cihaz paneli 20 yerine 100 kayıt ister: seçilemeyen ortak cihazlar ilk sayfayı dolduruyor (emülatörde de görüldü).
  - Onaylı çubuk tablosu nedeniyle cihaz detayının bazı beklentileri değişti ("Durumu değiştir" artık "İşlemler" altında). Hızlı işlem ve
    Yardım listelerinin beklentileri yeni maddelerle güncellendi; tanıtım testi düğmeye önce kaydırıyor.
  - Arızalı cihazda devir yerine "Arızalı cihaz devredilemez" yazılır; `EMPLOYEE`'nin filtreli boş listesine ayrı mesaj eklendi.
  - `assignment_form.dart` 308 satır (sınır 300); Adım 14b'de bölünecek.
- **Bulunan ve düzeltilen hatalar:** görüntü incelemesinde bulundu: kart altındaki fazla boşluk, devir formunun yanlış bölüm başlığı,
  "Arızalı yap" satırının boşluğu. Emülatör denemesinde düzeltme gerektiren hata çıkmadı.
- **Emülatörle ilgili sorunlar (uygulama değil):** emülatörün DNS'i çalışmadı, sabit DNS ile açıldı. Mac'te bellek azalınca emülatör ekranı
  yazılımla çizdi, yazılan metin bozuldu ("MOB-TEST" yerine "MM"); `-gpu host` ile beş denemenin beşinde metin doğru yazıldı.
- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (T01 - T18).
  - Alanlar, sınırlar, mesajlar ve durum etkileri backend ile karşılaştırıldı mı? Evet; bulutta üç rolle doğrulandı.
  - `EMPLOYEE` bütün zimmetleri, cihaz geçmişini veya çalışan ucunu çağırıyor mu? Hayır (T07).
  - `ADMIN` başkasının zimmetinde "Teslim aldım" görüyor mu? Hayır (T09). Emülatörde yalnızca kendi zimmetinde görüldü.
  - "Vazgeç" istek gönderiyor mu? Hayır (T10, E2). Fiziksel durum seçilmeden istek gidiyor mu? Hayır (T13, T14).
  - Bakımdaki cihazda "Devret" veya "Arızalı yap" var mı? Hayır (T09, T13); emülatörde denenmedi.
  - Ham durum adı ekranda görünüyor mu? Hayır (T12, T13, E5).
  - Üç kart listeyle aynı mı? Evet (E6).
  - Zimmet değişince ekranlar elle yenilenmeden değişti mi? Evet: ana sayfa E1 ve E2'de, cihaz detayı ve listesi testte (T16).
  - Panel taşınınca talep testleri değişmeden geçti mi? Evet. `backend/` veya `database/` değişti mi? Hayır.
  - Modül dokümanı ile kod aynı mı? Evet, farklar yukarıda.
  - Bulutta başka cihazın zimmeti değişti mi? Bizden giden yazma isteklerinin hepsi `MOB-TEST-002` içindi; sayılar başlangıçtaki hâline döndü.
  - Parola doğrulanmadan gönderildi mi? Hayır. Gizli bilgi sızdı mı? Hayır.
- **Denenmeyenler:** bakımdaki ve arızalı cihazın zimmeti, "Arızalı yap" (yalnızca testli), iki telefonun aynı anda göndermesi (E5'te ilk
  istek betikten geldi), gerçek telefon, ekran okuyucu.
- **Kalıcı kayıtlar:** #394, #395 ve #396, üçü de kapalı. `MOB-TEST-002` "Müsait" ve "İyi". Demo hesaplarına bildirim gitti.
- **Bilinen küçük işler (Adım 14b):** seçilemeyen cihazın ikonu soluk değil; alt menüdeki bir sekmede Android geri tuşu ana sayfaya dönmek
  yerine uygulamadan çıkıyordu (aynı gün ayrı işte düzeltildi). Başkasının yaptığı değişiklik ana sayfada kendiliğinden görünmez, aşağı çekmek gerekir (`dashboard.md` kuralı).
- **Güncellenen dokümanlar:** `07`, `modules/assignments.md`, `modules/dashboard.md`, `modules/assets.md`, `modules/design-system.md`,
  `PROMPT_LOG.md`, `CLAUDE.md`.
