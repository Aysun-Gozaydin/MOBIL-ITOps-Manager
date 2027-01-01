# Prompt: Bildirimler, Profil ve Ayarlar

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanları: `docs/modules/notifications.md`, `docs/modules/profile-settings.md`

**Durum:** Onaylandı · **Tarih:** 2026-12-27 · **Adım:** 11

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-10, geri tuşu ve liste düzeltmeleri. 18 ekran, 741 mobil test, CI yeşil.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow` (sola kaydırma işlemi dahil), `ModuleBadge`, `StatusChip`, `showAppSheet`,
  `showUndoMessage`, `showConfirmDialog`, `SectionCard`, `CardAction`, `GradientHeader`, `InitialsAvatar`, `AppIllustration`,
  `NotificationBadgeProvider`, `SettingsProvider`, `ChangePasswordScreen`, iki tema, bildirim ve profil `AppAction`'ları. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/notifications`, `/profile` ve `/settings` `ComingSoonScreen` gösteriyor. Uygulama yalnızca telefonun temasını izliyor. Parola
  değiştirme ve çıkış "Diğer" sayfasında.
- **Backend:** Render'da canlı; gereken uçların hepsi hazır ve testli.

## 2. Amaç

Kullanıcı kendisini ilgilendiren olayları görüp ilgili kayda gitsin, bildirimlerini okundu yapsın ve silsin; telefonunu güncellesin, temasını seçsin.

- **FR:** FR-41 - FR-45, FR-53, FR-54 (zorunlu); FR-05, FR-08, FR-68 - FR-70'in girişleri. Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** AC-22. Modülün kendi kriterleri: K1 - K10 ve K18 (`notifications.md`), K11 - K17 (`profile-settings.md`)
- **R:** R03, R05, R06, R07, R08, R13, R14, R17

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/notifications.md`, `docs/modules/profile-settings.md` | Tamamı. Alanlar, metinler, iş kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, P6 (kaydırma), iş kuralı 4 ("Geri al"), golden kuralları |
| `docs/modules/dashboard.md` | Rozet kuralları (iş kuralı 3 - 6), "Diğer" sayfası |
| `docs/modules/auth.md` | Parola ekranı, çıkış, oturum |
| `docs/02-functional-requirements.md` | FR-41 - FR-45, FR-53, FR-54, NFR'ler, AC-22 |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, telefonda saklanan veriler |
| `docs/05-ui-ux-guidelines.md` | Renk tablosu, geri bildirim, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Bildirimler" ve "Kullanıcı, rol ve profil" yetki tabloları |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/NotificationController.java`, `dto/NotificationDtos.java` | Yollar, alan adları |
| `service/NotificationService.java`, `repository/query/NotificationQueryRepository.java` | Okundu ve silme kuralları, sıra |
| `controller/AuthController.java`, `service/AuthService.java` | `PUT /auth/me`, parola hatası |
| `dto/ProfileUpdateRequest.java`, `dto/UserResponse.java`, `dto/EmployeeResponse.java` | Alanlar, 30 karakter sınırı, `departmentName` |
| `database/04_functions.sql`, `database/05_triggers.sql` (repo kökünde) | Bildirim metinlerinin biçimi |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- Yalnızca Adım 11. Bakım, rapor ve kullanıcı ekranlarına, çevrimdışı okumaya geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- Yeni paket ve yeni ikon eklenmez.
- `POST /notifications/generate` ne koddan ne betikten çağrılır.
- Bildirimin `message` alanı ekranda doğrudan gösterilmez; `notificationText()` kullanılır.
- `AppListRow` ve `PagedListProvider` genişlerken cihaz, talep ve zimmet listelerinin testlerinde hiçbir beklenti değişmez.
- Beklentisi değişebilecek testler yalnızca şunlardır: "Diğer" sayfasındaki parola ve çıkış düğmelerini arayanlar, üç `ComingSoonScreen`
  sayfasını bekleyenler, Yardım'ın parola cevabı ve cihaz detayının 403 görünümü. Her biri bölüm 10'a yazılır.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır. Testler gerçek sunucuya istek atmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token, parola ve gerçek telefon numarası koda, çıktıya, teste veya dokümana girmez.
- Bulutta yalnızca üç demo hesabının kendi bildirimleri ve demo `EMPLOYEE`'nin telefonu değişir. **Demo parolası değiştirilmez.**

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve
CI'ın yeşil olduğu görülür.

