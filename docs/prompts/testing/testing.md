# Prompt: Testler ve Test Stratejisi

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı dokümanlar: `docs/02-functional-requirements.md` (AC-01 - AC-31), `docs/03-technical-architecture.md`
> ("Sürekli entegrasyon") ve modül dokümanlarının "Test senaryoları" bölümleri. Test ayrı bir modül olmadığı için ayrı modül dokümanı yoktur.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 14 (Parça 1)

Testler her modülle birlikte yazıldı. Bu dosya, modül prompt'larına dağılmış test yaklaşımını toplar; yeni bir özellik eklenirken de bu kurallar geçerlidir.

## 1. Rol ve bağlam

Flutter ve Spring Boot bilen bir test mühendisi olarak çalışıyorsun. Uygulama 32 ekrandır ve buluttaki gerçek backend'e bağlanır. Kullanıcı testleri hocaya
anlatacak: her testin neyi koruduğu adından anlaşılmalıdır.

## 2. Amaç

Her gereksinimin en az bir testle korunması ve neyin **gerçekten denendiğinin**, neyin yalnızca otomatik testle doğrulandığının açıkça bilinmesi.

- **FR:** FR-01 - FR-63, FR-67 - FR-76 (FR-64, FR-65 ve FR-66 kapsam dışı) · **NFR:** NFR-01 - NFR-13 · **AC:** bölüm 7'deki tablo · **R:** R07, R15, R18, R22, R23

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `docs/02-functional-requirements.md` | Gereksinimler ve kabul kriterleri |
| `docs/06-authentication-authorization.md` | Rol × işlem tablosu; beklenen değerler buradan **elle** yazılır |
| `docs/modules/*.md` | "Test senaryoları": K, T, G ve E numaraları |
| `docs/modules/design-system.md` | Golden kuralları |
| `test/fakes/`, `test/golden/golden_support.dart` | Hazır sahte sunucu ve golden aracı |
| `dart_test.yaml`, `.github/workflows/ci.yml` | `golden` etiketi, GitHub'da çalışanlar |
| `backend/src/test/` | Backend testleri |

## 4. Kısıtlar

- Otomatik testler gerçek sunucuya istek atmaz. Tek istisna, elle başlatılan `integration_test`'tir (Adım 14, Parça 3).
- Sahte veri yalnızca `test/` altındadır; `lib/` altında bulunmaz.
- Test geçsin diye beklenti değiştirilmez. Davranış bilerek değiştiyse nedeni prompt'un 10. bölümüne yazılır.
- Hata düzeltirken önce hatayı gösteren kırmızı test yazılır.
- `flutter test` aynı anda iki süreçte çalıştırılmaz (`build/` içinde çakışır).
- Backend testleri yalnızca `itops_mobile_test` veritabanını kullanır.
- Test adında FR veya NFR numarası geçer. Parola ve token teste, çıktıya, görüntüye yazılmaz.

## 5. Adımlar ve onay noktaları

1. Modül dokümanındaki senaryoyu ve backend'deki kuralı oku; beklenen değeri dokümandan al, koddan üretme.
2. Bölüm 7'deki türlerden **en hızlı yakalayan** türü seç: kural ise birim, görünen davranış ise ekran, yerleşim ise golden, bağlantı ise emülatör.
3. Kodu ve testi yaz; `dart format`, `flutter analyze`, `flutter test -j 6`.
4. Golden değiştiyse yenile (`flutter test --update-goldens test/golden`) ve yenilenen **her görüntüye bak**. **DUR:** görüntüleri göster.
5. Push et, GitHub Actions'ın iki işinin de yeşil olduğunu gör.
6. Modül bitince emülatör denemesini yap (aşağıda). Planda olmayan kalıcı kayıt görülürse **DUR**.
7. Denenmeyenleri ayrı yaz.

**Emülatör denemesinin yöntemi**

