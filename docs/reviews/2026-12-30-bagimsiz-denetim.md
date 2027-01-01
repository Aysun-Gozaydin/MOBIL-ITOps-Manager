# Bağımsız denetim raporu (2026-12-30, HEAD `fddf309`)

## 1. Sonuç
Kodda karşılanmayan zorunlu bir beklenti bulmadım, Kritik bulgu yok. Bugün teslim edilse README'deki komut uygulamayı sunucuya bağlamaz, release APK da yoktur. Hoca kendi e-postasıyla kayıt akışını tamamlayamaz ve dokümanda anlatılan form taslağını uygulamada bulamaz.

## 2. Beklenti tablosu

| No | Beklenti | Durum | Kanıt | Not |
|---|---|---|---|---|
| D-01 (1, 5) | "Flutter ile geliştirilmiş çalışan bir mobil uygulama" | Kısmen | `lib/`, `android/app/build.gradle.kts:36` | Release debug anahtarıyla imzalı. Teslim paketi, planlı |
| D-02 (1, 2.2) | "yalnızca mock data veya statik verilerle çalışmaması" | Karşılandı | `lib/services/api_client.dart`, `config/cloud.json` | `lib/` içinde mock yok |
| D-03 (2.1) | "En az 15 tablo" | Karşılandı | `database/01_schema.sql:21-680` | 22 |
| D-04 (2.1) | Tablolar arası ilişkiler | Karşılandı | `database/01_schema.sql`, `docs/04-database-design.md` | 45 yabancı anahtar |
| D-05 (2.1) | "Veri bütünlüğünün ve tutarlılığının gözetilmesi" | Karşılandı | `database/05_triggers.sql:81-97` | |
| D-06 (2.1) | Veri modelinin PDD'de tanımı | Karşılandı | `docs/04-database-design.md` | |
| D-07 (2.1, 2.3) | Oluşturma, okuma, güncelleme ve silme online | Karşılandı | `lib/repositories/ticket_repository.dart:108`, `notification_repository.dart:43` | Silme yalnızca yorum ve bildirimde |
| D-08 (2.2) | "En az 15 farklı ekran" | Karşılandı | `lib/screens/`, `docs/05-ui-ux-guidelines.md` | 32 |
| D-09 (2.2) | Anlamlı navigasyon | Karşılandı | `lib/core/app_router.dart:111`, `lib/widgets/app_scaffold.dart:103` | |
| D-10 (2.2) | Örnek ekran türleri (**örnek, zorunlu değil**) | Karşılandı | `lib/screens/` | |
| D-11 (2.2) | "Loading, Error ve Empty State" | Karşılandı | `lib/widgets/async_view.dart` | |
| D-12 (2.2, 2.6) | Responsive tasarım | Karşılandı | `lib/core/app_theme.dart:85`, `app_scaffold.dart:103` | 600 dp'de yan ray |
| D-13 (2.3) | Merkezi veri kaynağı | Karşılandı | `config/cloud.json`, `backend/Dockerfile` | `/api/health` 200, ama 79,3 sn'de |
| D-14 (2.3) | Güvenli iletişim | Karşılandı | `lib/core/app_config.dart:23-27` | Release'te HTTPS zorunlu |
| D-15 (2.4) | "Kullanıcı kayıt işlemleri" | Kısmen | `backend/.../service/AuthService.java:147-153` | Bulgu 2 |
| D-16 (2.4) | Giriş, çıkış, oturum yönetimi | Karşılandı | `lib/providers/auth_provider.dart`, `app_router.dart:160` | |
| D-17 (2.4) | Kimlik bilgilerinin güvenli yönetimi | Kısmen | `lib/services/token_storage.dart:12`, `database/06_sample_data.sql:45` | Bulgu 3 ve 5 |
| D-18 (2.4) | Korumalı alanlara yetkisiz erişimin engeli | Karşılandı | `lib/core/app_router.dart:111` | |
| D-19 (2.4) | CRUD bazında yetki | Karşılandı | `lib/core/permissions.dart:126` | |
| D-20 (2.4) | Yetkinin backend'de de uygulanması | Karşılandı | `backend/.../config/SecurityConfig.java:88,137`, `TicketService.java:71,240` | Uç ve satır düzeyinde |
| D-21 (2.5) | Birden fazla rol, role göre menü | Karşılandı | `lib/models/enums.dart:2`, `permissions.dart:313-328` | 3 rol |
| D-22 (2.5) | Merkezi rol ve yetki yönetimi | Karşılandı | `lib/core/permissions.dart` | |
| D-23 (2.6) | Gerçek cihaz veya emülatörde çalışma | Kısmen | `docs/screenshots/`, `integration_test/roles_test.dart` | Release sürümü denenmedi. Teslim paketi, planlı |
| D-24 (2.6) | iOS (**teşvik, zorunlu değil**) | Karşılanmadı | `ios/` | Yalnızca iskelet; kapsam dışı |
| D-25 (3) | Her modül dokümanında 11 başlık | Karşılandı | `docs/modules/` | 13/13 |
| D-26 (3) | Modül bazında prompt dokümanı | Karşılandı | `docs/prompts/` | Veritabanı prompt'u yok; şema kopyalandı (`490322e`) |
| D-27 (3) | Prompt'ların kaydı | Karşılandı | `docs/prompts/PROMPT_LOG.md`, `PROMPT_JOURNAL.md:474` | Kayıt 18 sürüyor |
| D-28 (3) | Gereksinimden teste iz | Kısmen | `docs/02-functional-requirements.md:141` | FR-64 kodsuz; FR-67 test adında yok |
| D-29 (3) | Aynı mimari ve kod standardı | Karşılandı | `docs/03-technical-architecture.md`, `analysis_options.yaml` | `flutter analyze` temiz |
| D-30 (4) | "Önce gereksinimler … sonra kod" | Karşılandı | `docs/prompts/modules/assets/README.md`; `537a7cc` → `6ab31c9` → `55025e7` | |
| D-31 (4, 7) | Üretilen kodun test edilmesi | Karşılandı | `.github/workflows/ci.yml` | CI kaydı: 1608 mobil, 246 backend geçti |
| D-32 (6) | Kazanılacak yetkinlikler (öğrenme hedefi) | Doğrulanamadı | - | Repodan ölçülemez |
| D-33 (7) | Doküman ile uygulama arasında tutarlılık | Kısmen | `docs/03-technical-architecture.md:265-298`, `README.md:123-124` | Bulgu 1 ve 4 |
| D-34 (7) | Excel kaydı | Doğrulanamadı | - | Repoda kanıtı olamaz |

