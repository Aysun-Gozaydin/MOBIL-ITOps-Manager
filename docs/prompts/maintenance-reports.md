# Prompt: Bakım ve Raporlar

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanları: `docs/modules/maintenance.md`, `docs/modules/reporting.md`

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 12

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-11. 21 ekran, 846 mobil test, 228 backend testi, CI yeşil.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow`, `ModuleBadge`, `StatusChip`, `FilterMenu`, `AppSearchBar`, `ModuleFab`, `GradientHeader`,
  `SectionCard`, `CardAction`, `ActionBar`, `showAppSheet`, `showConfirmDialog`, `SearchPicker`, `showAssetPicker`, `DateField`, `FormCard`, `SubmitButton`,
  `FormSubmitProvider`, `AppTimeline`, `AsyncView`, `SkeletonList`, `TicketRepository.fetchWorkload`, `ReportRepository`, bakım ve rapor `AppAction`'ları,
  `MaintenanceType`, `MaintenanceStatus`. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/maintenance` ve `/reports` `ComingSoonScreen` gösteriyor. Ana sayfadaki iki bakım kartı bu sayfayı açıyor, "Tümünü gör" yok. Bakım bildirimi
  cihaz detayını açıyor.
- **Backend:** Render'da canlı; gereken uçların hepsi hazır ve testli. Bulutta bakım hatırlatmaları üretilmiyor (bilinen kısıt, karar Adım 14b'de).

## 2. Amaç

BT ekibi geciken ve yaklaşan bakımı görsün, bakımı planlayıp bitirsin, maliyetini yazsın; yönetici ve BT personeli kurumun durumunu gerçek verili grafiklerden izlesin.

- **FR:** FR-37 - FR-40, FR-45 (bakım kısmı), FR-46, FR-47, FR-12 (zorunlu); FR-69, FR-74. Ortak: NFR-01 - NFR-05, NFR-09 - NFR-13
- **AC:** AC-12. Modülün kendi kriterleri: K1 - K12 (`maintenance.md`), K13 - K18 (`reporting.md`)
- **R:** R03, R05, R06, R07, R08, R09, R13, R14, R17, R27, R28

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md`, `docs/modules/reporting.md` | Tamamı. Alanlar, metinler, iş kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, hızlı işlemler (FR-74), golden kuralları |
| `docs/modules/dashboard.md`, `assets.md`, `tickets.md`, `notifications.md` | Bakıma ve rapora giden bağlantılar |
| `docs/02-functional-requirements.md` | FR-37 - FR-40, FR-46, FR-47, NFR'ler, AC-12 |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, paket listesi |
| `docs/05-ui-ux-guidelines.md` | Renk tabloları, durum renkleri, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Bakım" ve "Raporlar" yetki tabloları |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/MaintenanceController.java`, `dto/MaintenanceDtos.java` | Yollar, alan adları, doğrulama mesajları |
| `service/MaintenanceService.java`, `repository/query/MaintenanceQueryRepository.java`, `repository/query/SqlPaging.java` | `PUT` davranışı, süzgeçler, sıra |
| `controller/ReportController.java`, `repository/query/ReportQueryRepository.java` | Rapor uçları, sütun adları |
| `exception/DatabaseErrorMapper.java` | 400 ve 409 mesajları |
| `database/03_views.sql`, `04_functions.sql`, `05_triggers.sql` (repo kökünde) | Gecikme tanımı, maliyet hesabı, durum geçişleri, cihaz durumu |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- Yalnızca Adım 12. Arıza ve garanti servisi ekranlarına, form taslağına, genel aramaya, kullanıcı ekranlarına geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- Eklenen tek paket `fl_chart` 1.3.2'dir (yanında `equatable` gelir). Yeni ikon eklenmez. `fl_chart` yalnızca `lib/widgets/charts/` içinde kullanılır.
- Backend cevabında olmayan sayı çizilmez; örnek veri `lib/` altına girmez. Sahte sınıflar yalnızca `test/` altındadır, testler gerçek sunucuya istek atmaz.
- `POST /notifications/generate` ne koddan ne betikten çağrılır.
- `IT_STAFF` oturumunda `/reports/costs` çağrılmaz.
- Beklentisi değişebilecek testler yalnızca şunlardır: `/maintenance` ve `/reports` için `ComingSoonScreen` bekleyenler, ana sayfanın bakım kartları ve hızlı işlemleri,
  bakım bildiriminin hedefi. Her biri bölüm 10'a yazılır. `DateField` ve `showAssetPicker` genişlerken diğer formların testleri değişmeden geçer.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya dokümana girmez.
