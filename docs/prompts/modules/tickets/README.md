# Prompt: Destek Talepleri

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanı: `docs/modules/tickets.md`

**Durum:** Onaylandı · **Tarih:** 2026-12-26 · **Adım:** 9 (ikinci bölüm)

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-8.5 ve GitHub Actions. Giriş, menü, ana sayfa, cihazlar, QR ve tasarım sistemi çalışıyor. 498 mobil test var
  (24'ü golden), CI her push'ta mobil 474 ve backend 228 test çalıştırıyor.
- **Hazır parçalar:** `ApiClient`, `AppException`, `can()`, `AsyncView`, `AppListRow`, `ActionBar`, `showAppSheet`, `AppTimeline`, `ModuleFab`,
  `StatusChip`, `GradientHeader`, iskeletler, `FormCard`, `SubmitButton`, onay diyaloğu, `PageResult`. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/tickets` şu an `ComingSoonScreen` gösteriyor. Ana sayfadaki beş talep kartı da oraya gidiyor.
- **Backend:** Render'da canlı; talep uçları hazır ve testli.

## 2. Amaç

Çalışan sorununu telefondan bildirsin ve ne durumda olduğunu izlesin; BT ekibi talebi atasın, önceliklendirsin, çözüp kapatsın.

- **FR:** FR-28 - FR-36 (zorunlu); FR-12 ve FR-74'ün talep kısmı, FR-69'un talep soruları. Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** AC-07, AC-10, AC-11. Modülün kendi kriterleri: K1 - K11 (`docs/modules/tickets.md`)
- **R:** R03, R05, R06, R07, R08, R13, R14, R17

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/tickets.md` | Tamamı. Alanlar, ekranlar, 15 iş kuralı, form kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, iş kuralları, P4 (hızlı işlem), P7 (işlem çubuğu), golden kuralları |
| `docs/02-functional-requirements.md` | FR-28 - FR-36, NFR'ler, AC-07, AC-10, AC-11 |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, hataların ele alınması, "Tek merkezi yetki dosyası" |
| `docs/05-ui-ux-guidelines.md` | Renk tablosu, geçiş kuralları, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Destek talepleri" yetki tablosu |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/TicketController.java` | Yollar, metotlar, parametreler |
| `dto/TicketDtos.java` | Alan adları, sınırlar, mesajlar |
| `service/TicketService.java` | Görünürlük, not birleşimi, işleme alınca atama, yorum silme kuralı |
| `repository/query/TicketQueryRepository.java` | Arama alanları, sıralama, filtreler |
| `exception/DatabaseErrorMapper.java` | 400 ve 409 mesajları |
| `database/05_triggers.sql` (`fn_tickets_guard`) | Durum geçişleri |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- Yalnızca talepler. Bildirim, arıza ve bakım ekranlarına, taslağa, çevrimdışı okumaya ve genel aramaya geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- Yeni paket eklenmez. İkon yalnızca `tool/icon_names.txt` ve betikle eklenir.
- Talep silme düğmesi veya isteği yazılmaz; karşılığı kapatmadır. "Geri al" konmaz (iş kuralı 13).
- `EMPLOYEE` isteğine `priority` konmaz; `workload` ve `/assets` onda çağrılmaz.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz (T01 taraması 0 kalır).
- `AssetListProvider`'dan ortak kısım çıkarılırken cihaz testlerinin hiçbir beklentisi değişmez.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır. Testler gerçek sunucuya istek atmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya ekran görüntüsüne girmez.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve
CI'ın yeşil olduğu görülür.

1. **Parça 1: Modeller, repository, kurallar (FR-28 - FR-36)**
   1. Bölüm 3'teki backend dosyalarını `docs/modules/tickets.md` ile karşılaştır.
   2. `enums.dart`, `ticket.dart`, `ticket_repository.dart`, `formatters.dart`.
   3. `permissions.dart`: alt rotalar, `canDeleteComment`, `nextTicketStatuses`, `canBeAssignedTickets`, kapanış notu sınırı.
   4. Test: T01, T02, T03, T06.
2. **Parça 2: Liste ve ana sayfa bağlantıları (FR-12, FR-28, FR-29)**
   1. `PagedListProvider`: cihaz listesinden ortak kısım; önce cihaz testleri, sonra talep listesi.
   2. İkonlar, `priority_chip.dart`, `ticket_list_provider.dart`, `ticket_list_request.dart`, liste ekranı, filtre paneli.
   3. Ana sayfada beş kart ve "Tümünü gör ›".
   4. Test: T04, T07, T08, T15'in kart kısmı; T05'in `/tickets` satırı; T16'nın liste kısmı.
3. **Parça 3: Detay, yorumlar, geçmiş (FR-31, FR-32, FR-33)**
   1. `/tickets/:id`, `ticket_detail_provider.dart`, bölümler, Hero, yorum yazma ve silme.
   2. Test: T09, T13; T05'in detay satırı; T16'nın detay kısmı.
4. **Parça 4: Yönetim işlemleri (FR-34, FR-35, FR-36)**
   1. İşlem çubuğu, "İşlemler" paneli, atama paneli, açıklama panelleri.
   2. Test: T10, T11, T12.
5. **DUR 1:** Liste, detay ve üç panelin açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız Parça 5'e geçme.
6. **Parça 5: Yeni talep ve bağlantılar (FR-30, FR-69, FR-74)**
   1. `/tickets/new` (`/tickets/:id`'den önce tanımlanır), form, cihaz paneli.
   2. "Talep aç" hızlı işlemi, `EMPLOYEE` cihaz detayında "Sorun bildir", Yardım'a dört soru.
   3. Golden G7, G8; sekiz görüntünün her birine bak.
   4. Test: T14, T15'in kalanı, T17, T16'nın form kısmı.
7. **Emülatör denemesi:** E1 - E8, profile sürümü. Girişleri sen yap: `source ~/.itops-env`, sonra `adb shell input text "$DEMO_PASSWORD"`.
   Hesaplar: `kerem.erdogan@demo.itops.local`, `deniz.kurt@demo.itops.local`, `ahmet.yilmaz@itops.local`. Aynı hesapta iki deneme başarısız olursa
   **DUR** ve sor. Bulunan her hata için önce testi yaz, sonra düzelt.
8. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
9. **DUR 2:** Sonuçları, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 10'a geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/enums.dart`, `lib/models/ticket.dart`, `lib/repositories/ticket_repository.dart`, `lib/core/permissions.dart`, `lib/core/formatters.dart`, `lib/main.dart` |
| 2 | `lib/providers/paged_list_provider.dart`, `asset_list_provider.dart`, `ticket_list_provider.dart`, `ticket_list_request.dart`; `lib/widgets/priority_chip.dart`; `lib/screens/tickets/ticket_list_screen.dart`; `lib/screens/home/home_screen.dart`; `lib/core/app_router.dart`, `app_menu.dart`, `app_icons.dart`; `tool/icon_names.txt` |
| 3 | `lib/providers/ticket_detail_provider.dart`, `lib/screens/tickets/ticket_detail_screen.dart`, `lib/screens/tickets/widgets/` |
| 4 | `lib/screens/tickets/widgets/` altında işlem çubuğu ve paneller |
| 5 | `lib/screens/tickets/ticket_form_screen.dart`, `lib/screens/home/widgets/home_header.dart`, `lib/screens/assets/asset_detail_screen.dart`, `lib/screens/help/help_topics.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/fakes/sample_tickets.dart`; `test/golden/` |
| Görüntü | `docs/screenshots/adim9-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1'de görüntüler; emülatörde senaryo başına
sonuç; en sonda öz denetim cevapları ve denenmeyenler.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K11; AC-07, AC-10, AC-11
- **Otomatik testler:** T01 - T17, G7, G8. Test adında FR numarası geçer.
- **Emülatör:** E1 - E8, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 4` tamamı geçer (golden dahil, bu Mac'te); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-28 | K1, K2 | T02, T04, T07, T08 | E1, E2 |
| FR-29 | K1 | T02, T04, T07 | E2 |
| FR-30 | K3 | T02, T14 | E1, E4 |
| FR-31 | K4 | T01, T06, T09 | E3 |
| FR-32 | K5 | T02, T13 | E1, E2 |
| FR-33 | K5, AC-11 | T03, T13 | E1, E4 |
| FR-34 | K6 | T02, T12 | E4 |
| FR-35 | K6 | T03, T12 | E4 |
| FR-36 | K7, K8, AC-10 | T03, T10, T11 | E2, E5 |
| FR-12, FR-74 | K9 | T15 | E1, E6 |
| FR-69 | — | T17 | — |
| R13, R14, R17 | K2, AC-07 | T03, T05, T08, T10 | E3 |
| NFR-01, NFR-02, NFR-05, NFR-09 - NFR-13 | K10 | T04, T07, T16, G7, G8 | E7, E8 |
| NFR-03, NFR-04 | K11 | T11, T13, T14 | E7 |
| NFR-08 | K5, K7 | T11, T13 | E1, E5 |

FR-69 için emülatör senaryosu yoktur: Yardım ekranı Adım 8.5'te üç rolle denendi, bu adımda yalnızca metin eklenir.

**Emülatörde kalıcı kayıt:** talep silinemez. Yalnızca `MOB-TEST` ile başlayan iki talep açılır ve Kapalı bırakılır; başka talebe dokunulmaz.
`MOB-TEST-002` cihazı "Müsait" kalır.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, sınırlar, mesajlar ve durum geçişleri backend dosyalarıyla karşılaştırıldı mı?
- [x] `EMPLOYEE` isteğinde `priority` anahtarı var mı? `workload` veya `/assets` çağrılıyor mu? (Beklenen: hayır)
- [x] Beş ana sayfa kartının sayısı açtığı listenin toplamıyla aynı mı? Emülatördeki sayılar kaç?
- [x] Uzun çözüm notundan sonra kapanış notu kesiliyor mu? (Beklenen: hayır; T03)
- [x] Açıklama boşken çözme veya kapatma isteği gidiyor mu? (Beklenen: hayır)
- [x] Yorum silme onaysız istek gönderiyor mu? (Beklenen: hayır)
- [x] Cihaz listesinin testleri, ortak provider'a geçince beklentisi değişmeden geçti mi?
- [x] Yeni renk çiftlerinin en düşük kontrastı kaç?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] `docs/modules/tickets.md` ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] Bulutta `MOB-TEST` dışında bir talep değişti mi? (Beklenen: hayır)
- [x] Gizli bilgi veya sahte veri `lib/`, `test/` ve görüntülere girdi mi? (Beklenen: hayır)
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Backend tek öncelik süzer, kart iki önceliği sayar | "Acil talep" kartı ile liste tutmaz | İş kuralı 9; T04, E6 |
| `ADMIN` atanmamış talebi işleme alamaz | 400 hatası | Önce "Ata" gösterilir; T10 |
| Başkası işleme almışsa backend 200 döner | Kullanıcı talebi kendisinin sanır | İş kuralı 5; T11 |
| Backend birleşik notu 1000 karakterde keser | Kapanış notu sessizce kaybolur | İş kuralı 3; T03'te sınır değerleri |
| Bilinmeyen filtre değeri boş liste döner | Yazım hatası "talep yok" gibi görünür | Değerler enum'dan; T02 |
| Cevabı gelmeyen istek kaydedilmiş olabilir | İkinci gönderim çift talep açar | Uyarı metni, düğme kilidi; T14 |
| `authorId` çalışan numarasıdır | Yanlış yorumda çöp kutusu görünür | `employeeId` ile karşılaştırma; T03'te iki numara farklı seçilir |
| `/tickets/new`, `:id` ile eşleşir | "new" numara sanılır | Önce tanımlanır, `:id` yalnızca rakam; T05 |
| Ortak liste provider'ı cihazları bozar | Adım 8'deki düzeltmeler geri gelir | Cihaz testleri değişmeden geçer, ayrı commit |
| Klavye yorum alanını örter | Yazılan görünmez | T16, E1 |
| Kalıcı test kayıtları | Bulut verisi kirlenir | Yalnızca iki `MOB-TEST` talebi, Kapalı bırakılır |
| Bir günden uzun sürer | Adım 10 kayar | Parça 1-4 önce biter; "Sorun bildir" ve Yardım soruları ertelenebilir, ertelenirse yazılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-26. `02bbfb9` (model, kurallar, repository), `4601ff7` (ortak sayfalı liste), `7187d8a` (liste, ana sayfa
  kartları), `3caa9cc` (detay, yorum), `49c2281` (yönetim), `930511a` ve `34338bc` (rötuşlar), `426cc3b` (form, golden), klavye düzeltmesi ve
  kapanış commit'i.
- **Test sonucu:** 608 test geçti (32'si golden), analiz 0 sorun.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol)

| No | Sonuç |
|---|---|
| E1 | Geçti. Talep #309 cihaz bağlanmadan açıldı; cihaz seçim paneli yalnızca açılıp görüldü. Yorum yazıldı, kendi yorumu silindi |
| E2 | Geçti; arama, işleme alma, beklemeye alma, devam, yorum, çözme. Boş açıklamayla çözülemedi |
| E3 | Geçti; çözüm ve beş geçmiş satırı görünüyor, işlem çubuğu yok. "Sorun bildir" formu cihaz seçili açtı (gönderilmedi) |
| E4 | Geçti; talep #310, atama, öncelik değiştirme, BT personelinin yorumunu silme |
| E5 | Geçti; iki talep Kapalı, işlem ve yorum alanı yok |
| E6 | Geçti; Açık 16, Acil 8, Atanmamış 5, Açık taleplerim 0, Tüm taleplerim 2: hepsi açılan listenin toplamıyla aynı |
| E7 | Kısmen. Liste, filtre, form ve "Tekrar dene" geçti. İnternetsiz yorum denenmedi: iki test talebi de E5'te kapanmıştı |
| E8 | Geçti; koyu tema, 800 dp, yatay, animasyonsuz |

- **Sapmalar:**
  - Liste mantığı cihazlarla ortak `PagedListProvider`'a taşındı (Adım 10'da planlanmıştı).
  - Görüntü onaylarıyla gelen rötuşlar: satır düzeni, talep durumlarının kendi ikonları, ortak arama çubuğu, bilgi satırı aralığı (K33, K34).
  - Ana sayfada `EMPLOYEE` artık hızlı işlemler şeridini görür; T27'nin beklentisi değişti.
- **Bulunan ve düzeltilen hatalar (emülatör, önce testi yazıldı):** bir panel kapanınca klavye kendiliğinden açılıyordu (ortak
  `showAppSheet` içinde düzeltildi); formda seçili kategorinin onay işareti ikonun üstüne biniyordu.
- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor.
  - Alanlar, sınırlar, mesajlar ve geçişler backend ile karşılaştırıldı mı? Evet, doküman yazılırken; bulutta üç rolle doğrulandı.
  - `EMPLOYEE` isteğinde `priority`, `workload` veya `/assets` var mı? Hayır (T08, T14).
  - Beş kart listeyle aynı mı? Evet (E6).
  - Uzun çözüm notundan sonra kapanış notu kesiliyor mu? Hayır (T03, sınır değerleri).
  - Açıklama boşken istek gidiyor mu? Hayır (T11, E2). Yorum silme onaysız mı? Hayır (T13, E1).
  - Cihaz listesinin testleri ortak provider ile geçti mi? Evet.
  - Yeni renk çifti var mı? Yok, mevcut tonlar kullanıldı; kontrast testi geçiyor.
  - `backend/` veya `database/` değişti mi? Hayır.
  - Bulutta `MOB-TEST` dışında talep değişti mi? Hayır.
  - Gizli bilgi sızdı mı? Hayır. Denemede çıkış yapılamadığı için parola bir kez giriş ekranı dışında gönderildi. Aynı adımlar zararsız
    metinle yinelendi: odak QR düğmesindeydi, metin hiçbir alana girmedi. Çıktılarda, cihaz günlüğünde, repoda ve buluttaki 159 talep,
    denetim kaydı, test cihazları ve profillerde eşleşme 0. Yardımcı betik artık giriş ekranını görmeden parola yazmıyor.
- **Denenmeyenler:** internetsiz yorum (yalnızca testli), iki kişinin aynı anda işlem yapması, hiç talep olmaması, gerçek telefon, ekran
  okuyucu.
- **Kalıcı kayıtlar:** #309 ve #310 Kapalı; `MOB-TEST-002` "Müsait".
- **Bilinen küçük işler (Adım 14b):** mesaj şeridi "Talep aç" düğmesini kısa süre örtüyor; yatayda liste içeriği başlığa göre içeride
  duruyor. Şerit ölçüldü (2026-12-28): yalnızca alt menülü sekmelerde (cihaz, talep) olur; mesajı dıştaki `Scaffold` gösterir, içerideki
  düğmeyi bilmez. Son satırın örtülmesinden ayrı bir nedendir.
- **Güncellenen dokümanlar:** `05`, `07`, `modules/tickets.md`, `modules/design-system.md`, `PROMPT_LOG.md`, `CLAUDE.md`.