1. **Parça 1: Model, metin, hedef, repository (FR-41 - FR-45)**
   1. Bölüm 3'teki backend dosyalarını iki modül dokümanıyla karşılaştır.
   2. `app_notification.dart`, iki enum, `notification_text.dart`, `notification_target.dart`, dört yeni uç.
   3. Test: T01, T02, T03, T04.
2. **Parça 2: Bildirim listesi ve okundu (FR-41, FR-42, FR-43, FR-45)**
   1. `PagedListProvider`'a satır değiştirme, çıkarma ve geri koyma; `AppListRow`'a okunmamış görünümü ve satır menüsü.
   2. Liste provider'ı, ekran, filtre, tümünü okundu yapma, rozet, `/notifications` rotası; cihaz detayının 403 görünümü.
   3. Test: T07 (silme hariç), T08, T09, T10, T12, T13.
3. **Parça 3: Silme ve "Geri al" (FR-44)**
   1. Geciken silme isteği (uygulama arka plana geçince veya kapanınca hemen gider), kaydırma ve menü, hatada geri koyma, sonraki sayfanın hesabı.
   2. Golden G11; dört görüntünün her birine bak.
   3. Test: T05, T06, T11, T23, T07'nin silme kısmı.
4. **DUR 1:** Bildirim listesinin açık ve koyu telefon görüntüsünü, "Geri al" mesajını, test sayısını ve sapmaları göster. Onaysız Parça 4'e geçme.
5. **Parça 4: Tema ve Ayarlar (FR-54, FR-08, FR-68 - FR-70)**
   1. `SettingsStorage` ve `SettingsProvider`'a tema; `main.dart`; Ayarlar ekranı.
   2. Test: T16, T19; T20'nin çıkış, T21'in geçiş, T22'nin Ayarlar kısmı.
   3. "Diğer"deki çıkış düğmesi bu parçada, parola düğmesi Parça 5'te kalkar; ara commit'te hiçbir işlev erişilemez olmaz.
6. **Parça 5: Profil (FR-53, FR-05, FR-69)**
   1. `updatePhone`, tek çalışan isteği, Profil ekranı, telefon paneli, "Diğer" sayfasının kartı, Yardım soruları.
   2. Golden G12, G13; sekiz görüntünün her birine bak.
   3. Test: T14, T15, T17, T18; T20, T21 ve T22'nin kalanı.
7. **DUR 2:** Profil, telefon paneli ve Ayarlar'ın açık ve koyu görüntüsünü göster. Onaysız emülatöre geçme; canlı veri bundan sonra değişir.
8. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın
   altındaysa **DUR** ve sor. Emülatör `-gpu host -dns-server 8.8.8.8` ile açılır.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`),
     `ahmet.yilmaz@itops.local` (`ADMIN`).
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: `uiautomator dump` → "Giriş yap" düğmesi ve parola alanı var mı bak → parola alanına
     dokun → listeyi yeniden al, odağın **parola alanında** olduğunu gör → ancak o zaman `source ~/.itops-env` ile
     `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz. Aynı hesapta iki giriş başarısız
     olursa **DUR** ve sor.
   - **E7'de** parola ekranına gerçek parola **yazılmaz**: üç alana da uydurma değerler girilir ("Mevcut parola hatalı" beklenir).
   - **E3'te** silinecek bildirimin #309 talebine ait olduğu, silmeden önce API'den okunarak doğrulanır. Birden fazla bildirim eksilirse **DUR** ve sor.
   - **E6'da** telefonun eski değeri betiğin belleğinde tutulur, yazdırılmaz; eski değer geri yazılmadan sonraki senaryoya geçilmez.
   - Bulunan her hata için önce testi yaz, sonra düzelt.