- **Bulutta yalnızca `MOB-TEST-002` için bakım açılır, tam 2 kayıt.** Demo parolası değiştirilmez.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve CI'ın yeşil olduğu görülür.

1. **Parça 1: Bakım modeli ve kuralları (FR-37 - FR-40)**
   1. Bölüm 3'teki backend dosyalarını iki modül dokümanıyla karşılaştır.
   2. Model, süzgeç, durum kuralları, repository.
   3. Test: T01, T02, T03, T04.
2. **Parça 2: Bakım listesi ve bağlantıları (FR-37, FR-12, FR-45)**
   1. Liste provider'ı ve ekranı, `StatusChip.maintenance`, rotalar, ana sayfa kartları ve "Tümünü gör", bildirimin hedefi.
   2. Detay rotası bu parçada salt okunur detayla açılır (T08'in bölümler kısmı); bildirim ve satır boş sayfaya gitmez.
   3. Test: T05, T06, T07 (hızlı işlem hariç), T08'in bölümler kısmı.
3. **Parça 3: Durum akışı ve form (FR-38, FR-39, FR-40, FR-74)**
   1. İşlem çubuğu, onaylar, form (yeni ve düzenle), cihaz ve talep detayındaki bağlantılar, hızlı işlem, `changes`.
   2. Golden G14; dört görüntünün her birine bak.
   3. Test: T08 - T13, T07'nin kalanı.
4. **DUR 1:** Bakım listesinin, detayının ve formunun açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız Parça 4'e geçme.
5. **Parça 4: Rapor altyapısı, Cihazlar ve Talepler sekmeleri (FR-46)**
   1. `flutter pub add fl_chart:1.3.2`; `pubspec.lock` farkında yalnızca `fl_chart` ve `equatable` olduğunu gör.
   2. Modeller, repository, provider, grafik bileşenleri, grafik renkleri, Ç1 - Ç5.
   3. Test: T14, T15, T16, T19; T17, T18 ve T20'nin bu iki sekmeyle ilgili kısmı. Golden G15.
6. **Parça 5: Bakım ve Maliyet sekmeleri, Yardım (FR-46, FR-47, FR-69)**
   1. Ç6 - Ç9, role göre sekme, Yardım soruları.
   2. Test: T17, T18, T20'nin kalanı. Golden G16.
7. **DUR 2:** Dört sekmenin açık ve koyu görüntüsünü göster. Onaysız emülatöre geçme; canlı veri bundan sonra değişir.
8. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın altındaysa **DUR** ve sor.
   Emülatör, kullanıcı Docker ve diğer Claude oturumu için "kapattım" dedikten sonra `-gpu host -dns-server 8.8.8.8` ile açılır.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`), `ahmet.yilmaz@itops.local` (`ADMIN`).
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: `uiautomator dump` → "Giriş yap" düğmesi ve parola alanı var mı bak → parola alanına dokun → listeyi yeniden al, odağın
     **parola alanında** olduğunu gör → ancak o zaman `source ~/.itops-env` ile `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz. Aynı hesapta iki giriş başarısız olursa **DUR** ve sor.
   - **"Bakım planla" ve "Kaydet"ten önce** seçili cihazın `MOB-TEST-002` olduğu ekrandan okunarak doğrulanır. Değilse betik durur.
   - **E5'te** "Tamamla"dan önce kaydın maliyetinin 100 ve "Garanti kapsamında"nın açık olduğu API'den okunur; değilse tamamlanmaz.
   - `MOB-TEST-002`'de ikiden fazla bakım görülürse veya başka cihazın kaydı değişirse **DUR** ve sor.
   - Bulunan her hata için önce testi yaz, sonra düzelt.
9. **Bitiş kontrolü (E9):** cihaz Müsait ve İyi, açık bakımı ve zimmeti yok; bakım toplamı E0'dakinden tam 2 fazla; maliyet toplamı aynı. Değilse önce bu düzeltilir.
10. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
11. **DUR 3:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 13'e geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'te sayılanlar dışında).

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/maintenance.dart`, `maintenance_filters.dart`; `lib/core/maintenance_rules.dart`; `lib/repositories/maintenance_repository.dart` |
| 2 | `lib/providers/maintenance_list_provider.dart`, `maintenance_detail_provider.dart`; `lib/screens/maintenance/`; `lib/widgets/status_chip.dart`; `lib/core/app_router.dart`, `app_menu.dart`, `permissions.dart`, `notification_target.dart`; `lib/screens/home/home_screen.dart`; `lib/main.dart` |
| 3 | `lib/screens/maintenance/`; `lib/widgets/date_field.dart`, `asset_picker_sheet.dart`; `lib/screens/assets/`, `lib/screens/tickets/`; `lib/screens/home/widgets/home_header.dart` |
| 4 | `pubspec.yaml`, `pubspec.lock`; `lib/models/reports.dart`; `lib/repositories/report_repository.dart`; `lib/providers/report_provider.dart`; `lib/widgets/charts/`; `lib/screens/reports/`; `lib/core/app_colors.dart` |
| 5 | `lib/screens/reports/`; `lib/screens/help/help_topics.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/golden/` |
| Görüntü | `docs/screenshots/adim12-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1 ve DUR 2'de görüntüler; emülatörde senaryo başına sonuç; en sonda
öz denetim cevapları ve denenmeyenler.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K18; AC-12
- **Otomatik testler:** T01 - T20, G14 - G16. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-37 | K1, K2, K3 | T01, T03, T06 | E1 |
| FR-38 | K4 | T02, T10 | E2, E4 |
| FR-39, AC-12, R27 | K5, K6, K8 | T04, T08, T09, T12 | E3, E4, E5 |
| FR-40 | K5, K7 | T02, T09, T11 | E5 |
| FR-45 | K9 | T05 | E8 |
| FR-46 | K13, K15 | T14, T15, T18 | E6 |
| FR-47 | K13, K14 | T14, T16, T17, T18 | E6, E7 |
| FR-12, FR-74 | K2 | T07 | E1 |
| FR-69 | K10 | Yardım'ın hazır rol testi; yeni sorular eklenir | E8 |
| R13, R14, R17 | K10, K14 | T05, T07, T16, T17 | E6, E8 |
| NFR-01, NFR-02, NFR-05, NFR-09 | K1, K11, K12, K17, K18 | T06, T12, T13, T17, T20 | E1, E9 |
| NFR-03, NFR-04 | K4 | T10, T11 | E2 |
| NFR-10 - NFR-13 | K1, K15, K16 | T06, T18, T19, G14 - G16 | E6, E9 |

