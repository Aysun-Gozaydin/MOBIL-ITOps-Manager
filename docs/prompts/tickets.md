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

- [ ] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [ ] Alan adları, sınırlar, mesajlar ve durum geçişleri backend dosyalarıyla karşılaştırıldı mı?
- [ ] `EMPLOYEE` isteğinde `priority` anahtarı var mı? `workload` veya `/assets` çağrılıyor mu? (Beklenen: hayır)
- [ ] Beş ana sayfa kartının sayısı açtığı listenin toplamıyla aynı mı? Emülatördeki sayılar kaç?
- [ ] Uzun çözüm notundan sonra kapanış notu kesiliyor mu? (Beklenen: hayır; T03)
- [ ] Açıklama boşken çözme veya kapatma isteği gidiyor mu? (Beklenen: hayır)
- [ ] Yorum silme onaysız istek gönderiyor mu? (Beklenen: hayır)
- [ ] Cihaz listesinin testleri, ortak provider'a geçince beklentisi değişmeden geçti mi?
- [ ] Yeni renk çiftlerinin en düşük kontrastı kaç?
- [ ] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [ ] `docs/modules/tickets.md` ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [ ] Bulutta `MOB-TEST` dışında bir talep değişti mi? (Beklenen: hayır)
- [ ] Gizli bilgi veya sahte veri `lib/`, `test/` ve görüntülere girdi mi? (Beklenen: hayır)
- [ ] Denenmeyenler ayrı listelendi mi?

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

_İş bitince doldurulur._

- **Tarih ve commit'ler:**
- **Test sonucu:**
- **Sapmalar (ne değişti, neden):**
- **Bulunan ve düzeltilen hatalar:**
- **Öz denetim cevapları:**
- **Denenmeyenler:**
- **Güncellenen dokümanlar:**