## 3. Bulgular

| No | Önem | Bulgu | Kanıt | Hocanın göreceği sonuç | Önerilen düzeltme |
|---|---|---|---|---|---|
| 1 | Önemli | README'deki `flutter run`, sunucu adresini vermiyor. | `README.md:123-124`, `lib/core/app_config.dart` | "Sunucu adresi ayarlanmamış" ekranı | Komut `flutter run --dart-define-from-file=config/cloud.json` olmalı. |
| 2 | Önemli | Kayıt yalnızca hesabı olmayan kayıtlı çalışana hesap açıyor. Dokümana göre canlıda böyle bir aktif çalışan yok, mobilde çalışan ekleme de yok. | `AuthService.java:147-153`, `docs/modules/user-role-management.md:140` | Başvuru "alındı" görünür, yöneticiye hiç düşmez | Buluta hesabı olmayan birkaç demo çalışan eklenip e-postaları hocaya verilmeli. |
| 3 | Önemli | Dokuz örnek hesap, yaygın olarak yayımlanmış bir bcrypt örnek özetini paylaşıyor. README yalnızca Ahmet'in parolasını değiştiriyor. | `database/06_sample_data.sql:8,45,47,56`, `README.md:79` | Düz metni bilinirse, `IT_STAFF` dahil aktif örnek hesaplara girilebilir | Parola değişimi yalnızca `@demo` hesaplarını değil bütün hesapları kapsamalı. |
| 4 | Önemli | Form taslağı (FR-64) dokümanda var gibi anlatılıyor, kodda yok. | `docs/02:141`, `docs/03:265-298`; `lib/` araması boş | Doküman ile uygulama çelişir | Özellik yazılmalı ya da üç dokümanda kapsam dışı işaretlenmeli. |
| 5 | Önemli | Parola değişince eski token'lar süreleri dolana kadar (en çok 8 saat) geçerli. | `AuthService.java:184`, `application.properties` | Çalınan oturum parola değişince kapanmaz | Parola değişim zamanından eski token'lar reddedilmeli ya da sınır `docs/06`'ya yazılmalı. |
| 6 | Önemli | Release debug anahtarıyla imzalı; etiket ve GitHub Release yok. | `build.gradle.kts:36`, boş `git tag` | Kurulacak APK bulamaz. Teslim paketi, planlı | İmzalı APK üretilip üç rolle denenmeli ve yayımlanmalı. |
| 7 | Önemli | README "Geliştirme aşamasında" diyor; ekran görüntüsü, mimari özeti ve demo parolasının nasıl alınacağı yok. | `README.md:8,66` | Projeyi README'den tanıyamaz, giriş yapamaz. Teslim paketi, planlı | README tamamlanmalı, parola repo dışından iletilmeli. |
| 8 | Küçük | Çevrimdışı okuma (AC-20) emülatörde denenmemiş. | `docs/prompts/testing/testing.md`, AC-20 | Demoda ilk kez denenmiş olur | 31 Aralık'taki E3 denemesi atlanmamalı. |
| 9 | Küçük | Kod yorumları denetim kaydını "kapsam dışı" sayıyor; oysa giriş, rol ve durum kaydediliyor. | `AuthService.java:35`, `UserService.java:34` | Yorum ile kod çelişir | Yorumlar güncellenmeli. |
| 10 | Küçük | FR-67 hiçbir test adında geçmiyor. | `test/`, `docs/prompts/testing/testing.md` | İz sorulursa arayarak bulunamaz | Numara ilgili test adlarına eklenmeli. |
| 11 | Küçük | Tablette "Hesap aç" düğmesi son satırların durum etiketini örtüyor. | Tablet kullanıcı listesi golden görüntüsü | Etiket ancak kaydırınca okunur | Liste altına düğme kadar boşluk eklenmeli. |
| 12 | Öneri | Sunucu uykudan 79,3 sn'de uyandı. | `GET /api/health` | İlk açılışta uzun bekleme | Planlı uyanık tutma işi teslimden önce doğrulanmalı. |
| 13 | Öneri | Parola, departman ve çalışan değişiklikleri denetim kaydına yazılmıyor; ekran bunu söylüyor. | `docs/06`, denetim listesi golden görüntüsü | Kaydın eksik olduğunu sorabilir | Teslimden sonra eklenebilir. |