**Emülatörde kalıcı değişiklik:** 2 bakım kaydı (1 tamamlandı, 1 iptal), 7 durum geçmişi satırı, 8 denetim satırı. Cihaz sonunda Müsait ve İyi.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, mesajlar ve geçişler backend dosyalarıyla karşılaştırıldı mı?
- [x] `PUT` isteği yedi alanın hepsini gönderiyor mu? Hangi test bunu deniyor?
- [x] Kartların sayısı açılan listelerin toplamıyla aynı mı? Emülatördeki sayılar kaç?
- [x] Gün sınırı telefonun gününe göre mi hesaplanıyor? (Beklenen: hayır, UTC)
- [x] Kapanan kayıtta herhangi bir işlem düğmesi var mı? (Beklenen: hayır)
- [x] `lib/` altında elle yazılmış grafik verisi var mı? (Beklenen: hayır)
- [x] Emülatörde okunan grafik değerleri API cevabıyla aynı mı?
- [x] `IT_STAFF` oturumunda `/reports/costs` isteği gidiyor mu? (Beklenen: hayır)
- [x] Her grafiğin değeri renk ve dokunma olmadan okunabiliyor mu?
- [x] Grafik renkleri iki temanın gerçek yüzeyinde ölçüldü mü?
- [x] Cihaz, talep, zimmet ve bildirim testleri bölüm 4'te sayılanlar dışında değişmeden geçti mi?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] `MOB-TEST-002` Müsait ve İyi mi, bakım sayısı tam 2 mi, maliyet toplamı değişmedi mi?
- [x] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [x] İki modül dokümanı ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| `PUT` gönderilmeyen alanı siler | Maliyet veya açıklama kaybolur | Form kaydı yeniden okur, bütün alanlar gider; T02, T11 |
| Telefon ile sunucunun günü farklı | Kart 9, liste 10 gösterir | UTC gün; T03 |
| Maliyet girilmeden tamamlanır | Sonradan eklenemez | Onayda uyarı ve "Önce bilgileri gir"; T09 |
| Arızalı cihaz iptalden sonra "Müsait" görünür | Bozuk cihaz zimmetlenebilir | İptal onayında uyarı; T09 |
| Emülatörde yanlış cihaza bakım açılır | Gerçek demo kaydı değişir, silinemez | Kayıttan önce etiket doğrulanır (bölüm 5, madde 8) |
| B1 maliyet raporunu değiştirir | Demo rakamları bozulur | Garanti kapsamında kaydedilir; E7'de toplam karşılaştırılır |
| `fl_chart` yazıları %130'da taşar | Etiket kesilir | Ad ve değer Flutter yazısıdır, paket yalnızca çubuk çizer; T20 |
| `fl_chart` ekran okuyucuya bilgi vermez | Grafik okunmaz | Çizim gizlenir, satırlar etiketlenir; T18 |
| Yatay çubuk (`rotationQuarterTurns`) satırlarla hizalanmaz | Çubuk yanlış adın yanında görünür | Satır yüksekliği tek değişkenden gelir; G15'e bakılır |
| Golden yalnızca bu Mac'te aynı çıkar | CI kırmızı olur | Golden testleri CI'da çalışmaz (mevcut düzen) |
| Takvim: Adım 12'nin günü 28 Aralık | Adım 13 kayar | Kayarsa docs/07'deki risk kuralı uygulanır; A katmanı ertelenmez |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-28. `b4987df` (dokümanlar), `e1c2f34` (model, kurallar, uçlar), `a70998c` (liste, detay), `8e15d1f` (durum akışı,
  form), `8a73a60` (son satır payı), `36ccc85` (rapor altyapısı, iki sekme), `d2bb99c` (Bakım ve Maliyet, Yardım), `8cc16e9` (özet kutuları) ve kapanış commit'i.