9. **Bitiş kontrolü (E9):** telefon eski değerinde, demo parolasıyla giriş yapılabiliyor, yalnızca bir bildirim silinmiş. Değilse önce bu düzeltilir.
10. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
11. **DUR 3:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 12'ye geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'te sayılanlar dışında).

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/app_notification.dart`, `enums.dart`; `lib/core/notification_text.dart`, `notification_target.dart`; `lib/repositories/notification_repository.dart` |
| 2 | `lib/providers/notification_list_provider.dart`, `notification_badge_provider.dart`, `paged_list_provider.dart`; `lib/screens/notifications/`; `lib/widgets/app_list_row.dart`; `lib/screens/assets/asset_detail_screen.dart`; `lib/core/app_router.dart`; `lib/main.dart` |
| 3 | `lib/providers/notification_list_provider.dart`; `lib/screens/notifications/`; `lib/widgets/app_list_row.dart` |
| 4 | `lib/services/settings_storage.dart`; `lib/providers/settings_provider.dart`; `lib/main.dart`; `lib/screens/settings/settings_screen.dart`; `lib/screens/more/more_screen.dart` |
| 5 | `lib/screens/profile/`; `lib/repositories/auth_repository.dart`, `employee_repository.dart`; `lib/providers/auth_provider.dart`; `lib/models/user.dart`; `lib/core/validators.dart`; `lib/screens/help/help_topics.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/golden/` |
| Görüntü | `docs/screenshots/adim11-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1 ve DUR 2'de görüntüler; emülatörde
senaryo başına sonuç; en sonda öz denetim cevapları ve denenmeyenler.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K18; AC-22
- **Otomatik testler:** T01 - T23, G11 - G13. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-41 | K1, K2, K3 | T01, T02, T04, T08 | E1, E4 |
| FR-42 | K5 | T07 | E1, E3 |
| FR-43 | K4, K5 | T04, T07, T09, T10 | E1, E3 |
| FR-44, R03 | K6, K7, K8, K18 | T04, T05, T06, T11, T23 | E3, E5 |
| FR-45 | K4, K9 | T03, T09, T12 | E1, E2, E4 |
| FR-53 | K11, K12 | T14, T15, T17, T18 | E6 |
| FR-54 | K13, K14, AC-22 | T16, T19 | E8 |
| FR-05, FR-08 | K15 | T20 | E7, E8 |
| FR-68 - FR-70 | K16 | T21 | E8 |
| R13, R14, R17 | K1, K11 | T03, T08, T17 | E1, E4 |
| NFR-01, NFR-02, NFR-05, NFR-09 - NFR-13 | K2, K8, K10, K17 | T06, T08, T13, T22, G11 - G13 | E4, E5, E8 |
| NFR-03, NFR-04 | K3, K12 | T02, T15, T18 | E1, E6 |
| NFR-08 | K5, K6 | T05, T10, T11 | E3 |