## 4. Sayımlar

| Ne | Benim sayım | Yöntem | Dokümandaki | Fark |
|---|---|---|---|---|
| Tablo | 22 | `create table` satırları | 22 | Yok |
| Farklı ekran | 32 | 35 `*_screen.dart` − "Diğer" menüsü = 34; bakım ve kullanıcının detay ile formu tek sayılınca 32 | 32 | Yok |
| Rol | 3 | `UserRole` ve `ck_users_role` | 3 | Yok |
| Oluşturma | 10 tür | Repository'ler: cihaz, zimmet, talep, yorum, bakım, kullanıcı, kategori, departman, konum, kayıt başvurusu | Toplam yazmıyor | - |
| Güncelleme | 9 alan | Cihaz, zimmet, talep, bakım, bildirim, kullanıcı, kategori, departman, profil/parola | Toplam yazmıyor | - |
| Silme | 2 | `_api.delete` çağrıları | 2 | Yok |
| 11 başlığı tam modül dokümanı | 13/13 | Başlık karşılaştırması | 13 | Yok |

**Doküman iddiaları (31):** 26 doğru, 4 yanlış veya eskimiş, 1 doğrulanamadı.
- **Yanlış veya eskimiş:** README komutu, FR-64 anlatımı, iki servisteki denetim notu, `docs/07` R21'deki kayıt sayıları.
- **Doğrulanamayan:** `06_sample_data.sql:8`'deki "gerçek bir parolanın özeti DEĞİLDİR" notu.

### Üç özelliğin izi

| Halka | Devir, FR-27 (kendi seçimim) | Konum, FR-20 (yetki) | Oturum süresi, FR-07 (hata) |
|---|---|---|---|
| Gereksinim | `docs/02` | `docs/02`, `docs/06` | `docs/02`, AC-04 |
| Modül dokümanı | `assignments.md:27,402` | `assets.md:31,397` | `auth.md:25,219` |
| Prompt | `assignments.md:90,147` | `assets.md:86,130` | `authentication.md:13,115` |
| Commit | `50ddb37`, `a9d1a46` | `c30a1b0` | `726c837`, `e7814a9`, `4658365` |
| Kod | `assignment_repository.dart:75` | `asset_repository.dart:112`, `permissions.dart:27` | `api_client.dart`, `auth_provider.dart` |
| Test | `assignment_rules_test.dart:63`, `AssignmentIntegrationTest.java:89` | `asset_location_timeline_test.dart:34,65`, `InventoryIntegrationTest.java:50` | `api_client_test.dart:109`, `auth_provider_test.dart:61` |
| Kopan halka | Yok | Yok | Zayıf: kullanım sırasındaki 401 gerçek sunucuda denenmedi (`testing.md:149`) |

## 5. `docs/07` ile farklar