- **Test sonucu:** 1024 test geçti (76 golden), analiz 0 sorun. `8cc16e9` CI'da yeşildi (mobil 947, backend 228).

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol; 2026-12-28)

| No | Sonuç |
|---|---|
| E0 | `MOB-TEST-002` Müsait ve İyi, bakımı yok; bakım 101, bakım maliyeti 106.050 ₺, talep 159, zimmet 204, cihaz 151 |
| E1 | Geçti; geciken 9 ve yaklaşan 8, kart ile liste aynı; sekiz durum süzgecinin toplamı API ile aynı (26, 9, 8, 19, 4, 3, 74, 1); "Bana atanan" 5; sonraki sayfalar geldi; son satır düğmenin altında kalmadı |
| E2 | Geçti; boş formda kayıt oluşmadı. **İki hata bulundu** (aşağıda), düzeltilip baştan denendi. B1 = #200 |
| E3 | Geçti; cihaz "Bakımda" oldu, cihaz ekranı ve ana sayfa (7 → 8) kendiliğinden yenilendi |
| E4 | Geçti; B2 = #201, "Başlat" reddedildi ("Bu cihazda zaten açık ... bir bakım var"), iptalden sonra cihaz "Bakımda" kaldı |
| E5 | Geçti; maliyetsiz tamamlama uyarısı göründü; 100 ₺, garanti ve parça kaydedildi; tamamlanınca cihaz "Müsait", kayıtta işlem düğmesi yok |
| E6 | Geçti; üç sekmenin değerleri API ile aynı, "Maliyet" yok; Ç4'te Ekim'e dokununca "19 açılan, 16 çözülen", tablo görünümü aynı değerlerle |
| E7 | Geçti; 106.050 ₺ ve 4.398.400,50 ₺ E0 ile aynı, yani B1 rapora girmedi; Ç9 satırı PC-0050 detayını açtı |
| E8 | Geçti; "Bakım gecikti: A-0009" bildirimi bakım #6'yı açtı, geri dönüldü; çalışanda bakım ve rapor yok |
| E9 | Kısmen: internetsiz liste ve form gönderimi, koyu tema, 800 dp ve yatay görüldü. **İnternetsiz durum değiştirme denenmedi** (aşağıda). Bitiş: cihaz Müsait ve İyi, bakım 103, diğer toplamlar E0 ile aynı; geçmiş B1'de 5, B2'de 2 satır |