| Konu | Uygulanan |
|---|---|
| Ortam | Pixel 8, Android API 36; `-gpu host`, sabit DNS; **profile** sürümü (debug sürümü bu Mac'te emülatörü takıyor); buluttaki gerçek backend |
| Kim? | Üç rol: `ADMIN`, `IT_STAFF`, `EMPLOYEE` |
| Başlangıç ve bitiş | E0'da kayıt sayıları API'den okunur, son senaryoda yeniden okunup karşılaştırılır |
| Yazma | Yalnızca planlanan kayıtlarla (o günkü adları `MOB-TEST` ile başlıyordu, bölüm 10'daki ad tablosu); başka kayda dokunulmaz |
| Doğruluk | Ekrandaki sayı ve değerler API cevabıyla karşılaştırılır |
| Koşullar | İnternetsiz, koyu tema, 800 dp, yatay, animasyonlar kapalı |
| Parola | Yalnızca giriş ekranı görüldükten sonra yazılır; çıktıya ve görüntüye girmez |
| Kanıt | `docs/screenshots/adim*-*.png` ve ilgili prompt'un 10. bölümündeki E tablosu |
| Hata bulunursa | Önce kırmızı test, sonra düzeltme, sonra emülatörde yeniden deneme |

Silinemeyen kayıt bırakabilecek ret denemeleri, kontrol telefondaysa internet kapalıyken yapılır (örnek: benzer kategori adı).

## 6. Beklenen çıktı biçimi

| Ne? | Nerede? |
|---|---|
| Birim ve ekran testleri | `test/`, `lib/` ile aynı klasör yapısında |
| Golden testleri ve görüntüleri | `test/golden/screens_test.dart`, `test/golden/component_board_test.dart`, `test/golden/images/` |
| Backend testleri | `backend/src/test/java/com/itops/manager/` |
| Uçtan uca test | `integration_test/`, `test_driver/`, `tool/integration_test.sh`, `tool/local_run/` (emülatörsüz prova) |
| Emülatör sonuçları | Modül prompt'unun 10. bölümü, `docs/screenshots/` |

Sohbette: test sayısı, geçen ve kalan, CI sonucu, denenmeyenler.

## 7. Kabul kriterleri ve test planı

### Test türleri ve sayıları

2026-12-31'de komut çıktısından alındı.

| Tür | Neyi yakalar? | Nerede | Sayı | Ne zaman |
|---|---|---|---|---|
| Birim | Kurallar, yetki tablosu, JSON okuma, istek adresi ve gövdesi, provider durumları, hata çevirme | `test/core` 189, `models` 72, `repositories` 80, `providers` 91, `services` 34 | 466 | Her commit'ten önce; her push'ta CI |
| Bileşen | Ortak widget'lar: dört durum, sayfalı liste, etiketler, grafikler | `test/widgets` | 58 | Aynı |
| Ekran | Kullanıcının gördüğü ve yaptığı: rol, düğme, form hatası, onay, internetsizlik, 360 / 800 dp, %130 yazı | `test/screens` | 751 | Aynı |
| Erişilebilirlik | Dokunma alanı, etiket, kontrast, öğe türü, çift okuma (T01); %130 ve %200 yazıda taşma (T02) | `test/accessibility` | 414 | Her commit'ten önce; her push'ta CI (82 piksel kontrastı testi yalnızca bu Mac'te) |
| Golden | Görünümün istenmeden değişmesi | `test/golden` | 110 görüntü, 33 sahne | Yalnızca bu Mac'te, push'tan önce |
| Uçtan uca testin yazma bekçisi | İzinsiz veya fazla yazma isteğinin buluta gitmesi | `test/integration_support` | 12 | Aynı |
| **Mobil toplam** | | 115 dosya | **1811** | CI'da `golden` etiketi hariç 1619 |
| Backend birim | Servis kuralları, JWT, hata çevirme, açılışta üretim | `service`, `security`, `exception`, `config` | 80 | Her push'ta CI |
| Backend web katmanı | Token, rol ve doğrulama cevapları | `controller` | 33 | Aynı |
| Backend entegrasyon | Gerçek PostgreSQL ile bütün akış, trigger ve kısıtlar | `integration` ve açılış testi | 139 | Aynı |
| **Backend toplam** | | | **252** | |
| Uçtan uca (`integration_test`) | Gerçek uygulama ve gerçek backend, üç rol | `integration_test/` | 4 senaryo: üç rol (I1 - I5) ve AC-15 | Emülatörde bulutla geçti (2026-12-29): üç rol arka arkaya iki kez, AC-15 bir kez. Elle başlatılır, CI'da çalışmaz |
| Emülatör senaryosu | Bulut, kamera, klavye, çentik, gerçek veri | Adım 6-13, E numaraları | Prompt'ların 10. bölümünde | Her modülün sonunda |

`test/core` içindeki rota testleri uygulamayı da açar; tablo klasöre göre sayar.

**Ekran testleri nasıl çalışır?** Uygulama gerçek router, provider ve repository koduyla açılır; yalnızca en alttaki HTTP cevabı sahtedir. Böylece yanlış adres, eksik
alan veya yanlış rol yönlendirmesi de ekran testinde yakalanır.

**Yetki iki tarafta denenir:** `test/core/permissions_test.dart` mobil tabloyu, `PermissionMatrixIntegrationTest` backend'i (59 işlem × 3 rol) denetler. Beklenen değerler
ikisinde de `docs/06`'dan elle yazılmıştır.

### Erişilebilirlik nasıl denetlenir?

`test/accessibility/checked_screens.dart` 32 ekranın 31'ini 41 sahnede açar (roller, rapor sekmeleri, form hatası ve çevrimdışı liste ayrı sahnedir). Açılış ekranı kendi testindedir, çünkü yalnızca sunucu
beklenirken görünür. Her sahnede beklenen adrese gelindiği de denetlenir.

- **T01, açık ve koyu tema:** Flutter'ın üç kılavuzu (48 dp dokunma alanı, etiket, 4,5:1 kontrast) ve kendi iki kuralımız: dokunulan her öğenin türü (düğme, yazı alanı ...) söylenir,
  aynı yazı iki kez okunmaz. Uzun görünümde açılır; kaydırınca görünen kısım da denetlenir.
- **Kontrast yalnızca bu Mac'te:** kılavuz çizilen pikselleri ölçer; Linux küçük yazının kenarını farklı yumuşattığı için ilk push'ta 19 test CI'da kaldı. `contrast_test.dart` bu yüzden
  `golden` etiketi taşır. Tasarımın renk çiftleri (`app_theme_test.dart`) CI'da denetlenmeye devam eder.
- **T02:** %130 ve %200 yazı; 360 dp, sayfanın tamamı ve yatay.
- **Bilinen istisna:** arama çubuğunun altındaki kısa ipucu. Kılavuz zemin ile gölgeyi karşılaştırıp yazının rengini görmüyor; o yazının kontrastı ayrı testle ölçülür.
- **Göremediği:** `…` ile kesilen yazı taşma sayılmaz. Birleşik okunan satırlarda kontrast ölçülmez; renk çiftleri `app_theme_test.dart`'tadır. Alttan açılan paneller ve
  onay pencereleri bu iki testte yoktur.

**TalkBack turu (E1, 2026-12-29, Pixel 8, TalkBack 16.0, bulut):** giriş, ana sayfa, cihaz listesi, cihaz detayı ve talep formu sağa kaydırarak gezildi; okunan metin TalkBack'in günlüğünden
alındı. Sıra ekrandaki sırayla aynı, düğmelerin adı var, seçili seçenek söyleniyor; satır çift dokunuşla açıldı. Ana sayfanın ilk 17, detayın ilk 22, formun ilk 12 öğesi dinlendi. Ses dinlenmedi;
TalkBack İngilizceydi ("Button"). Kayıt gönderilmedi, giriş kaydı dışında buluta yazılmadı.

### Golden testleri neden yalnızca macOS'ta denetlenir?

Golden testi ekranı piksel piksel kayıtlı görüntüyle karşılaştırır. Yazıları işletim sistemi çizer; aynı kod Linux'ta birkaç piksel farklı görünür. Görüntüler bu Mac'te
üretildiği için GitHub'ın Linux makinesinde kod doğruyken de kırmızı olurdu. Bu yüzden testler `golden` etiketi taşır ve CI `--exclude-tags golden` ile atlar.

- **Bedeli:** görünüm bozulması CI'da yakalanmaz. Önlem: push'tan önce testlerin tamamı bu Mac'te çalıştırılır.
- **Neden CI'ı macOS yapmadık?** Mac makinesi de farklı sürümle farklı çizebilir; bu denenmedi.
- Yerleşim hatalarının (taşma, 48 dp, dar ekran) çoğu ekran testlerinde de vardır ve onlar CI'da çalışır.

### Yalnızca otomatik testle doğrulananlar

Bunların testi vardır ama gerçek sunucuda veya telefonda görülmemiştir.

| Ne? | Neden emülatörde denenmedi? | Kapanacağı yer |
|---|---|---|
| Parolanın başarıyla değişmesi (FR-05) | Ortak demo parolası bozulurdu | Yalnızca testli kalır; Parça 10'da parola uygulamadan değil veritabanından değişir |
| Zorunlu parola değişimi (FR-04), hesap açma (FR-52) | Açılan hesap silinemez. `elcin.tuna` ve `ceren.aktas` hocanın kayıt denemesi için ayrıldı | Yalnızca testli kalır |
| Başvuruyu reddetme (FR-49) | Kalan tek başvuruya (Burak Arslan) dokunulmaz | Yalnızca testli kalır |
| Son aktif yöneticinin korunması (AC-13) | Kontrol bozuk olsaydı bulutta yönetici kalmazdı. Kural backend'de üç test sınıfında denenir | Yalnızca testli kalır |
| Aynı anda iki kişinin işlem yapması (409) | İkinci telefon yok. Zimmette ikinci istek betikten gönderilerek denendi (AC-08) | Yalnızca testli kalır |
| Kullanım sırasında 401 (AC-04) | 8 saat beklemek gerekir. Ertesi gün açılışta "süre doldu" mesajı görüldü | Yalnızca testli kalır |
| Bakımdaki ve arızalı cihazın zimmeti | Yalnızca `LT-0136` (o günkü adı `MOB-TEST-002`) kullanılabildi; ek kalıcı kayıt gerekirdi | Yalnızca testli kalır |
| İnternetsiz yorum ve bakım durumu değiştirme | O sırada açık test kaydı yoktu. Formun internetsiz gönderimi denendi | Yalnızca testli kalır |
| %200 yazı | Emülatörde ana sayfa ve cihaz listesi görüldü (satırın alt yazısı kesilmiyor, 2026-12-29); diğer ekranlar görülmedi | Testli |

**Hiç denenmeyenler:** ekran okuyucu (Parça 4), gerçek telefon ve gerçek tablet, titreşimin hissi, CI kırmızıyken Render'ın durması, gece
00.00 - 03.00 arasındaki denetim kaydının tarih süzgeci.

### Kabul kriterlerinin durumu

**Bulut:** emülatörde gerçek backend ile denendi. **Test:** yalnızca otomatik test.

| No | Durum | Kanıt |
|---|---|---|
| AC-01 | Bulut | `authentication.md` E2, 2026-12-25 |
| AC-02 | Bulut | `authentication.md` E3; `administration-and-search.md` E2 |
| AC-03 | Bulut | `authentication.md` E4 |
| AC-04 | Bulut, kısmen | Açılışta süre dolması: `docs/screenshots/adim8-oturum-suresi-doldu.png`. Kullanım sırasında 401: Test |
| AC-05 | Bulut | `navigation-and-roles.md` E1 |
| AC-06 | Bulut | Telefondan 403: `roles_test.dart` I5 (2026-12-29). Ayrıca `PermissionMatrixIntegrationTest`; canlıda 18/18 (2026-12-18) |
| AC-07 | Bulut | Telefondan 403: `roles_test.dart` I5 (2026-12-29). Ayrıca `TicketIntegrationTest`, `ticket_detail_screen_test.dart` |
| AC-08 | Bulut | `assignments.md` E5 |
| AC-09 | Bulut | `assignments.md` E4 |
| AC-10 | Bulut, kısmen | Açıklamasız çözme `tickets.md` E2; açıklamasız kapatma: Test (T11) |
| AC-11 | Bulut, kısmen | Kendi yorumu E1, yöneticinin başkasınınkini silmesi E4. `EMPLOYEE`'nin başkasınınkini silememesi: Test |
| AC-12 | Bulut | `maintenance-reports.md` E3, E5 |
| AC-13 | Test | `UserServiceTest`, `AuthIntegrationTest`, `user_detail_screen_test.dart` |
| AC-14 | Bulut | `assets.md` E7. Çevrimdışı okuma geldi (Parça 7): kopya yoksa aynı hata ekranı, kopya varsa liste ve şerit (E3, 2026-12-31) |
| AC-15 | Bulut | `scenario_test.dart`, tek akış, tek deneme (2026-12-29): talep #311, bakım #202, cihaz `LT-0126` |
| AC-16 | Bulut | `assets.md` E9 (sanal kamera) |
| AC-17 | Bulut | `administration-and-search.md` E5 |
| AC-18 | Bulut | `administration-and-search.md` E6 |
| AC-19 | Bulut | `administration-and-search.md` E7 |
| AC-20 | Bulut (2026-12-31) | E3, release sürümü: beş liste, şerit, kapalı düğmeler, geri dönüş (`docs/screenshots/final-cevrimdisi-*.png`). Ayrıca `offline_lists_test.dart`, `offline_list_provider_test.dart`, `list_cache_test.dart` |
| AC-21 | Kapsam dışı | Form taslağı (FR-64) yapılmadı, karar 2026-12-31; gerekçe `02` |
| AC-22 | Bulut | `notifications-profile-settings.md` E8 |
| AC-23 | Kapsam dışı | Karar 2026-12-28 |
| AC-24 | Bulut | `design-system.md` E1 |
| AC-25 | Bulut | `design-system.md` E2 |
| AC-26 | Bulut, kısmen | Lisans listesi E2. Sürümün aynılığı: Test (`about_screen_test.dart`) |
| AC-27 | Bulut | `design-system.md` E5 |
| AC-28 | Bulut | Arama `administration-and-search.md` E8. `EMPLOYEE`'nin `/search` adresinden ana sayfaya yönlenmesi: `roles_test.dart` I4 (2026-12-29) |
| AC-29 | Bulut | `design-system.md` E2, E7; `administration-and-search.md` E8, E9 |
| AC-30 | Bulut, kısmen | Kaydırma `design-system.md` E7. Zimmetli satırın kaymaması: Test (`asset_premium_test.dart`) |
| AC-31 | Bulut | `design-system.md` E7 |

### Buluta yazma güvenliği (`integration_test`)

Senaryolar yalnızca `tool/integration_test.sh` ile başlatılır; plan verilmeden açılan test hemen durur. Bulutta beklenmeyen kayıt kalmaması için dört katman vardır:

| Katman | Ne yapar? | Nerede |
|---|---|---|
| 1. Ön denetim | Üç hesapla birer kez giriş yapar, sayıları ve cihazın halini yazar. Buluttaki cihaz **numarayla** seçilir, etiketi de tutmalıdır: `roles` 285 (`LT-0136`), `ac15` 275 (`LT-0126`). `roles`: cihaz "Müsait" ve "İyi" değilse; `ac15`: bulutta her zaman (talep #311 kilittir), yerelde aynı cihazda başlığı ve açıklaması aynı talep varsa veya uygun cihaz yoksa **test başlamadan** durur | `tool/integration_run.py` |
| 2. Yazma bekçisi | Uygulama ile ağ arasındadır. Yazma isteği yalnızca izin listesindeyse (yol, gövde, en fazla kaç kez) gider; değilse **ağa çıkmadan** senaryo durur. Cevabı gelmeyen istek de sayılır, yeniden denenmez | `integration_test/support/write_guard.dart`, izin listesi `write_rules.dart` |
| 3. Kapatma | Test yarıda kalırsa uygulama durdurulur, açık bakım iptal edilir (cihaz sahibinde "Zimmetli" olur), sonra talep kapatılır. Yalnızca o çalışmanın açtığı numaralara yazılır; `LT-0136` "Arızalı" kaldıysa "Müsait" yapılır | `recover_ac15`, `recover_roles` |
| 4. Son denetim | Bütün sayılar, cihazın durumu, fiziksel durumu, sahibi ve zimmeti başlangıçla karşılaştırılır. Fark varsa "DUR" yazar, çıkış kodu 2 | `main` |

**İzin listesi**

| Senaryo | Yazma | Sınır |
|---|---|---|
| Hepsi | Giriş, çıkış | Her oturum için 1 |
| `roles` | Plandaki cihaz numarasının durumu: `FAULTY`, `AVAILABLE` | Her biri 1 |
| `roles` | 403 beklenen istekler: boş gövdeyle ve 0 numaralı kayda. Yetki bozuk olsaydı da kayıt oluşmazdı. `POST /notifications/generate` çağrılmaz | Her biri 1 |
| `ac15` | Talep: plandaki cihaz numarası; başlık ve açıklama birebir aynı, öncelik yok | 1 |
| `ac15` | Bakım: aynı cihaz, sunucudan dönen talep numarası, açıklama birebir aynı | 1 |
| `ac15` | O talebin önceliği (`HIGH`) ve üç durumu, notları birebir aynı; o bakımın "İşlemde" ve "Tamamlandı" durumu; bir bildirimi okundu yapma | Her biri 1 |

- **Betik de ölürse** (Mac kapanırsa): `tool/integration_test.sh recover cloud` açık kayıtları bulup kapatır; test çalıştırmaz. Hangi talebin o çalışmaya ait olduğunu `~/.itops-integration-run.json`'dan (hedef, cihaz, başlangıçtaki son talep numarası; parola yok) ve
  cihaz ile başlıktan anlar. Dosya yoksa talep ve bakıma yazmaz.
- **AC-15 bulutta bir kez:** talep #311 bu denemenin kaydıdır; betik bulutta ikinci denemeyi reddeder. Yarıda kalan deneme hakkı bitirir; yeniden denemek için kullanıcı kararı gerekir.
- **Yan etkiler:** durum geçmişi, bildirim, giriş ve denetim satırları oluşur; bunlar silinemez.
- **Parola:** `~/.itops-env`'den okunur, standart girdiden betiğe, `127.0.0.1` üzerinden teste geçer. Komut satırında, APK'da ve dosyada yer almaz; çıktıda geçerse `***` yazılır. Yanlış
  parola yeniden denenmez, çünkü hesap kilitlenir.
- Bu sırada başka biri kayıt açarsa son denetim de "DUR" der; fark elle incelenir.

**Emülatörsüz prova (2026-12-28):** aynı senaryolar Mac'te gerçek backend ve `itops_mobile`'ın geçici kopyasıyla çalıştırıldı.

| Prova | Sonuç |
|---|---|
| `roles`, üç rol | Geçti; sayılar ve cihaz aynı |
| `ac15`, baştan sona | Geçti; 1 talep (Kapalı), 1 bakım (Tamamlandı), cihaz aynı kişide "Zimmetli" |
| Test yarıda kaldı (bekçi durdurdu) | Betik açık talebi kapattı, son denetim temiz |
| Bakım sürerken test ve betik zorla öldürüldü | `recover` bakımı iptal etti, talebi kapattı; cihaz "Zimmetli" |
| İkinci `ac15` | Reddedildi, hiçbir şey yazılmadı |

Mac'teki prova; Android eklentilerini (güvenli depo, tercih), gerçek ekranı ve bulutu denemez. Bunlar aşağıdaki çalıştırmalarda denendi.

**Emülatör ve bulut (2026-12-29, Pixel 8, API 36, profile sürümü).** Hesaplar: Ahmet (`ADMIN`), Deniz (`IT_STAFF`), Kerem (`EMPLOYEE`).

| Çalıştırma | Sonuç |
|---|---|
| `roles rehearsal`, `ac15 rehearsal` | Geçti (yerel sunucu, geçici kopya) |
| `roles cloud`, arka arkaya iki kez | İkisi de geçti (2 dk 6 sn, 2 dk 5 sn). Bütün sayılar aynı; `MOB-TEST-002` "Müsait" ve "İyi" |
| `ac15 cloud`, bir kez | Geçti (2 dk 28 sn). Kalıcı: talep #311 (Kapalı), bakım #202 (Tamamlandı). `LT-0126` aynı kişide ve aynı zimmette, "Zimmetli" |

- **Klavye denenmedi:** `enterText` profile sürümünde metni alana yazmıyor (Flutter bunu yalnızca debug'da kabul eder). Bu yüzden robot test klavyesini kaydeder ve telefonun
  klavyesi açılmaz. Gerçek klavye, modüllerin elle yapılan E denemelerinde kullanıldı.
- **Hesaplar:** ilk bulut denemesi Elif ve Ayşe ile yazılmıştı; Elif'in girişi 401 aldı, betik kayıt açmadan durdu. Bu iki hesap bulutta hiç giriş yapmamış.
  Ortak demo parolasını kullandığı bilinen hesaplara geçildi. Betik artık giremeyen hesabın adını yazar.
- **Cihaz:** bulutta AC-15 yalnızca `LT-0126` ile başlar (275 numara); uygun değilse durur.
- **Yerel prova için:** Kerem'in yerel cihazında (`LT-0092`) açık talep (#25) vardır; geçici kopyada kapatılır, üç hesabın parolası da orada ayarlanır.
- **Sunucunun uyanması:** bir denemede sunucu yaklaşık 13 dakika (13.44 - 13.57) cevap vermedi, sonra kendiliğinden açıldı; betik giriş yapmadan durdu. Nedeni bilinmiyor.

### Komutlar

| Komut | Ne yapar? |
|---|---|
| `flutter analyze` | Kod standardı |
| `flutter test -j 6` | Mobil testlerin tamamı, golden dahil (bu Mac'te yaklaşık 1,5 dakika) |
| `flutter test --exclude-tags golden` | GitHub'daki ile aynı (Linux ve Windows'ta da) |
| `tool/integration_test.sh roles\|ac15 local` | Uçtan uca senaryo, Mac'te; 8099'da yerel sunucu ister |
| `tool/integration_test.sh roles\|ac15 rehearsal` | Aynısı, emülatörde ve yerel sunucuyla |
| `tool/integration_test.sh roles\|ac15 cloud` | Emülatörde ve bulutta; `ac15` yalnızca bir kez |
| `tool/integration_test.sh recover cloud` | Yarıda kalan denemenin kayıtlarını kapatır |
| `python3 -m unittest tool/integration_run_test.py` | Betiğin seçme ve kapatma kuralları, ağsız |
| `cd backend && mvn test` | Backend; `DB_PASSWORD` ve `JWT_SECRET` ister |

## 8. Öz denetim listesi

- [ ] Beklenen değer dokümandan veya backend'den mi alındı, yoksa koddan mı kopyalandı?
- [ ] Test, kod bozulunca gerçekten kırmızı oluyor mu?
- [ ] Yükleniyor, hata, boş ve veri durumlarının dördü de var mı?
- [ ] Üç rol ve yetkisiz durum denendi mi?
- [ ] Test adında FR veya NFR numarası var mı?
- [ ] Beklentisi değişen test varsa nedeni yazıldı mı?
- [ ] Yenilenen golden görüntülerine bakıldı mı?
- [ ] Emülatörde denenmeyen, "denenmedi" diye yazıldı mı?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Sahte HTTP cevabı gerçek cevaptan farklı olur | Test yeşil, uygulama bozuk | Alanlar backend kaynağından yazılır; her modül bulutla denenir |
| Test yazı tipi harfleri farklı genişlikte çizer | Taşma görülmez (Adım 8'de konum kutusunda oldu) | Golden'da gerçek Inter yüklenir; emülatörde bakılır |
| Test ekranında çentik yoktur | Yatay hizalama hatası kaçar (Adım 7 ve 13'te oldu) | Çentik payı veren testler; 41 sahnenin hepsinde (T06, `test/screens/polish_test.dart`) |
| Golden CI'da çalışmaz | Görünüm bozulması gözden kaçar | Push'tan önce tam test |
| Buluttaki veri değişir | Emülatör sayıları tutmaz | Beklenen sayı, o an API'den okunur |

## 10. Sonuç ve sapmalar

- **Tarih:** 2026-12-28 (Adım 14, Parça 1). Commit numarası `final-release.md` bölüm 10'da.
- **Test sonucu:** 1229 mobil test geçti, 0 hata; analiz 0 sorun; biçim farkı 0. Backend 241 test CI'da geçti (`adfa813`). Parça 2'den sonra 246 (`5aaca16`, yerelde ve CI'da). Parça 3a'dan sonra mobil 1235.
- **Sapmalar:** Golden dışındaki 1123 testin 933'ünün adında FR veya NFR numarası var; 190'ında yok (çoğu ortak bileşen, tasarım değişkeni ve modül T numaralı test).
  FR-67'nin numarası 2026-12-31'de `startup_screen_test.dart` ve `startup_provider_test.dart`'taki 9 test tanımına eklendi (denetim Bulgu 10).
- **Denenmeyenler:** bölüm 7'deki iki liste.
- **Parça 3b (2026-12-29):** uçtan uca senaryolar emülatörde ve bulutta geçti; AC-06, AC-07, AC-15 ve AC-28 "Bulut" oldu. Kapsamdaki 30 kriterin 27'si bulutta denendi (5'i
  kısmen), 1'i testli (AC-13), 2'si eksik (AC-20, AC-21).
- **Parça 4 (2026-12-29):** 404 erişilebilirlik testi eklendi, mobil toplam 1639.
- **Parça 5 (2026-12-29):** 71 test eklendi (T03 - T06, ikon dosyaları, C7), mobil toplam 1710. Var olan testlerden yalnızca `design_tokens_test.dart` değişti: istisnadaki dosya adı.
- **Parça 7 (2026-12-29):** 90 test eklendi (T07 - T10, kapalı arama, filtreler ve QR, çevrimdışı sahnenin golden ve erişilebilirlik denetimi), mobil toplam 1800. AC-20 "Test" oldu. Kapsamdaki 30 kriterin 27'si bulutta
  (5'i kısmen), 2'si testli (AC-13, AC-20), 1'i eksik (AC-21). Beklentisi değişen bir test var: `final-release.md` bölüm 10, Parça 7.
- **31 Aralık 2026:** denetim düzeltmeleriyle 5 mobil test (yeni token'ın saklanması 3, tablet düğmesi 2) ve 6 backend testi (eski token'lar) eklendi: mobil 1805, backend 252. E3 geçti, AC-20 "Bulut" oldu;
  AC-21 kapsam dışı. Kapsamdaki 29 kriterin 28'i bulutta (5'i kısmen), 1'i testli (AC-13).
- **31 Aralık 2026, kayıt akışı (FR-02, FR-03, FR-49):** emülatörde ve bulutta `kayit.demo1@itops.local` ile baştan sona denendi, geçti: başvuru → onaydan önce giriş reddedildi → Ahmet onayladı →
  demo1 çalışan menüsüyle girdi. Görüntüler: `docs/screenshots/final-kayit-*.png`. Emülatör eski bir anlık görüntüyle açıldığı için başvuru ve ret adımı 28 Aralık sürümüyle, onay ve ilk giriş güncel
  release sürümüyle yapıldı; kayıt ekranının kodu bu arada değişmedi. Bulutta 61 hesap oldu (#111 aktif Çalışan); Burak "Onay bekliyor" kaldı.
- **31 Aralık 2026, E5:** imzalı arm64 release APK temiz kuruldu, üç rolle giriş ve çıkış yapıldı, geçti (`docs/screenshots/readme-*.png`). armeabi-v7a ve x86_64 APK'ları kurulmadı.
- **31 Aralık 2026, kayıt adları:** uygulamada görünen test adları gerçekçi adlarla değiştirildi (kullanıcı kararı). Eski deneme sonuçları, prompt günlüğü ve o günün görüntüleri olduğu gibi bırakıldı; okurken bu tablo kullanılır.

| Kayıt | Eski ad | Yeni ad | Yöntem |
|---|---|---|---|
| Cihaz 284 | `MOB-TEST-001`, Test Mobil Deneme2 | `LT-0135`, HP ProBook 450 G10 (emekli) | API |
| Cihaz 285 | `MOB-TEST-002`, Test Zimmet Bakim 2 | `LT-0136`, Lenovo ThinkPad E14 Gen 5 | API |
| Kategori 21 | MOB-TEST Kategori | Tablet | API |
| Departman 26 (pasif) | MOB-TEST Departman | Kalite Güvence | API |
| Çalışan 111, 113, 112 | Kayıt Demo Bir, İki, Üç (`kayit.demo1`, `2`, `3`) | Selim Aydoğan, Elçin Tuna, Ceren Aktaş | API; e-posta SQL |
| Talep #309 | MOB-TEST Talep 1 | Yazıcı kurulumu isteği | SQL |
| Talep #310 | MOB-TEST Talep 2 | Klavyede tuş takılması | SQL |
| Talep #311 | MOB-TEST AC-15 Bilgisayar açılmıyor | Bilgisayar açılmıyor | SQL |
| Bakım #200, #201, #202 | MOB-TEST Bakim 1, Bakim 2, AC-15: güç kablosu kontrolü | Klavye temizliği, Periyodik bakım, Güç kablosu kontrolü | SQL |
| 50 giriş adresi | `@demo.itops.local` | `@itops.local` | SQL |

  - **SQL:** kapalı talep ve bakımı koruyan iki tetikleyici yalnızca o işlem içinde kapatıldı, sonra açıldı ve açık olduğu doğrulandı. Önce geçici bir yerel kopyada denendi. 8 denetim satırı eklendi, uygulamada "Sistem" olarak görünür.
  - **Değişmeyenler:** denetim kaydındaki eski adlar (değiştirilemez) ve 284'ün konum geçmişindeki "Test Odasi" (geçmiş satır değiştirilemez, emekli cihaza yeni konum girilemez). Eski adlı 6 bildirim alıcılarının hesabından silindi.
  - **Test betikleri** artık ada değil numaraya bakar: 6 yeni bekçi testi (mobil 1811), 10 betik testi. Geçici yerel veritabanında `roles` ve `ac15` geçti, ikinci `ac15` reddedildi. **Yeni betik bulutta çalıştırılmadı.**
- **Güncellenecek:** Parça 11 (E6) bitince.