**Emülatörde kalıcı değişiklik:** bir bildirim silinir, okunan bildirimler okundu kalır. Telefon eski değerine döner, parola hiç değişmez. Başarılı
parola değişimi yalnızca otomatik testle (T20) doğrulanır.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, metin biçimleri ve kurallar backend dosyalarıyla karşılaştırıldı mı?
- [x] "OPEN", "IN_PROGRESS" gibi ham ad, ISO tarih veya "gün kaldı" herhangi bir satırda görünüyor mu? (Beklenen: hayır)
- [x] Talep başlığı metin düzenlemesinden etkileniyor mu? (Beklenen: hayır)
- [x] "Geri al"dan sonra silme isteği gidiyor mu? (Beklenen: hayır)
- [x] 6 saniye dolmadan uygulama kapatılınca silme isteği hemen ve bir kez gidiyor mu?
- [x] Silme başarısız olunca kullanıcı bunu görüyor mu?
- [x] Silmeden sonra kaydırınca atlanan bildirim var mı? (Beklenen: hayır)
- [x] Rozet sayısı listedeki okunmamış sayısıyla aynı mı? Emülatördeki sayılar kaç?
- [x] `PUT /auth/me` isteğinde `phone` her zaman var mı?
- [x] Telefon kaydedilince panel kapalı ve Profil açık kalıyor mu?
- [x] Koyu tema, uygulama kapatılıp açılınca ilk kareden itibaren sürüyor mu?
- [x] Cihaz, talep ve zimmet listelerinin testleri beklentisi değişmeden geçti mi?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] İki modül dokümanı ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] Demo `EMPLOYEE`'nin telefonu eski değerinde mi, demo parolası geçerli mi, silinen bildirim bir mi? (Beklenen: evet; evet; evet)
- [x] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [x] Gizli bilgi, gerçek telefon veya sahte veri `lib/`, `test/` ve dokümanlara girdi mi? (Beklenen: hayır)
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Silinen kayıt sunucudaki sayfaları kaydırır | Bir bildirim hiç görünmez | Sonraki sayfa kayıt sayısından hesaplanır; T06 |
| Uygulama 6 saniye dolmadan arka plana geçer veya kapanır | Silme kaybolur, bildirim geri gelir | Bekleyen istek `onHide` ve `onDetach` anında hemen gönderilir (iş kuralı 10); T23, E3 |
| Aynı silme iki kez gönderilir (arka plan ve süre) | Gereksiz istek, 404 | Gönderilen istek bekleyenlerden çıkarılır; T23 |
| İstek yoldayken Android süreci öldürür | Silme ulaşmayabilir | Bilinen sınır; bildirim sonraki açılışta görünür, yanlış "silindi" kaydı oluşmaz |
| Bekleyen silme sırasında liste yenilenir | Silinen satır yeniden belirir | Bekleyen numara gelen listeden çıkarılır; T05 |
| Aynı `Dismissible` satır ağaçta kalır | Flutter hata verir | Satır, kaydırma bitince listeden çıkarılır; T11 |
| Metin biçimi backend'de değişir | Ham metin görünür | Tutmayan biçim aynen gösterilir; T02 biçimleri SQL'den alır |
| Metin düzenleme talep başlığını bozar | Kullanıcının yazısı değişir | Düzenleme türe göre yapılır; T02 |
| Telefon güncellenince yönlendirici yığını yeniden kurar | Kapanan panel geri gelir (parola ekranında oldu) | Önce panel kapanır, sonra oturum güncellenir; T18 |
| `phone` alanı gönderilmez | Backend telefonu siler | T14 gövdeyi birebir karşılaştırır |
| Tema sonradan okunur | Açılışta beyaz parlama | `main` içinde ilk kareden önce okunur; T19, E8 |
| Tema değişince yönlendirici yeniden kurulur | Açık ekran kaybolur | Yönlendirici tercihleri dinlemez; T19 |
| `AppListRow` ve `PagedListProvider` değişir | Üç liste geriler | Mevcut testler değişmeden geçer |
| Rozet cevabı geç gelir | Eski sayı yazılır | İstek sırası korunur; T07 |
| Denemede başka bildirim silinir | Demo verisi eksilir | Numara API'den doğrulanır; E3, E9 |
| Deneme telefon geri yazılmadan kesilir | Demo profili bozulur | E6 bitmeden ilerlenmez; E9 |
| Render uykuda | İlk istek 75 sn sürebilir | Denemeden önce sunucu uyandırılır |
| Emülatörde yazılan metin bozulur (Adım 10'da oldu) | Yanlış telefon yazılır | `-gpu host`; alan geri okunur, sonuç API'den karşılaştırılır |
| 28 Aralık'a sığmaz | Adım 12 kayar | Parça 1-5 önce biter; yeni Yardım soruları ve Ayarlar'daki tanıtım satırı ertelenebilir, ertelenirse yazılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-27 ve 28. `3bc28da` (dokümanlar), `46c0c49` (model, metin, uçlar), `86d77a3` (liste, okundu, rozet), `469c612`
  (silme, "Geri al"), `54acbe8` (DUR 1 rötuşları), `e1d68ac` (Ayarlar, tema), `2d7dc26` (Profil, Yardım) ve kapanış commit'i.
- **Test sonucu:** 846 test geçti (52 golden), analiz 0 sorun, CI yeşil (mobil 794, backend 228). Emülatör denemesinden sonra kod değişmedi.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol; 2026-12-28)

| No | Sonuç |
|---|---|
| E0 | Toplam / okunmamış: çalışan 12 / 6, BT 25 / 4, yönetici 6 / 6. Telefon yalnızca bellekte tutuldu |
| E1 | Geçti; rozet 6, liste Türkçe; #309 bildirimi talebi açtı, dönünce rozet 5, sunucuda da 5 |
| E2 | Geçti; "Bu cihaz şu anda size zimmetli değil." ve "Geri dön" |
| E3 | Geçti, sırası değişti (aşağıda). Süre dolunca 1651 sunucudan silindi; "Geri al"dan 8,5 sn sonra kayıt sunucuda ve satır aynı yerde; "Vazgeç" sayıyı değiştirmedi, onaydan sonra 0 |
| E4 | Geçti; BT'nin 25 bildirimi iki sayfada, sunucuyla aynı sırada; "Önemli" ve "Acil" etiketleri; yöneticinin tarihleri Türkçe, gün sayısı yok; bakım bildirimi cihazı açtı |
| E5 | Geçti; internetsiz silmede satır döndü ve nedeni yazdı; liste hatası "Tekrar dene" ile düzeldi |
| E6 | Geçti; geçersiz değer gönderilmedi, yeni telefon kaydedildi ve dönünce göründü, eski değer uygulamadan geri yazıldı |
| E7 | Geçti; uydurma değerlerle "Mevcut parola hatalı" |
| E8 | Geçti; koyu tema yeniden açılışta sürdü (video kareleriyle bakıldı, beyaz parlama yok), telefon koyuyken "Açık", "Sistem", çıkıştan sonra aynı tema; 800 dp, yatay, animasyonsuz (koyu temada) |
| E9 | Geçti; telefon birebir aynı, parola geçerli, silinen bildirim bir (1651), yeni bildirim yok |

