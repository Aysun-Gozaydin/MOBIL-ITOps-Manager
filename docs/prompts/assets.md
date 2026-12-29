# Prompt: Cihaz (Envanter) Yönetimi

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanı: `docs/modules/assets.md`

**Durum:** Onaylandı (Ek A dahil) · **Tarih:** 2026-12-25 · **Adım:** 8

## 1. Rol ve bağlam

Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-7. Giriş, oturum, role göre menü, ana sayfa ve bildirim rozeti çalışıyor. 202 mobil test geçiyor.
- **Hazır parçalar:** `ApiClient`, `AppException`, `can()`, `AsyncView`, `CenteredContent`, `FormBody`, `SubmitButton`,
  `FormSubmitProvider`, `AppSizes`. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/assets` şu an `ComingSoonScreen` gösteriyor. Sayfalı liste, durum etiketi, onay diyaloğu ve tarih / para
  biçimlendirme yazılmadı; bu adımda yazılacak ve sonraki modüller de kullanacak.
- **Backend:** Render'da canlı; cihaz uçları hazır ve testli.

## 2. Amaç

Yönetici ve BT personeli kurumdaki bütün cihazları bulsun, eklesin, güncellesin ve durumunu değiştirsin; çalışan yalnızca
kendisine zimmetli cihazları, fiyat bilgisi olmadan görsün.

- **FR:** FR-13 - FR-19 (zorunlu); FR-12'nin filtreli kısmı, FR-20, FR-21 (zaman kalırsa). Ortak: NFR-01 - NFR-05, NFR-08
- **AC:** AC-14. Modülün kendi kriterleri: K1-K8 (`docs/modules/assets.md`)
- **R:** R03, R05, R06, R07, R08, R13, R14, R17

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assets.md` | Tamamı. Alanlar, ekranlar, 11 iş kuralı, form kuralları ve mesajlar buradan alınır |
| `docs/02-functional-requirements.md` | FR-12 - FR-21, NFR-01 - NFR-05, NFR-08, AC-14 |
| `docs/03-technical-architecture.md` | Katmanlar, "Durum yönetimi", "Hataların ele alınması" (409'un formdaki istisnası), alt rota yetkisi |
| `docs/05-ui-ux-guidelines.md` | "Geçiş kuralları", durum renkleri, "Bileşenler", "Responsive kurallar" |
| `docs/06-authentication-authorization.md` | "Cihazlar" yetki tablosu |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/AssetController.java` | Yollar, metotlar, parametreler |
| `dto/AssetDtos.java` | Alan adları, zorunluluk, sınırlar, mesajlar |
| `dto/AssetStatusRequest.java`, `dto/CatalogDtos.java`, `dto/DepartmentResponse.java`, `dto/PageResponse.java` | Durum isteği, kategori, departman, sayfa |
| `service/AssetService.java`, `service/AssetValidation.java` | Durum geçişleri, 409 durumları, garanti ve teknik özellik kuralları |
| `repository/query/AssetSpecRepository.java`, `repository/query/InsightQueryRepository.java` | Teknik özellik anahtarları, yaşam döngüsü olayları |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- Yalnızca Adım 8. Zimmet, talep, bakım ve bildirim ekranlarına geçilmez; detaya "Zimmetle" düğmesi konmaz.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değiştirilmez.
- Yeni paket yalnızca `intl`.
- Cihaz silme düğmesi veya `DELETE` isteği yazılmaz; silmenin karşılığı emekliye ayırmadır.
- `docs/modules/assets.md`'deki "Bu adımda yapılmayacaklar" listesine uyulur: satın alma seçimi, departman / kişi filtresi,
  sıralama seçimi, fotoğraf, barkod yok.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve `AppSizes` dışı boşluk yazılmaz.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır. Testler gerçek sunucuya istek atmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, log'a, teste veya ekran görüntüsüne girmez.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format .`, `flutter analyze` ve `flutter test` geçince parça commit'lenip push edilir
(mesajda FR numarası), ardından `docs/07`'nin "Kanıt" sütunu güncellenir.

1. **Parça 1: Modeller, repository, biçimlendirme (FR-13 - FR-18)**
   1. Yazmadan önce bölüm 3'teki backend dosyalarını oku ve `docs/modules/assets.md` ile karşılaştır.
   2. `enums.dart`'a yeni enum'lar; `asset.dart`, `asset_category.dart`, `department.dart`, `page_result.dart`.
   3. `asset_repository.dart`: liste, kendi listesi, detay, ekleme, güncelleme, durum, kategoriler.
      `department_repository.dart`: aktif departmanlar.
   4. `formatters.dart`: `16.12.2026`, `16.12.2026 14:30`, `12.500,00 ₺`.
   5. Test: T01, T02, T07.
2. **Parça 2: Liste ve detay (FR-13 - FR-16)**
   1. `permissions.dart`: alt rotaların gerektirdiği yetki. `redirectFor` bunu kullanır.
   2. `app_router.dart`: `/assets`, `/assets/:id`. Detay menünün üstünde tam ekran açılır, geri listeye döner.
   3. `status_chip.dart`, `asset_list_provider.dart`, `asset_detail_provider.dart`, iki ekran.
   4. Test: T05, T08, T09, T10'un görüntüleme kısmı; T06'nın `/assets/:id` satırları; T14'ün liste ve detay kısmı.
3. **Parça 3: Form ve durum değiştirme (FR-17, FR-18, FR-19)**
   1. `/assets/new`, `/assets/:id/edit`; `asset_form_provider.dart`; form ekranı ve doğrulama kuralları.
   2. Durum seçimi, `confirm_dialog.dart`, emekliye ayırma onayı.
   3. Test: T03, T04, T06'nın kalanı, T11, T12, T14'ün form kısmı.
4. **DUR 1:** Zorunlu kısım bitti. Test sayısını ve sapmaları bildir; Parça 4'ün yapılıp yapılmayacağını sor.
5. **Parça 4: Konum, yaşam döngüsü, ana sayfa kartları (FR-12, FR-20, FR-21)**
   1. `asset_event.dart`; repository'ye konum ekleme ve yaşam döngüsü; detayda iki bölüm.
   2. Ana sayfadaki dört durum kartı listeyi o filtreyle açar, "Toplam cihaz" filtreleri temizler.
   3. Test: T10'un konum ve yaşam döngüsü kısmı, T13. T01 ve T02'ye olay modeli ve iki uç eklenir.
6. **DUR 2:** Emülatör denemesi (E1-E8). Her rolün girişinde dur; parolayı kullanıcı yazar.
7. **Açıklama:** önemli dosyalar ve hocanın sorabileceği üç soru, cevaplarıyla.
8. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `PROMPT_LOG.md`, `docs/07` ve `CLAUDE.md` durumu güncellenir.
9. **DUR 3:** Günlük kaydını öner ve onay bekle. Adım 9'a geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez; beklenti yanlışsa nedeni yazılır.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/enums.dart`, `lib/models/asset.dart`, `lib/models/asset_category.dart`, `lib/models/department.dart`, `lib/models/page_result.dart`, `lib/repositories/asset_repository.dart`, `lib/repositories/department_repository.dart`, `lib/core/formatters.dart`, `lib/main.dart`, `pubspec.yaml` |
| 2 | `lib/core/permissions.dart`, `lib/core/app_router.dart`, `lib/widgets/status_chip.dart`, `lib/providers/asset_list_provider.dart`, `lib/providers/asset_detail_provider.dart`, `lib/screens/assets/asset_list_screen.dart`, `lib/screens/assets/asset_detail_screen.dart` |
| 3 | `lib/core/validators.dart`, `lib/providers/asset_form_provider.dart`, `lib/screens/assets/asset_form_screen.dart`, `lib/widgets/confirm_dialog.dart` |
| 4 | `lib/models/asset_event.dart`, `lib/screens/home/home_screen.dart`, detay ekranının yeni bölümleri |
| Test | `test/` altında aynı klasör yapısıyla karşılıkları; `test/fakes/sample_assets.dart` |
| Görüntü | `docs/screenshots/adim8-*.png` |

300 satırı geçen ekran `lib/screens/assets/widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçanın sonunda commit numarası, test sayısı ve sapmalar; emülatörde senaryo başına sonuç;
en sonda öz denetim cevapları ve denenmeyenler.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1-K8 ve AC-14
- **Otomatik testler:** T01-T14. Test adında FR numarası geçer.
- **Emülatör:** E1-E8, bulut backend'iyle, üç rolle; parolaları kullanıcı girer.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test` tamamı geçer (tek süreçte).

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-13 | K1 | T01, T02, T05, T08 | E1 |
| FR-14 | K2 | T02, T09 | E6 |
| FR-15 | K1 | T02, T05, T08 | E1 |
| FR-16 | K3 | T01, T10 | E6 |
| FR-17 | K4 | T02, T03, T11 | E2 |
| FR-18 | K5 | T02, T03, T11 | E3 |
| FR-19 | K6 | T04, T12 | E5 |
| FR-12 | K1 | T13 | E1 |
| FR-20 | K7 | T02, T10 | E4 |
| FR-21 | K7 | T01, T10 | E4 |
| R13, R14, R17 | K2 | T06, T09, T10 | E6 |
| NFR-01, NFR-02, NFR-05 | K8 | T08, T14 | E7, E8 |
| NFR-03, NFR-04 | K4 | T10, T11 | E2, E7 |
| NFR-08 | K6 | T12 | E5 |

**Öne çıkan test koşulları** (`docs/modules/assets.md` test planında da yazılı):

- T02: güncelleme gövdesi, cihazın bütün düzenlenebilir alanlarını ve `purchaseId`'yi içerir.
- T10: konum formunda bina boşken istek gitmez; emekli cihazda ve `IT_STAFF`'ta konum düğmesi yoktur.
- T13: kullanıcı filtreyi elle değiştirdikten sonra aynı karta yeniden dokununca kartın filtresi yine uygulanır.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [ ] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [ ] Alan adları, sınırlar ve mesajlar bölüm 3'teki backend dosyalarıyla karşılaştırıldı mı?
- [ ] `EMPLOYEE` oturumunda `GET /assets` hiç çağrılmıyor mu? Hangi test gösteriyor?
- [ ] Düzenleme `purchaseId`'yi ve değiştirilmeyen alanları koruyor mu? Hangi test ve hangi emülatör adımı gösteriyor?
- [ ] Emekliye ayırma onaysız istek gönderiyor mu? (Beklenen cevap: hayır)
- [ ] 409'da formdaki girilenler kalıyor mu?
- [ ] Liste ve formda dört ekran durumunun testi var mı?
- [ ] 360, 599, 600 ve 800 dp'de ve %130 yazıda taşma testi var mı?
- [ ] Bölüm 4'teki kısıtların her birine uyuldu mu? `git diff --stat` ile `backend/` ve `database/` boş mu?
- [ ] `docs/modules/assets.md` ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [ ] Gizli bilgi veya sahte veri `lib/`, `test/` ve ekran görüntülerine girdi mi? (Beklenen cevap: hayır)
- [ ] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Güncelleme bütün alanların yerine geçer | Formda görünmeyen fatura bağı silinir | İş kuralı 6; T02 ve E3 |
| Yazıcıda `color: false` değer sayılır | Teknik alanı boş form 400 alır | İş kuralı 7; T02'de dört türün boş hali |
| `screenSizeInch` cevapta metin gelir | Monitör detayı açılmaz | T01'de metin ve sayı hali |
| Bakımdaki cihazın da sahibi olabilir | Departman alanı açık kalır, kayıt 409 alır | Kontrol durumla değil `activeAssignmentId` ile; T11 |
| Hızlı aramada eski cevap geç gelir | Ekranda başka aramanın sonucu görünür | İstek sayacı (rozetteki yöntem); T05 |
| Sekme durumunu korur | Aynı karta ikinci dokunuş filtreyi uygulamaz | T13'teki yeniden dokunma koşulu |
| `/assets/new`, `:id` ile eşleşir | "new" cihaz numarası sanılır | `/assets/new` önce tanımlanır; T06 |
| `intl` Türkçe tarih verisi yüklenmeden kullanılır | Birim testinde veya açılışta hata | Yükleme `main.dart`'ta ve testte; T07 |
| Testteki ekranın çentiği yok (Adım 7'nin dersi) | Yatayda kayma testte görünmez | E8'de yatay ekrana bakılır; ortak iskelet değişirse çentikli test |
| Test cihazı silinemez | Bulutta kalıcı kayıt oluşur | Yalnızca `MOB-TEST-001`; sonunda "Emekli" yapılır |
| `docs/06`'ya eklenen kategori ve departman satırlarının `AppAction`'ı yok | "Tablo ile test aynı" ifadesi eksik kalır | İki uç yalnızca yetkili ekranların seçim listesidir, ayrı işlem eklenmez; neden `permissions_test.dart`'ta yorumla yazılır |

## Ek A. QR / barkod ile cihaz bulma (2026-12-25)

Kapsam, prompt onaylandıktan sonra ve kod başlamadan genişletildi. Standart gereği 1-9. bölümlerin metni değiştirilmedi; farklar
buradadır ve çelişkide bu ek geçerlidir.

**Değişenler**

| Bölüm | Önce | Şimdi |
|---|---|---|
| 2 | FR-12, FR-20, FR-21 zaman kalırsa | Zorunlu. FR-62, K9 ve AC-16 eklendi |
| 4 | Yeni paket yalnızca `intl` | `intl` ve `mobile_scanner` |
| 4 | Barkod yok | Barkod Parça 5'te var; uygulama etiket üretmez. Diğer kapsam dışı işler aynıdır |
| 5, DUR 1 | Parça 4'ün yapılıp yapılmayacağı sorulur | Parça 4 yapılır; DUR 1'de yalnızca test sayısı ve sapmalar bildirilip onay beklenir |
| 5, DUR 2 | E1-E8 | Parça 5'ten sonra, E1-E10 |
| 7 | T01-T14 | T01-T17 |

**Girdiler:** `docs/modules/assets.md` ("22. QR / barkod okutma", iş kuralı 12 ve 13), `docs/03` (paket gerekçesi),
`backend/src/main/java/com/itops/manager/repository/query/AssetQueryRepository.java` (`q` hangi alanlarda arıyor),
`mobile_scanner` 7.5.1'in README'si (yalnızca kurulu sürümün belgesi kullanılır).

**Parça 5: QR / barkod okutma (FR-62)**

1. `mobile_scanner` eklenir. Kamera iznini paket bildirir; `AndroidManifest.xml`'e ikinci kez yazılmaz.
2. `asset_repository.dart`: `findByCode`. Tam eşleşme mobilde aranır; yeni backend ucu istenmez.
3. `asset_scan_provider.dart`, `asset_scan_screen.dart`; `/assets/scan` rotası `/assets/:id`'den önce tanımlanır.
4. Okuyucu widget'ı ekrana dışarıdan verilir; testte yerine sahtesi konur.
5. Liste üst çubuğuna "QR / barkod okut" düğmesi, sesli okuma etiketiyle.
6. Test: T15, T16, T17. Ardından debug APK derlenir; boş disk alanı önce kontrol edilir.

**Dosyalar:** `pubspec.yaml`, `lib/repositories/asset_repository.dart`, `lib/providers/asset_scan_provider.dart`,
`lib/screens/assets/asset_scan_screen.dart`, `lib/screens/assets/asset_list_screen.dart`, `lib/core/app_router.dart`,
`lib/core/permissions.dart`; `test/` altında karşılıkları.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-62 | K9, AC-16 | T15, T16, T17 | E9, E10 |

**Öz denetim (bölüm 8'e ek)**

- [ ] Kod bir başka etiketin içinde geçiyorsa yanlış cihaz açılıyor mu? (Beklenen cevap: hayır; T15)
- [ ] `EMPLOYEE` okutunca `GET /assets` çağrılıyor mu? (Beklenen cevap: hayır; T15)
- [ ] Kamera izni reddedilince cihaz elle yazılarak bulunabiliyor mu? (T16, E10)
- [ ] Ekrandan çıkınca ve arka planda kamera kapanıyor mu? Hangi deneme gösteriyor?

**Riskler (bölüm 9'a ek)**

| Risk | Etkisi | Önlemi |
|---|---|---|
| Kamera aynı kodu saniyede birkaç kez bildirir | Birden çok istek, üst üste açılan detay | İlk koddan sonra okuyucu durur; T16 |
| Backend araması "içinde geçen" kaydı da döner | Yanlış cihaz açılır | Mobilde tam eşleşme; T15 |
| Emülatörün kamerası sanaldır | Okutma emülatörde çalışmayabilir | Sanal sahneye QR görseli konur; olmazsa "denenmedi" yazılır, elle yazma denenir |
| Paket ilk derlemede kütüphane indirir | Derleme uzar, disk dolar | Boş alan kontrolü; hata alınırsa Parça 1-4 etkilenmez, ayrı commit'tir |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-25: `55025e7` (Parça 1), `7deee7b` (Parça 2), `fd22aed` (Parça 3), `c30a1b0` (Parça 4),
  `ba25dc7` (Parça 5). 2026-12-26: emülatör denemesi ve bulunan üç hatanın düzeltmesi.
- **Test sonucu:** `flutter analyze` 0 sorun; `flutter test` 341 test, hepsi geçti (Adım 8'den önce 202).
- **Emülatör sonucu:** E1-E10 bulut backend'iyle, üç rolle denendi (Pixel 8, API 36). Görüntüler: `docs/screenshots/adim8-*.png`.

  | Senaryo | Rol | Sonuç |
  |---|---|---|
  | E1 Liste, sayfalama, arama, kart | `ADMIN` | "Bakımda" kartı 7, listede de 7 cihaz. Kaydırınca sonraki sayfalar geldi. Arama 1 kayıt buldu. Kategori filtresi yalnızca testle denendi |
  | E2 Ekleme, aynı etiket | `IT_STAFF` | `MOB-TEST-001` eklendi; ikinci denemede 409 mesajı çıktı, girilenler kaldı |
  | E3 Düzenleme, fatura bağı | `IT_STAFF` | Model değişti. `A-0004` aynı değerlerle kaydedildi, `INV-2025-0101` faturası kaldı |
  | E4 Konum, yaşam döngüsü | `ADMIN` | Boş bina "Bina zorunludur" verdi; yeni konum yaşam döngüsünde görüldü |
  | E5 Durum, emekliye ayırma | `IT_STAFF` | Müsait → Arızalı → Müsait → Emekli. "Vazgeç" durumu değiştirmedi; emekli cihazda düğme kapalı |
  | E6 "Cihazlarım" ve detay | `EMPLOYEE` | Yalnızca kendi cihazı; fiyat, maliyet, yaşam döngüsü ve düğme yok |
  | E7 İnternetsiz | `EMPLOYEE` | Hata ekranı; bağlantı gelince "Tekrar dene" ile liste yüklendi |
  | E8 Yatay ve 800 dp | `ADMIN` | Liste ve detay düzgün, detay iki sütun. Form bu genişliklerde yalnızca testle denendi |
  | E9 QR okutma | `ADMIN` | Sanal kameradaki `A-0001` okundu ve detay açıldı; `YOK-9999` için "Bu koda ait cihaz bulunamadı" |
  | E10 Elle yazma, izin reddi | `EMPLOYEE` | İzin reddedilince açıklama çıktı; kendi kodu (küçük harfle) açıldı, `A-0001` bulunamadı |
- **Sapmalar (ne değişti, neden):**
  - Emülatör: Bölüm 5, parolayı kullanıcının yazmasını ister. Kerem'inkini kullanıcı yazdı; diğer girişler kullanıcının
    isteğiyle repo dışındaki gizli dosyadan yapıldı. Parola çıktıya, dosyaya ve görüntüye girmedi.
  - Emülatör: E5'in "Emekli" adımı E4'ten sonraya bırakıldı, çünkü emekli cihazın konumu değiştirilemez.
  - Emülatör: `EMPLOYEE` denemesi debug, diğerleri profile sürümüyle yapıldı. Debug sürümünde form doldurulurken Android bir kez
    "yanıt vermiyor" uyarısı verdi; o sırada emülatörün belleği doluydu, işlemci baskısı %87 idi ve Android'in sistem süreci de
    takılmıştı. Profile sürümünde uyarı görülmedi.
  - Parça 5: Kamera `lib/widgets/camera_code_reader.dart` içindedir ve `lib/main.dart`'ta verilir; testte yerine sahtesi konur.
    Uygulama arka plana geçince kamerayı paket kendisi kapatır, bunun için ayrı kod yazılmadı.
  - Parça 4: Kart filtresi adresle değil `lib/providers/asset_list_request.dart` ile taşınır: `go_router`, açık sekmeye gelen
    yeni parametreyi ekrana iletmedi (T13 buldu; bölüm 9'daki "sekme durumunu korur" riski).
  - Parça 4: `lib/providers/asset_timeline_provider.dart` ile `widgets/` altında `section_card.dart`, `asset_timeline_section.dart`
    ve `asset_location_action.dart` eklendi. Olay değerlerinin Türkçe adları `docs/modules/assets.md`'ye tablo olarak yazıldı.
  - Parça 3: Form `widgets/asset_form_fields.dart`, `asset_form_values.dart` ve `asset_spec_fields.dart` dosyalarına bölündü
    (300 satır kuralı). `lib/widgets/date_field.dart` eklendi. Ekleme ve değişiklikten sonra açık listenin yenilenmesi için
    `AssetRepository` değişikliği haber verir (`changes`).
  - Parça 3: IP kontrolü backend'den sıkıdır: backend deseni "abc" gibi değerleri de geçirir, mobil gerçek IPv4 / IPv6 ister.
    Kayıtlı teknik özellik tamamen silinemez, çünkü backend boş isteği "dokunma" sayar; form zorunlu alanı istemeye devam eder.
  - Parça 2: `lib/models/asset_specs.dart` eklendi; teknik alanların adı ve seçenekleri detay ile formda ortak. T06'nın form
    satırları da bu parçada yazıldı. Arama ve filtreler listeyle birlikte kayar (yatayda klavye açılınca taşmasın diye).
  - Parça 1: `lib/repositories/response_parser.dart` eklendi. JSON okuma `ReportRepository` içindeydi; üç repository'de tekrar
    yazılmasın diye ortak dosyaya alındı, `ReportRepository` de onu kullanıyor.
- **Bulunan ve düzeltilen hatalar:**
  - Emülatör (E1): Liste kaydırılmışken ana sayfadan karta dokununca yeni liste kaydırılmış açılıyor, etkin filtre görünmüyordu.
    T13 kısa listeyle çalıştığı için görmemişti. Uzun listeli test eklendi, liste artık baştan açılıyor.
  - Emülatör (E4): Konum kutusu başlığı kadar daralıyordu. Testin yazı tipi harfleri geniş çizdiği için telefon genişliğindeki
    test bunu göstermedi; test 800 dp'de yazıldı.
  - Emülatör: Aramadan cihaza girip dönünce klavye yeniden açılıyordu. Detaya giderken odak artık bırakılıyor.
  - Üçünde de önce hatayı gösteren test yazıldı, sonra kod düzeltildi ve emülatörde doğrulandı.
  - Parça 3: "Kaydet"e aynı anda iki kez dokunulunca form çöküyordu (ikinci dokunuşta hata nesnesi yoktu). T11 buldu.
    **Adım 8 günlük kaydı için not:** Gönderim kilidi vardı ve ikinci istek gitmiyordu, ama ekran "gönderilmedi" cevabını hata
    sanıp olmayan hata nesnesini okuyordu. Elle denemede kolay görülmeyecek bu durum, prompt'ta istenen "çift dokunma" testi
    sayesinde ilk çalıştırmada bulundu. Beklenti değiştirilmedi, uygulama kodu düzeltildi (`asset_form_screen.dart`, `fd22aed`).
- **Öz denetim cevapları:**

  | Soru | Cevap | Kanıt |
  |---|---|---|
  | Bölüm 7'deki her satırın testi var ve geçiyor mu? | Evet | T01-T17, 341 test |
  | Alanlar ve mesajlar backend ile karşılaştırıldı mı? | Evet | `docs/modules/assets.md`; E2'de gelen 409 mesajı aynı |
  | `EMPLOYEE` oturumunda `GET /assets` çağrılıyor mu? | Hayır | T02 (`/assets/my`), T16 (yalnızca kendi cihazlarında arar) |
  | Düzenleme `purchaseId`'yi ve değişmeyen alanları koruyor mu? | Evet | T02; E3'te fatura kaldı |
  | Emekliye ayırma onaysız istek gönderiyor mu? | Hayır | T12; E5'te "Vazgeç" |
  | 409'da girilenler kalıyor mu? | Evet | T11; E2 |
  | Liste ve formda dört durumun testi var mı? | Evet | T08, T11 |
  | 360, 599, 600, 800 dp ve %130 yazı testi var mı? | Evet | T14 |
  | Kısıtlara uyuldu mu? | Evet | `backend/` ve `database/` değişmedi; paketler `intl` ve `mobile_scanner` |
  | Doküman ile kod aynı mı? | Evet | Kart ve konum kutusu kuralı dokümana eklendi; sapmalar yukarıda |
  | Gizli bilgi veya sahte veri girdi mi? | Hayır | Demo parolası `docs/`, `lib/` ve `test/` içinde arandı, bulunmadı |
  | Kod başka bir etiketin içinde geçince yanlış cihaz açılıyor mu? | Hayır | T15 |
  | İzin reddedilince elle bulunabiliyor mu? | Evet | T16; E10 |
  | Ekrandan çıkınca ve arka planda kamera kapanıyor mu? | Gösterilmedi | Kod okununca kapandığı T16'da; arka plan paketin davranışıdır, denenmedi |
  | Denenmeyenler ayrı listelendi mi? | Evet | Aşağıda |
- **Denenmeyenler:**
  - Gerçek telefon, kâğıt etiket ve loş ışık; gerçek tablet. Yalnızca emülatör ve sanal kamera kullanıldı.
  - Uygulama arka plandayken kameranın kapanması.
  - İki kişinin aynı anda işlem yapması (durum ve konum 409'u) ve boş cihaz listesi: yalnızca otomatik test.
  - Kategori filtresi ve "Bakımda" cihazın kilitli durum düğmesi: yalnızca otomatik test.
  - Açık kalan gözlem: durum değişince detay ekranı bir kez en alta kaymış göründü; geçiş tekrarlandı, bir daha olmadı. Ekran testinde de tekrarlanmadı (2026-12-29, iki konumda).
- **Güncellenen dokümanlar:** `docs/modules/assets.md`, `docs/07-requirements-checklist.md`, `docs/prompts/PROMPT_LOG.md`, `CLAUDE.md`