**Bulunan ve düzeltilen hatalar (E2)**

| Hata | Neden | Düzeltme |
|---|---|---|
| Tarih seçilince "Planlanan tarih zorunludur" yazısı kalıyordu | `DateField` seçimden sonra yeniden denetlenmiyordu | `autovalidateMode: onUserInteraction`; önce kırmızı test yazıldı. Cihaz formundaki tarihler de aynı bileşeni kullanır |
| Sorumlu satırında "2 açık bakım" yazıyordu, oysa kişinin 5 açık bakımı vardı | Backend yalnızca devam eden ve bekleyenleri sayıyor, planlananları saymıyor | Metin "süren bakım" oldu; testin beklentisi bilerek değişti (yanlış olan metindi) |

**Parça 1-3 sapmaları (2026-12-28)**

| Konu | Prompt'ta | Yapılan | Neden |
|---|---|---|---|
| Golden G14 | Liste ve detay, telefon, 4 görüntü | Liste, detay ve form; telefon ve tablet, 12 görüntü | Ortak golden aracı tableti de çizer; form DUR 1'de gösterilecekti |
| Ortak alanlar | Hazır bileşen kullanılır | `PickerField` ve `ConditionField` zimmet klasöründen `lib/widgets/`'a taşındı, ikincisi `ChoiceField` oldu | Bakım formu da aynı alanları kullanıyor |
| İş yükü modeli | Belirtilmedi | `StaffWorkload.openMaintenance` eklendi (backend zaten gönderiyor) | Sorumlu seçerken süren (devam eden ve bekleyen) bakım sayısı görünür |
| Tamamlama onayı | İki düğme | Üçüncü düğme "Vazgeç" | Diğer onaylarla aynı çıkış yolu |
| Form dosyası | En fazla 300 satır | `maintenance_form.dart` 314 satır, üç yardımcı dosyaya bölündükten sonra | Kalan kısım tek formun durumu; daha fazla bölmek okumayı zorlaştırıyordu |
| Talepte "Bakım planla" | Yeri yazmıyordu | "İşlemler" panelinde değil, "Bilgiler"in altında ayrı "Bakım" bölümünde | Panelin testi (Adım 9) değişmeden geçmeliydi |
| Son satır ve yüzen düğme | Belirtilmedi | `PagedListView` payı gezinme çubuğu boşluğuna eklendi; `list_fab_clearance_test` (dört liste) ve 2 golden | DUR 1'de bulundu: zimmet ve bakımda son satır düğmenin altında kalıyordu |

**Parça 4-5 sapmaları (2026-12-28)**