- **Sapmalar (ne değişti, neden):**
  - `assetTag` ve `readAt` modele alınmadı: ekranda kullanılmıyorlar. `notifications.md` güncellendi.
  - Yardım testinde yalnızca parola cevabı değil, **beklenen soru listesi de** değişti: dört yeni soru eklendi. Bölüm 4 bunu saymamıştı.
  - DUR 1'den sonra kullanıcının isteğiyle tarih bölümleri, göreli zaman ve satır ayracı eklendi (K19, T24).
  - `ProfileProvider` yazıldı (birim ve yenileme); dosya listesinde yoktu.
  - Bölüm 4'te sayılan diğer beklentiler planlandığı gibi değişti: "Diğer"deki iki düğme, `ComingSoonScreen`, cihaz detayının 403 görünümü.
  - **E3'ün sırası:** ekran okuma aracı "Geri al" görünürken 5 saniyeden uzun sürdü, betik düğmeye yetişemedi ve planlanan tek silme, denemenin
    başında süre dolarak gerçekleşti. İkinci bir kalıcı silme yapılmadı: "Geri al" önce internetsiz prova edildi, sonra internetle başka bir #309
    bildiriminde denendi; arka plana geçme yalnızca internetsiz denendi.
- **Bulunan ve düzeltilen hatalar:** emülatörde düzeltme gerektiren hata çıkmadı. Görüntü incelemesinde (DUR 1) filtre düğmeleri sola alındı.
- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (T01 - T24, G11 - G13).
  - Alanlar ve metin biçimleri backend ile karşılaştırıldı mı? Evet; bulutta üç rolle de görüldü.
  - Ham ad, ISO tarih veya "gün kaldı" görünüyor mu? Hayır (T02, E1, E4). Talep başlığı etkileniyor mu? Hayır (T02, E4).
  - "Geri al"dan sonra istek gidiyor mu? Hayır (T05, E3).
  - 6 saniye dolmadan uygulama kapanınca istek hemen ve bir kez gidiyor mu? Testte evet (T23). Emülatörde hemen denendiği yalnızca internetsiz görüldü.
  - Silme başarısız olunca kullanıcı görüyor mu? Evet (T05, E5). Kaydırınca atlanan var mı? Hayır (T06); E4'te silme olmadan 25'in 25'i görüldü.
  - Rozet listeyle aynı mı? Evet: çalışan 6 → 5 → 4 → 3 → 2 → 0, BT 4 → 3, yönetici 6 → 5; sunucu sayılarıyla aynı.
  - `PUT /auth/me`'de `phone` her zaman var mı? Evet (T14). Kaydedince panel kapalı, Profil açık mı? Evet (T18, E6).
  - Koyu tema ilk kareden sürüyor mu? Evet (T19, E8).
  - Cihaz, talep ve zimmet listelerinin testleri değişmeden geçti mi? Evet. `backend/` veya `database/` değişti mi? Hayır.
  - Modül dokümanları ile kod aynı mı? Evet, farklar yukarıda.
  - Telefon eski değerinde, parola geçerli, silinen bildirim bir mi? Evet (E9). Parola doğrulanmadan gönderildi mi? Hayır.
  - Gizli bilgi, gerçek telefon veya sahte veri girdi mi? Hayır; eski telefonun göründüğü görüntü repoya konmadı.
- **Denenmeyenler:** internet açıkken arka plana geçince silmenin sunucuya ulaşması (yalnızca T23), başarılı parola değişimi (yalnızca T20),
  telefonu silme, telefonsuz kullanıcı ve yazılamayan tema (testli), Ayarlar'ın internetsiz açılması (T21), %130 yazı (testli), açık temada tablet ve
  yatay (golden'da tablet var), hatırlatmanın yeniden oluşması, gerçek telefon, ekran okuyucu.
- **Kalıcı değişiklik:** 1651 silindi; çalışanın bütün, BT'nin ve yöneticinin birer bildirimi okundu oldu.
- **Güncellenen dokümanlar:** `07`, `modules/notifications.md`, `profile-settings.md`, `dashboard.md`, `design-system.md`, `03`, `PROMPT_LOG.md`, `CLAUDE.md`.