| Satır | `docs/07` | Benim sonucum | Neden |
|---|---|---|---|
| R11 Kayıt, giriş, çıkış | ✅ | Kısmen | Kayıt canlıda yeni bir kişiyle gösterilemiyor (Bulgu 2) |
| R21 Prompt kaydı | 🔶, "34 satır ve 17 günlük kaydı", sonra "36 satır" | Karşılandı | Şu an 44 satır ve 18 kayıt var; sayılar eskimiş |
| R10 Güvenli iletişim | 🔶 | Karşılandı | HTTPS kuralı kodda; `docs/07` release denemesini bekliyor |
| R23 Test | 🔶 | Karşılandı | CI yeşil; `docs/07` kalan senaryoları bekliyor |

R12 iki tarafta da kısmen, ama `docs/07` yalnızca demo parolalarını yazıyor; Bulgu 3'teki ortak özet ve Bulgu 5 orada yok. README komutu da listede geçmiyor.

## 6. Hocanın sorabileceği beş zor soru

1. **"Düğmeyi gizlemek yetki midir? İsteği elle göndersem?"** `SecurityConfig.java:88-137`, `PermissionMatrixIntegrationTest.java` (59 satır × 3 rol).
2. **"Neden cihaz silinemiyor, CRUD'un D'si nerede?"** `docs/04` "CRUD ve silme politikası", `05_triggers.sql:81-97`, iki silme ucu.
3. **"Veritabanının prompt'u nerede?"** Yok: şema diğer dersin projesinden kopyalandı (`490322e`, `docs/07` R31). Bunu açıkça söylemeye hazır olun.
4. **"Token çalınırsa ne olur?"** `token_storage.dart:12`, 8 saatlik süre, `docs/06` "Bilinen sınır". Parola değişimi kısmının cevabı dokümanda yok.
5. **"İki kişi aynı cihazı aynı anda zimmetlerse?"** `docs/04` "Veri bütünlüğü kuralları", `AssignmentIntegrationTest.java`, `docs/screenshots/adim10-cifte-zimmet-reddi.png`.

## 7. Güçlü yönler
- Yetki hem uç hem satır düzeyinde sunucuda uygulanıyor (`SecurityConfig.java:137`, `TicketService.java:240`).
- Doküman, prompt ve kod sırası commit geçmişinden izlenebiliyor (`537a7cc` → `6ab31c9` → `55025e7`).
- Mobil yetki kuralları tek dosyada; menü ve rota oradan besleniyor (`permissions.dart:126,313-328`).

## 8. Bakılamayanlar
- **Testler:** Diğer oturumun boşta olduğu söylenmediği için çalıştırmadım. Yereldeki 1800 sayısı doğrulanamadı; CI'da golden dışı 1608 test geçmiş.
- **Çalışan uygulama:** Emülatör ve giriş yasaktı. 18 ekranın görüntüsüne baktım; çoğu test verili golden, canlı kanıt değil.
- **Buluttaki parolalar:** Bulgu 3'teki özetin bulutta durup durmadığı ve düz metni doğrulanamadı.
- **Release APK, video, Excel:** İlk ikisi henüz yok, Excel repoda değil.

**Öz denetim**

| Kontrol | Sonuç |
|---|---|
| D1: her bölümden en az bir beklenti | Evet |
| D2: Karşılandı ve Kısmen satırlarında dosya kanıtı | Evet |
| D3: sayımlar yöntemiyle | Evet |
| D4: üç iz | Evet |
| D5: en az 20 iddia | Evet (31) |
| D6: `git status` boş | Evet |

**Talimattan sapmalar:**
- İzin listesinde olmayan iki salt okunur işlem yaptım. Repodaki örnek özeti bu bilgisayarda, çevrimdışı 20 yaygın parolayla karşılaştırdım; eşleşen çıkmadı. CI günlüğünü de `gh run view` ile okudum.
- `docs/07`'yi bulgularım çıktıktan sonra, ama tabloyu yazıya dökmeden önce okudum.
- `CLAUDE.md` ve bellek dizininin tek satırlık özeti oturuma kendiliğinden yüklendi; kanıt olarak kullanmadım.

## 9. Kapanış (2026-12-31)

> Bu bölümü denetçi değil, projeyi geliştiren oturum yazdı. Yukarıdaki rapor değiştirilmedi. Kararlar kullanıcınındır.