| Konu | Prompt'ta | Yapılan | Neden |
|---|---|---|---|
| Ç4'te dokunma | Sütunun üstünde kutu | Değer grafiğin altında normal yazıyla çıkar; dokunma alanı ayın bütün sütunu | `fl_chart` kutusu yazı boyutuyla büyümez, ekran okuyucu okuyamaz |
| Yatay çubuklar | Tek grafik, satır yüksekliği tek değişkenden | Her satır kendi `BarChart`'ını taşır, üst sınır ortaktır | İki satıra inen adlarda çubuk kaymaz |
| Büyük yazı | Belirtilmedi | Yazı %115'ten büyükse çubuk adın altına iner | %130'da ad sütunu kelimeyi bölüyordu |
| Golden G15, G16 | 6 görüntü | 10 görüntü: Bakım sekmesi ve Maliyet'in telefonu eklendi | DUR 2'de dört sekme gösterilecek |
| Özet satırı | Düz metin | Ana sayfa kartlarının dilinde 2-3 özet kutusu (`report_kpis.dart`), ek istek yok | DUR 2'de kullanıcı isteği |
| Yardım | 5 soru | 5 soru; `help_screen_test` listesine eklendi | Bölüm 7'deki "yeni sorular eklenir" |

Yeni bölüm ve hızlı işlem yüzünden ana sayfa, cihaz ve talep detayının golden görüntüleri yenilendi. Beklentisi değişen testler: bakım bildiriminin hedefi (`notification_text_test`), "Tümünü gör" ve hızlı işlem listesi (`home_premium_test`).

**Emülatör sapmaları**

| Konu | Prompt'ta | Yapılan | Neden |
|---|---|---|---|
| E9, internetsiz yazma | Durum değiştirme | Planlama formunun gönderimi; kayıt oluşmadı, girilen bilgiler korundu | Açık test bakımı kalmamıştı; başka cihazın kaydına dokunulmadı. Durum değiştirmenin hatası yalnızca testli |
| Kayıt adları | "MOB-TEST Bakım 1" | "MOB-TEST Bakim 1" | Deneme aracı Türkçe harf yazamıyor |

- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (T01 - T20, G14 - G16).
  - Alanlar, mesajlar ve geçişler backend ile karşılaştırıldı mı? Evet; iş yükü sayısının anlamı ancak emülatörde fark edildi.
  - `PUT` yedi alanı gönderiyor mu? Evet (T02, T11); E5'te açıklama ve sorumlu korundu.
  - Kart sayıları listelerle aynı mı? Evet, 9 ve 8 (E1). Gün sınırı telefonun günü mü? Hayır, UTC (T03).
  - Kapanan kayıtta işlem var mı? Hayır (E4, E5).
  - Elle yazılmış grafik verisi var mı? Hayır; `lib/screens/reports` ve `lib/widgets/charts` tarandı. Değerler API ile aynı mı? Evet (E6, E7).
  - `IT_STAFF` oturumunda `/reports/costs` isteği gidiyor mu? Hayır (T16, T17); emülatörde sekme yok, ağ trafiği ayrıca izlenmedi.
  - Değerler renk ve dokunma olmadan okunuyor mu? Evet; Ç4'te tablo görünümüyle (T18, E6). Renkler iki temada ölçüldü mü? Evet (T19).
  - Önceki modüllerin testleri değişmeden geçti mi? Yalnızca yukarıda sayılan beklentiler değişti.
  - `backend/` veya `database/` değişti mi? Hayır.
  - Cihaz, kayıt sayısı ve maliyet toplamı beklenen gibi mi? Evet (E9). Parola doğrulanmadan gönderildi mi? Hayır.
  - Modül dokümanları ile kod aynı mı? Evet, farklar yukarıda.
- **Denenmeyenler:** internetsiz durum değiştirme, talebe bağlı bakım, zimmetli cihazın bakımdan "Zimmetli"ye dönmesi, arızalı cihazın "Müsait" olması,
  %130 yazı (hepsi testli); gerçek telefon, ekran okuyucu.
- **Kalıcı kayıtlar:** bakım #200 (Tamamlandı) ve #201 (İptal edildi).
- **Güncellenen dokümanlar:** `07`, `modules/maintenance.md`, `PROMPT_LOG.md`, `CLAUDE.md`.
