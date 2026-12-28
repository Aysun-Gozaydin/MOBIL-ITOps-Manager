# Prompt: Yönetim Ekranları ve Genel Arama

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı modül dokümanları: `docs/modules/user-role-management.md`, `docs/modules/administration.md`, `docs/modules/search.md`

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 13

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-12. 24 ekran, 1024 mobil test (76 golden), 228 backend testi, CI yeşil. Bu, son modül adımıdır.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow`, `InitialsAvatar`, `ModuleBadge`, `StatusChip`, `FilterMenu`, `AppSearchBar`, `ModuleFab`,
  `GradientHeader`, `SectionCard`, `ActionBar`, `showAppSheet`, `showConfirmDialog`, `SearchPicker`, `DateField`, `FormCard`, `SubmitButton`, `FormSubmitProvider`,
  `AsyncView`, `SkeletonList`, `foldForSearch`, `Validators.newPassword`, dört kullanıcı `AppAction`'ı. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/users` `ComingSoonScreen` gösteriyor; kategori, departman, denetim kaydı ve arama rotası yok. Ana sayfadaki çubuk cihaz listesini açıyor.
- **Backend:** Render'da canlı, gereken uçların hepsi hazır. Yetki testinde 46 satır var; kategori, departman ve denetim kaydı satırları eksik.
- **Bulut:** 60 kullanıcı; Fatma Şahin (#110) ve Burak Arslan (#9) "Onay bekliyor". Tek aktif yönetici `ahmet.yilmaz@itops.local`.

## 2. Amaç

Yönetici başvuruları, rolleri, kategori ve departmanları telefondan yönetsin ve kimin neyi değiştirdiğini görsün; BT ekibi her kaydı tek kutudan bulsun.

- **FR:** FR-48 - FR-52, FR-55 - FR-61 (zorunlu); FR-71, FR-72, FR-69. Ortak: NFR-01 - NFR-05, NFR-08 - NFR-13
- **AC:** AC-02 (ikinci yarısı), AC-17, AC-18, AC-19, AC-28, AC-29. Modüllerin kendi kriterleri: K1 - K16
- **R:** R02, R03, R05, R06, R07, R08, R09, R13, R14, R15, R16, R17, R20, R27, R28

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/user-role-management.md`, `docs/modules/administration.md`, `docs/modules/search.md` | Tamamı. Alanlar, metinler, iş kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, arama çubuğu (P1), golden kuralları |
| `docs/modules/dashboard.md`, `docs/modules/assets.md`, `docs/modules/tickets.md`, `docs/modules/assignments.md`, `docs/modules/maintenance.md` | Menü, listelere giden bağlantılar |
| `docs/02-functional-requirements.md` | Yukarıdaki FR, NFR ve AC'ler |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, Render ve CI |
| `docs/05-ui-ux-guidelines.md` | Ekran listesi, menü, renkler |
| `docs/06-authentication-authorization.md` | "Kategori, departman, denetim kaydı ve arıza", "Kullanıcı, rol ve profil", "Genel arama" tabloları |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/UserController.java`, `service/UserService.java`, `service/LastAdminGuard.java` | Uçlar, geçişler, 409 mesajları |
| `controller/AssetCategoryController.java`, `service/CatalogService.java` | Kategori alanları, tür kilidi |
| `controller/DepartmentController.java`, `service/DepartmentService.java` | Departman alanları, pasife alma kuralı |
| `controller/NotificationController.java`, `repository/query/NotificationQueryRepository.java` | Denetim süzgeçleri, sıra, gün sınırı |
| `config/SecurityConfig.java`, `exception/DatabaseErrorMapper.java` | Yetki, hata kodları |
| `repository/query/` altında `AssetQueryRepository.java`, `TicketQueryRepository.java`, `AssignmentQueryRepository.java`, `MaintenanceQueryRepository.java` | `q` parametresinin aradığı alanlar |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- Yalnızca Adım 13. Çevrimdışı okuma, form taslağı, `integration_test`, arıza kaydı ve parola değişimi yapılmaz.
- **`backend/` altında yalnızca `src/test/java/com/itops/manager/integration/PermissionMatrixIntegrationTest.java` değişir.** `database/` ve
  `docs/00-hoca-duyurusu.md` değişmez. Yeni satırlardan biri kırmızı çıkarsa backend düzeltilmez: **DUR** ve sor.
- Paket ve ikon eklenmez. `PUT /users/{id}` ve `/employees` yazma uçları çağrılmaz.
- Kendi hesabında rol ve durum işlemi gösterilmez. Denetim kaydı için yazma isteği yazılmaz.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır, testler gerçek sunucuya istek atmaz.
- Beklentisi değişebilecek testler yalnızca şunlardır: `/users` için `ComingSoonScreen` bekleyenler, "Diğer" menüsünün ve yetki tablosunun listeleri, ana sayfa arama
  çubuğunun yazısı ve hedefi, Yardım'ın soru listesi. Her biri bölüm 10'a yazılır.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya dokümana girmez.
- `POST /notifications/generate` çağrılmaz.
- **Bulutta yalnızca Fatma Şahin'in hesabı değişir; 1 kategori ve 1 departman eklenir.** Demo hesaplarının rolü ve parolası değiştirilmez, Burak Arslan'a dokunulmaz.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve CI'ın yeşil olduğu görülür.

1. **Parça 1: Doküman düzeltmeleri ve backend yetki testi (R15)**
   1. Onaylanan düzeltmeleri `docs/03`, `05`, `06`, `07` ve modül dokümanlarına işle; ayrı commit.
   2. `PermissionMatrixIntegrationTest`'e `user-role-management.md` "Yetkilendirme"deki 13 satırı ekle. Backend testlerini yerelde `itops_mobile_test`'te çalıştır.
   3. Bu dosyayı **tek başına** commit'le ve push'la. CI bitene kadar başka push yapma; yeni push süren CI'ı iptal eder.
   4. CI'ın iki işinin bitiş saatini `gh run view` ile al, kullanıcıya yaz.
2. **DUR 1: Render'ın CI'ı beklediğinin doğrulanması.** Push'tan hemen sonra kullanıcıya şu adımları yaz, cevabını bekle:
   1. Render → `mobil-itops-manager` servisi → **Settings** → **Auto-Deploy** değeri **After CI Checks Pass** mi?
   2. **Events** sayfasını aç. GitHub Actions sürerken bu commit için "Deploy started" satırı **olmamalı**.
   3. CI yeşil olunca sayfayı yenile; "Deploy started" satırının saatini bana yaz.
   4. Beklenen: deploy saati, CI'ın son işinin bitişinden sonradır ve deploy "live" olur. Sonra `GET /api/health` 200 döner.

   Deploy CI bitmeden başladıysa ayar çalışmıyordur: sonucu olduğu gibi yaz, `README.md` düzeltmesini öner. Deploy hiç başlamadıysa Root Directory ayarına birlikte bakılır.
   Cevap beklenirken Parça 2'nin kodu yazılabilir, push edilmez.
3. **Parça 2: Kullanıcılar (FR-48 - FR-52)**
   1. Model, `user_rules.dart`, repository, provider'lar, liste, detay, işlemler, hesap açma, "Diğer"deki sayı.
   2. Test: T01 - T03, T05 - T09, T04'ün kullanıcı kısmı. Golden G17.
4. **DUR 2:** Kullanıcı listesinin ve detayının (onay bekleyen, aktif, kendi hesabı) açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız Parça 3'e geçme.
5. **Parça 3: Kategori ve departman (FR-55 - FR-59)**: yeni `AppAction` ve `AppSection`'lar, okumanın `CategoryRepository`'ye taşınması, dört ekran. Test: T10 - T13, T04'ün ilgili kısmı.
6. **Parça 4: Denetim kaydı (FR-60, FR-61)**: metin tablosu, liste, süzgeçler, ayrıntı paneli. Test: T14, T15, T04'ün ilgili kısmı. Golden G18.
7. **Parça 5: Genel arama ve Yardım (FR-71, FR-72, FR-69)**
   1. `redirectFor`'un bölümsüz adreste de yetki sorması, arama provider'ı ve ekranı, dört listenin satırının (`_AssetTile` vb.) `widgets/` altına taşınması, listelerin başlangıç metni alması, ana sayfa çubuğu, Yardım soruları.
   2. `ComingSoonScreen` ve `AssetListRequest.openSearch` kullanılmıyorsa silinir.
   3. Test: T16 - T19, T04'ün kalanı. Golden G19.
8. **DUR 3:** Kategori, departman, denetim kaydı ve arama ekranlarının açık ve koyu görüntüsünü göster. Onaysız emülatöre geçme; canlı veri bundan sonra değişir.
9. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın altındaysa **DUR** ve sor.
   Emülatör, kullanıcı Docker ve diğer Claude oturumu için "kapattım" dedikten sonra `-gpu host -dns-server 8.8.8.8` ile açılır.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`), `ahmet.yilmaz@itops.local` (`ADMIN`).
     Fatma Şahin (`fatma.sahin@itops.local`) da aynı yolla ve aynı `DEMO_PASSWORD` ile girer (kullanıcı teyidi, 2026-12-28).
     Kapalı hesapla beklenen reddedilme, başarısız deneme sayısına katılmaz; bir kez yapılır.
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: `uiautomator dump` → "Giriş yap" düğmesi ve parola alanı var mı bak → parola alanına dokun → listeyi yeniden al, odağın
     **parola alanında** olduğunu gör → ancak o zaman `source ~/.itops-env` ile `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz. Aynı hesapta iki giriş başarısız olursa **DUR** ve sor.
   - **Her kullanıcı işleminden önce** ekrandaki e-postanın `fatma.sahin@itops.local` olduğu ekrandan okunur. Değilse betik durur.
   - **Her kayıttan önce** formdaki ad ekrandan okunur; "MOB-TEST " ile başlamıyorsa kaydedilmez.
   - Rol denemesinin sonunda Fatma'nın rolü API'den okunur; `EMPLOYEE` değilse başka senaryoya geçilmez, önce bu düzeltilir.
   - Fazladan kayıt veya başka hesapta değişiklik görülürse **DUR** ve sor. Bulunan her hata için önce testi yaz, sonra düzelt.
10. **Bitiş kontrolü (E9):** `user-role-management.md` "Kalıcı değişiklikler" tablosu API ile satır satır karşılaştırılır; diğer 59 hesabın rolü ve durumu E0 ile aynıdır.
11. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
12. **DUR 4:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 14'e geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'te sayılanlar dışında).

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `PermissionMatrixIntegrationTest.java`; `docs/` düzeltmeleri |
| 2 | `lib/models/user.dart`, `employee.dart`; `lib/core/user_rules.dart`; `lib/repositories/user_repository.dart`; `lib/providers/user_list_provider.dart`, `user_detail_provider.dart`; `lib/screens/users/`; `lib/screens/more/more_screen.dart`; `lib/widgets/status_chip.dart`; `lib/core/app_router.dart`, `permissions.dart`; `lib/main.dart` |
| 3 | `lib/models/asset_category.dart`, `department.dart`; `lib/repositories/category_repository.dart`, `department_repository.dart`, `asset_repository.dart`; `lib/providers/category_list_provider.dart`, `department_list_provider.dart`; `lib/screens/categories/`, `departments/`; `lib/core/app_menu.dart`, `app_colors.dart`, `permissions.dart`, `app_router.dart` |
| 4 | `lib/models/audit_entry.dart`; `lib/core/audit_text.dart`; `lib/repositories/audit_repository.dart`; `lib/providers/audit_list_provider.dart`; `lib/screens/audit/` |
| 5 | `lib/providers/search_provider.dart`, `asset_list_request.dart`, `ticket_list_request.dart`; `lib/screens/search/`; `lib/screens/home/widgets/home_header.dart`; dört liste ekranı; `lib/screens/help/help_topics.dart`; `lib/core/app_router.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/golden/` |
| Görüntü | `docs/screenshots/adim13-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1'de Render adımları ve saat karşılaştırması; DUR 2 ve DUR 3'te görüntüler;
emülatörde senaryo başına sonuç; en sonda öz denetim cevapları ve denenmeyenler.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K16; AC-02, AC-17, AC-18, AC-19, AC-28, AC-29
- **Otomatik testler:** B01, T01 - T19, G17 - G19. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); backend `mvn test` tamamı geçer; CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-48 | K1 | T01, T02, T05, T06 | E1 |
| FR-49, AC-02 | K2 | T02, T03, T07 | E2 |
| FR-50 | K3 | T02, T03, T07 | E3 |
| FR-51 | K4 | T02, T03, T07 | E4 |
| FR-52 | K5 | T02, T08 | Denenemez (aday çalışan yok) |
| FR-55, FR-56, AC-17, R27 | K7, K8 | T10, T11, T12 | E5 |
| FR-57, FR-58 | K9 | T10, T11, T13 | E6 |
| FR-59, AC-18 | K10 | T11, T13 | E6 |
| FR-60, NFR-09 | K11 | T11, T15 | E7 |
| FR-61, AC-19 | K12 | T10, T14, T15 | E7 |
| FR-71, AC-28 | K13, K14, K15 | T16, T17, T18 | E8 |
| FR-72, AC-29 | K16 | T18 | E8, E9 |
| FR-69 | K6 | Yardım'ın hazır rol testi; yeni sorular eklenir | E9 |
| R13, R14, R16, R17 | K6 | T03, T04 | E1, E9 |
| R15 | K6 | B01 | E7 (API) |
| NFR-01, NFR-02, NFR-04, NFR-05 | K6 | T05, T12, T13, T15, T17, T19 | E9 |
| NFR-03, NFR-08 | K2 - K5, K8 | T07, T08, T12, T13 | E2 - E6 |
| NFR-10 - NFR-13 | K1, K6, K9 | T05, T19, G17 - G19 | E9 |

**Emülatörde kalıcı değişiklik:** Fatma Şahin aktif olur (geri alınamaz); 1 kategori ("MOB-TEST Kategori", silinemez); 1 departman ("MOB-TEST Departman", pasif bırakılır);
7 denetim satırı ve giriş kayıtları.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [ ] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [ ] Alan adları, mesajlar ve geçişler backend dosyalarıyla karşılaştırıldı mı?
- [ ] `git diff --stat` içinde `backend/` altından yalnızca `PermissionMatrixIntegrationTest.java` mı var? `database/` var mı? (Beklenen: hayır)
- [ ] Yetki testi 59 satır mı ve üç rolle geçiyor mu?
- [ ] Render deploy'u CI bittikten sonra mı başladı? İki saat kaç?
- [ ] Kendi hesabında rol veya durum düğmesi var mı? (Beklenen: hayır) Hangi test bunu deniyor?
- [ ] `IT_STAFF` kullanıcı ekranlarında işlem düğmesi görüyor mu? (Beklenen: hayır)
- [ ] `EMPLOYEE` `/users`, `/categories`, `/departments`, `/audit-logs` ve `/search` adreslerinden ana sayfaya yönleniyor mu?
- [ ] Kategori `PUT`'u üç alanın hepsini gönderiyor mu? Hangi test bunu deniyor?
- [ ] Denetim kaydında tabloda olmayan alan veya işlem gizleniyor mu? (Beklenen: hayır, ham adıyla görünür)
- [ ] Denetim ekranı, yazılmayan işlemleri söylüyor mu?
- [ ] Geçici parola kayıttan sonra bellekte, günlükte veya çıktıda kalıyor mu? (Beklenen: hayır)
- [ ] `lib/` altında `ComingSoonScreen` kaldı mı? (Beklenen: hayır)
- [ ] Bölüm 4'te sayılanlar dışında beklentisi değişen test var mı? (Beklenen: hayır)
- [ ] Diğer 59 hesabın rolü ve durumu E0 ile aynı mı? Fatma `EMPLOYEE` ve `ACTIVE` mi?
- [ ] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [ ] Üç modül dokümanı ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [ ] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Yönetici kendi rolünü düşürür | Uygulamadan çıkar, geri dönüşü başkasına bağlıdır | Kendi hesabında çubuk yok; T03, T06 |
| Emülatörde yanlış hesap değişir | Gerçek kullanıcı erişimini kaybeder | E-posta her işlemden önce okunur (bölüm 5, madde 9) |
| Deneme Fatma `IT_STAFF` iken kesilir | Fazla yetkili hesap kalır, atama listesinde görünür | Rol iki işlemi art arda yapılır, API'den doğrulanır |
| Test kategorisi silinemez | Seçim listesinde ve grafikte 0 ile kalır | Tek kayıt, tür "Yok", aralık sonda 365; cihazı olmadığı için bakım hesabına girmez |
| Benzer adlı kategori | Kalıcı çift kayıt | Telefonda harf farkı yok sayılarak karşılaştırılır; T12 |
| Denetim değerlerinin alanları sabit değil | Ekran çöker veya bilgi gizlenir | `Map`, ham ada düşme, `"null"` ve iç içe değer; T14 |
| Denetim tarihi UTC | Gece işlemleri önceki günde çıkar | Dokümanda yazılı; T11 |
| `redirectFor` değişikliği diğer rotaları etkiler | Yetkili kullanıcı yönlenir | Var olan rota testleri değişmeden geçer; T04 |
| Dört liste ekranına arama metni eklenir | Var olan süzgeç bozulur | Liste testleri değişmeden geçer; T18 |
| Backend commit'i Render'ı tetikler | Deploy sırasında servis kısa süre yanıt vermeyebilir | Emülatör denemesiyle aynı anda yapılmaz (Parça 1); sonunda `/api/health` 200 beklenir |
| Takvim: Adım 13'ün günü 29 Aralık | Adım 14 kayar | Kayarsa genel arama ertelenir (Parça 5, bu yüzden sonda); A katmanı ertelenmez |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-28. `1b4860e` (dokümanlar), `3baca88` (backend yetki testi), `fb19ce6` (Render doğrulaması), `dd2b5b8` (kullanıcılar),
  `6b25196` (kategori, departman), `5113ea4` (denetim kaydı), `49a9145` (genel arama, Yardım), `a8beae5` (çubuğun yazısı) ve kapanış commit'leri.
- **Test sonucu:** 1229 mobil test geçti (106 golden), analiz 0 sorun. Backend 241 test (yerelde 2026-12-28; sonra backend değişmedi). `a8beae5` CI'da iki işte de yeşildi.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut, üç rol ve Fatma; 2026-12-28)

| No | Sonuç |
|---|---|
| E0 | 60 kullanıcı (1 yönetici, 5 BT, 47 aktif çalışan, 5 kapalı, 2 bekleyen), 7 kategori, 10 departman, 186 denetim satırı |
| E1 | Geçti; BT personelinde 60 kullanıcı ve detay salt okunur, hiçbir işlem düğmesi yok; menüde Kategoriler var, Departmanlar ve Denetim kaydı yok |
| E2 | Geçti; "2 onay bekliyor" onaydan sonra 1 oldu, Fatma giriş yaptı (AC-02'nin ikinci yarısı) |
| E3 | Geçti; Çalışan → BT Personeli → Çalışan. BT rolünden çıkarmada açık iş uyarısı göründü; API'de sonuç `EMPLOYEE` |
| E4 | Geçti; hesap kapanınca Fatma'nın açık token'ı 200'den 401'e döndü, girişi reddedildi (tek deneme), hesap yeniden açıldı. Yöneticinin kendi hesabında ve pasif çalışanda düğme yok, nedeni yazıyor |
| E5 | Geçti; kategori #21 eklendi, aralığı 365 oldu; benzer ad reddedildi; "Yazıcı"nın türü kilitli ("12 cihaz olduğu için değiştirilemez"), kaydedilmeden çıkıldı |
| E6 | Geçti; departman #26 eklendi, açıklaması değişti, pasife alındı, yeniden açılıp yine pasife alındı; "Muhasebe"de düğme kapalı ("7 aktif çalışanı var") |
| E7 | Geçti; rol süzgeci 2, bugünün tarihi 88, kategori türü 2: üçü de API ile aynı. Ayrıntıda "BT Personeli → Çalışan" ve "Boş → 365". `IT_STAFF` token'ı iki denetim ucunda da 403 aldı |
| E8 | Geçti; "MOB-TEST-002" 1, 1, 3, 2 ve "monit" 11 talep: API ile aynı. "Tümünü gör" listeyi aynı metin ve 11 taleple açtı; zimmet #394 açılıp dönüldü; sonuçsuz metnin mesajı göründü |
| E9 | Geçti; çalışanda yönetim bölümü ve genel arama yok; internetsiz listede hata ve "Tekrar dene"; koyu tema, 800 dp, yatay. **Bir görünüm hatası bulundu** (aşağıda). Bitiş kontrolü temiz |

**Bitiş kontrolü (API):** diğer 59 hesabın rolü ve durumu E0 ile aynı; Burak Arslan "Onay bekliyor". Yeni kayıt yalnızca kategori #21 ve departman #26 (pasif).
Fatma'nın 5, kategorinin 2 denetim satırı var; kalan yeni satırlar giriş kayıtlarıdır. Cihaz 151, talep 159, zimmet 204, bakım 103 değişmedi; `MOB-TEST-002` Müsait ve İyi.

**Bulunan ve düzeltilen hata (E9)**

| Hata | Neden | Düzeltme |
|---|---|---|
| Yatayda arama kutusu, süzgeçler ve toplam, satırlara göre sola kayık duruyordu (bütün sayfalı listeler ve genel arama) | Kamera çentiğinin payı yalnızca satırlara veriliyordu | Pay üst kısma da verildi (`PagedListView`, `SearchScreen`). Önce iki kırmızı test yazıldı; düzeltme emülatörde görüldü |

**Kod sapmaları** (DUR 2 ve DUR 3'te onaylandı)

| Konu | Prompt'ta veya dokümanda | Yapılan | Neden |
|---|---|---|---|
| Detayın istekleri | İkisi birlikte | Art arda | Çalışan numarası ilk cevapta geliyor |
| Pasif çalışanın aktif hesabı | Çubuk yok | Rol ve kapatma düğmeleri kaldı | Hesap kapatılabilsin; normalde bu durum oluşmaz |
| Ortak parçalar | Belirtilmedi | Çalışan seçme paneli ve parola alanı `lib/widgets/`'a taşındı; `RecordLoader` ve `UnsavedChangesScope` eklendi | Birden fazla ekran kullanıyor |
| Arama kartında durum | Liste satırıyla aynı | Etiket yazının altında | Telefonda kişi adı kesiliyordu |
| Arama sonuçları | Belirtilmedi | Kayıt değişince yenilenir | Eski satır kalmasın; ayrı testi yok |
| Aramadan detaya geçiş | Belirtilmedi | İkon uçma animasyonu kapalı | Aynı kayıt alttaki listede de olabilir |
| Departman durumu | Belirtilmedi | İşlemden sonra sayfa açık kalır | Yeni durum hemen görünür |
| Çubuğun yazısı | "Cihaz, talep veya etiket ara…" (ilk onay) | "Cihaz, talep, etiket ara…" | 360 dp'de kesiliyordu |
| `role == ...` yasağı | Ekranda yazılmaz | `user_action_bar.dart` hedef kullanıcının rolünü uyarı metni için karşılaştırır | Yetki kararı değildir; yetki `can()` ve `user_rules.dart`'ta |

Beklentisi değişen testler: "Diğer" menüsü, yetki tablosu, ana sayfa çubuğu ve Yardım soruları (bölüm 4'te sayılanlar). Kategori okumanın testi `asset_repository_test`'ten
`catalog_repositories_test`'e taşındı.

**Emülatör sapmaları**

| Konu | Prompt'ta | Yapılan | Neden |
|---|---|---|---|
| Benzer ad (E5) | Küçük harfle aynı ad | Klavye "MOB-TEST kategori" yaptı; düğmeye internet kapalıyken basıldı | Kontrol başarısız olsaydı silinemeyen ikinci kategori kalırdı |
| Arama metni (E8) | "monitör" | "monit" | Deneme aracı Türkçe harf yazamıyor; ikisi de 11 talep |
| Departman (E6) | Pasife alma | Ayrıca yeniden açıldı ve yine pasife alındı | K10'un "açılır" kısmı da görülsün; yeni kayıt oluşturmaz |
| Kapalı hesapla giriş (E4) | Bir deneme | Betik boşalan parola alanıyla düğmeye ikinci kez bastı | Telefon isteği göndermedi; denetimde tek `LOGIN_FAILED` var |

- **Öz denetim cevapları:**
  - Bölüm 7'deki her satırın testi var mı? Evet, geçiyor (B01, T01 - T19, G17 - G19).
  - Alanlar, mesajlar ve geçişler backend ile karşılaştırıldı mı? Evet; E2 - E7'de canlıda da görüldü.
  - `backend/` altında yalnızca yetki testi mi değişti? Evet (`git diff --stat 90b1c72`). `database/` değişmedi, paket ve ikon eklenmedi.
  - Yetki testi 59 satır mı? Evet, üç rolle geçiyor.
  - Render CI'dan sonra mı başladı? CI'ın son işi 13.44.32'de bitti, deploy 13.44'te başladı; Render saniye göstermediği için sıra dakika hassasiyetiyle bilinir.
  - Kendi hesabında düğme var mı? Hayır (`user_detail_screen_test` T06, `user_rules_test`; E4).
  - `IT_STAFF` işlem düğmesi görüyor mu? Hayır (T06; E1).
  - `EMPLOYEE` beş adresten yönleniyor mu? Testlerde evet (T04); emülatörde menü gizlediği için adrese elle gidilemedi.
  - Kategori `PUT`'u üç alanı gönderiyor mu? Evet (`catalog_repositories_test`, T11); E5'te ad ve tür korundu.
  - Bilinmeyen denetim alanı gizleniyor mu? Hayır (`audit_text_test`, T14). Ekran yazılmayan işlemleri söylüyor mu? Evet (E7).
  - Geçici parola kalıyor mu? Hayır; başarılı kayıtta alan temizlenir, `lib/` içinde günlük yazan satır yok.
  - `ComingSoonScreen` kaldı mı? Hayır, silindi.
  - Beklentisi değişen başka test var mı? Yukarıda yazılanlar dışında hayır.
  - Diğer 59 hesap aynı mı, Fatma `EMPLOYEE` ve `ACTIVE` mi? Evet.
  - Parola doğrulanmadan gönderildi mi? Hayır.
  - Modül dokümanları ile kod aynı mı? Farklar dokümanlara işlendi ve yukarıda.
- **Denenmeyenler** (yalnızca testli): reddetme, hesap açmanın gönderimi (aday çalışan yok; form ve boş panel emülatörde görüldü), son yönetici ve eş zamanlı 409'lar,
  "Sistem" satırı, bilinmeyen işlem veya tür, %130 yazı, denetim kaydının ikinci sayfası. Hiç denenmeyenler: gece 00.00 - 03.00 arasındaki kaydın tarih süzgeci, gerçek telefon, ekran okuyucu.
- **Kalıcı kayıtlar:** kategori #21, departman #26 (pasif), Fatma Şahin'in onayı (aktif, Çalışan), denetim satırları.
- **Güncellenen dokümanlar:** `07`, `modules/user-role-management.md`, `administration.md`, `search.md`, `auth.md`, `design-system.md`, `PROMPT_LOG.md`, `CLAUDE.md`.