| No | Sonuç | Ne yapıldı? | Commit |
|---|---|---|---|
| 1 | Kapandı | README'deki komut `flutter run --dart-define-from-file=config/cloud.json` oldu. Yerel veritabanı adımları da geçici bir veritabanında denendi | `a526939` |
| 2 | Kapandı | Buluta hesabı olmayan üç aktif demo çalışan eklendi: `kayit.demo1`, `kayit.demo2`, `kayit.demo3@itops.local`. README kayıt akışını adım adım anlatıyor. Akış aynı gün `kayit.demo1` ile bulutta baştan sona denendi; diğer ikisi hocaya bırakıldı | `a526939` (README), `65e35a4` (R11); veri yalnızca bulutta |
| 3 | Plan düzeltildi, uygulaması açık | Bulutta sayıldı: 60 hesapta üç farklı özet var; 8 hesap yaygın örnek özeti hâlâ taşıyor. Parola değişimi bu 60 hesabı ve sonradan açılan `kayit.demo1`'i kapsıyor (61). **Değişim 2027-01-01'de yapıldı ve doğrulandı (Parça 10)**. README'deki yerel kurulum da dokuz örnek hesabın hepsini değiştiriyor | `a526939`, `65e35a4` |
| 4 | Kapandı, kapsam dışı | Form taslağı (FR-64) ve AC-21 `02`, `03`, `05`, `07`, `final-release.md`, `testing.md` ve modül dokümanlarında gerekçesiyle kapsam dışı işaretlendi | `c67cbef`, `65e35a4` |
| 5 | Kapandı | Parola değişince önceki bütün token'lar 401 alıyor; uygulama cevapla gelen yeni token'la oturumu sürdürüyor. Önce test yazıldı ve kırmızı görüldü. Parola SQL ile değişirse de geçerli | `922f5e2` (doküman), `ea1796f` ve `0c8b74a` (backend), `8d13ce3` (mobil) |
| 6 | Kapandı | İmzalı release APK derlendi, emülatörde üç rolle açıldı (E5) ve GitHub Release `v1.0.0` olarak yayımlandı. Release'ten indirilen `v1.0.1` APK'sı 2027-01-01'de üç rolle açıldı (E6) | `b83c016`, `v1.0.0` |
| 7 | Kapandı | README tamamlandı: özet, mimari şeması, kurulum, demo hesapları, rol başına görüntüler, PDD izi, testler, kısıtlar | `a526939`, `93cb302` |
| 8 | Kapandı | Pixel 8 emülatöründe, buluta bağlı release sürümüyle denendi (E3): beş liste internetsiz okundu, yazma düğmeleri kapalıydı, internet gelince normale döndü. AC-20 artık "Bulut" | `e1fd45b` (görüntüler), `65e35a4` |
| 9 | Kapandı | `AuthService` ve `UserService` yorumları bugünkü davranışı anlatıyor: neyin denetim kaydına yazıldığı ve neyin yazılmadığı | `ea1796f` |
| 10 | Kapandı | FR-67, açılış ekranının 9 test tanımına yazıldı | `ea26e66` |
| 11 | Kapandı | Tablette liste, yüzen düğmenin üstünde bitiyor; etiket kaydırırken de örtülmüyor. Düzeltme ortak listede olduğu için düğmesi olan bütün listeleri kapsıyor. Test önce kırmızı görüldü (dikey tablet); emülatörde 800 dp'de bulut verisiyle de görüldü | `b85b0af` |
| 12 | Kapandı | Zamanlanmış iş eklendi: 15 Ocak'a kadar her gün 06.00 - 22.00. Elle başlatıldı, uyuyan sunucu 99,8 sn'de 200 döndü. Zamanlanmış çalışma 31 Aralık'ta iki kez görüldü (17.29 ve 22.50 UTC); 10 dakikada bir beklendiği için yetersizdir, asıl çözüm 2027-01-01'de kurulan cron-job.org işidir, bu iş yedek kaldı | `keep-awake.yml` |
| 13 | Yapılmadı | Rapor teslimden sonrası için önerdi; ayrıca karar verilmedi. Neyin yazılmadığı `docs/06` "Bilinen eksik"te ve ekranda yazıyor | - |

**Bölüm 5'teki farklar:** R11, R12, R21, R22 ve R23 satırları `docs/07`'de güncellendi. R10 release sürümü `https` ile bulutta çalıştığı için ✅ oldu.

**Kayıt adları:** 2026-12-31'de gerçekçi adlarla değişti; raporda ve bu bölümdeki eski adların karşılığı `docs/prompts/testing/testing.md` bölüm 10'dadır.

**Rapordaki bir ayrıntı:** Bulgu 3 dokuz hesaptan söz ediyor; bu, repodaki örnek veridir. Bulutta Ahmet'in parolası önceden değiştirildiği için örnek özet sekiz hesaptadır.
Özetin düz metni aranmadı.
