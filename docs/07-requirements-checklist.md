# İster Kontrol Listesi ve Yol Haritası

> Projeye her devam edildiğinde önce bu dosya okunur, adım bitince güncellenir.
> Kaynak: `docs/00-hoca-duyurusu.md`. Bir ister yalnızca **çalıştığı denenmişse** ✅ olur.

**Durum işaretleri:** ⬜ başlanmadı · 🔶 kısmen, sürüyor veya mobilde henüz denenmedi · ✅ tamam ve denendi (doküman isterlerinde: yazıldı ve onaylandı)

**Son güncelleme:** 2026-12-31 · **Sıradaki adım:** Adım 14b, Parça 9: teslim paketi, 31 Aralık öğleden sonra (`prompts/final-release.md`; Parça 1 - 7 yapıldı, Parça 8 kapsam dışı) · **Teslim:** 2027-01-01

## 1. İsterler

| No | İster | Duyuru bölümü | Duyurudaki dayanak | Durum | Kanıt | Not |
|---|---|---|---|---|---|---|
| R01 | Flutter + Dart ile mobil uygulama | 1, 5 | "Flutter ile geliştirilmiş çalışan bir mobil uygulama" | 🔶 | `lib/`, `pubspec.yaml`, `docs/screenshots/adim7-admin-ana-sayfa.png` | Temel, Auth, menü, ana sayfa, cihaz, talep, zimmet, bildirim, profil, ayarlar, bakım, raporlar, yönetim ekranları ve genel arama emülatörde çalışıyor (2026-12-28). Release sürümü Adım 14'te. **Parça 1 (2026-12-28):** eksik kalan, release APK'nın üç rolle denenmesi: Parça 9 ve 11. **2026-12-31:** imzalı APK üç rolle açıldı (E5); Release'ten indirip kurma (E6) Parça 11'de |
| R02 | En az 15 anlamlı, ilişkili tablo | 2.1, 4, 5 | "En az 15 tablo veya koleksiyon tasarlanması"<br>"Tablolar veya koleksiyonlar arasındaki ilişkilerin belirlenmesi" | ✅ | `docs/04-database-design.md` (ER şeması), `database/01_schema.sql` | 22 tablo tasarlandı, bulutta kurulu. Tabloları kullanan modül ekranları tamam (2026-12-28): son olarak `users`, `asset_categories`, `departments`, `audit_logs`. **Parça 1 (2026-12-28):** 22 tablonun kolonları `04` ile karşılaştırıldı, fark yok; 45 FK. 18 tablo ekranda doğrudan, 4'ü (`fault_records`, `suppliers`, `purchases`, `warranty_service_records`) cihaz detayında ve yaşam döngüsünde kullanılıyor |
| R03 | CRUD işlemleri (silme dahil) online | 2.1, 2.3 | "Veri oluşturma, okuma, güncelleme ve silme işlemleri online olarak gerçekleştirilmelidir." | ✅ | Backend: `backend/src/test/java/com/itops/manager/integration/TicketIntegrationTest.java`, `backend/src/test/java/com/itops/manager/integration/NotificationAuditIntegrationTest.java`. Mobil: `lib/repositories/asset_repository.dart`, `docs/screenshots/adim8-cihaz-eklendi.png`, `docs/screenshots/adim8-fatura-korundu.png`, `lib/repositories/ticket_repository.dart`, `test/screens/tickets/`, `docs/screenshots/adim9-*.png` | Backend'de yorum ve bildirim silme var, testli (E1). Mobilden cihaz ekleme, okuma ve güncelleme bulutla denendi (2026-12-26); talepte ekleme, okuma, güncelleme ve yorum silme de denendi (Adım 9). Zimmetleme, iade, devir ve onay da denendi (2026-12-27). Bildirim silme ve telefon güncelleme bulutta denendi (2026-12-28, `lib/repositories/notification_repository.dart`, `docs/screenshots/adim11-geri-al.png`). Bakım planlama, güncelleme ve durum akışı bulutta denendi (2026-12-28, `lib/repositories/maintenance_repository.dart`). Kategori ve departman ekleme ve güncelleme, kullanıcı onayı, rol ve hesap durumu da denendi (2026-12-28, `docs/prompts/administration-and-search.md` bölüm 10) |
| R04 | Veri modelinin PDD dokümanında tanımı | 2.1 | "Veri modellerinin ve alanlarının tanımlanması"<br>"Veri modelinin PDD dokümanlarında tanımlanması" | ✅ | `docs/04-database-design.md` ("Tabloların alanları") | Onaylı (2026-12-16) |
| R05 | En az 15 farklı ekran | 2.2, 4, 5 | "En az 15 farklı ekran geliştirilmesi" | ✅ | `docs/05-ui-ux-guidelines.md`, `lib/screens/auth/`, `lib/screens/home/home_screen.dart`, `lib/screens/assets/`, `lib/screens/startup/`, `lib/screens/intro/`, `lib/screens/help/`, `lib/screens/about/`, `lib/screens/tickets/`, `lib/screens/assignments/`, `lib/screens/notifications/`, `lib/screens/profile/`, `lib/screens/settings/`, `lib/screens/maintenance/`, `lib/screens/reports/`, `lib/screens/users/`, `lib/screens/categories/`, `lib/screens/departments/`, `lib/screens/audit/`, `lib/screens/search/` | Planlanan 32 ekranın hepsi yazıldı ve emülatörde açıldı (2026-12-28; arıza ekranları kapsam dışı): (giriş, kayıt, parola, ana sayfa, cihaz listesi, cihaz detayı, cihaz formu, QR okutma, açılış, tanıtım, yardım, hakkında, talep listesi, talep detayı, yeni talep, zimmet listesi, zimmet detayı, zimmet formu, bildirimler, profil, ayarlar, bakım listesi, bakım detayı / formu, raporlar, kullanıcı listesi, kullanıcı detayı / hesap açma, kategori listesi ve formu, departman listesi ve formu, denetim kaydı, genel arama). "Diğer" ve boş bölüm sayfaları sayılmaz |
| R06 | Anlamlı navigasyon akışı | 2.2, 4 | "Ekranlar arasında anlamlı navigasyon akışının oluşturulması" | ✅ | `docs/05-ui-ux-guidelines.md` (akış şeması), `lib/core/app_router.dart`, `lib/widgets/app_scaffold.dart`, `test/core/app_router_test.dart`, `test/screens/navigation_test.dart`, `docs/screenshots/adim7-admin-diger.png` | Oturum akışı, alt menü, yan ray ve "Diğer" emülatörde denendi. Cihazlarda liste → detay → form akışı ve taleplerde ana sayfa kartı → liste → detay → cihaz akışı da denendi (2026-12-26). Bütün modüller menüden, ana sayfadan ve genel aramadan açılıyor; boş bölüm sayfası kalmadı (2026-12-28, `docs/screenshots/adim13-tumunu-gor.png`) |
| R07 | Loading / Error / Empty durumları | 2.2 | "Loading, Error ve Empty State durumlarının ele alınması" | ✅ | `lib/widgets/async_view.dart`, `test/widgets/async_view_test.dart`, `test/screens/home/home_screen_test.dart`, `test/screens/assets/asset_list_screen_test.dart`, `docs/screenshots/adim5-sunucu-uyaniyor.png`, `docs/screenshots/adim7-internetsiz-yenileme.png`, `docs/screenshots/adim8-internetsiz-liste.png`, `docs/screenshots/adim8-arama-bos.png` | Emülatörde açılışın bekleme ve hata durumları, cihaz listesinin hata ve boş arama durumları görüldü. Ana sayfanın dört durumu testli. İskelet yükleme ve çizimli boş/hata durumları Adım 8.5'te yazıldı ve testli (`test/widgets/design_components_test.dart`). Talep listesinin hata ve boş durumları emülatörde görüldü (`docs/screenshots/adim9-baglanti-yok.png`). Kalan modüllerin dört durumu testli; internetsiz kullanıcı listesi ve sonuçsuz arama emülatörde görüldü (2026-12-28, `docs/screenshots/adim13-baglanti-yok.png`) |
| R08 | Responsive tasarım, UX ve görsel kalite | 2.2, 2.6 | "Farklı ekran boyutlarına uygun responsive tasarım yaklaşımının benimsenmesi"<br>"Kullanıcı deneyimine (UX) ve görsel tasarıma önem verilmesi"<br>"Mobil cihazların ekran boyutları ve kullanım alışkanlıkları dikkate alınmalıdır." | ✅ | `docs/05-ui-ux-guidelines.md`, `lib/core/app_theme.dart`, `test/screens/auth/auth_screens_test.dart`, `test/screens/navigation_test.dart`, `test/screens/home/home_screen_test.dart`, `docs/screenshots/adim7-tablet-800dp.png`, `docs/screenshots/adim7-yatay.png`, `docs/screenshots/adim8-tablet-800dp-detay.png`, `docs/screenshots/adim8-yatay-liste.png`, `test/accessibility/`, `docs/screenshots/final-talkback-*.png` | Auth ekranları, menü ve ana sayfa 360 - 1000 dp, cihaz ekranları 360 - 800 dp arasında testli. Menü, ana sayfa, cihaz listesi ve detayı emülatörde 800 dp ve yatayda denendi; gerçek tablet denenmedi, son kontrol Adım 14'te. Tasarım sistemi (`docs/modules/design-system.md`) uygulandı: 32 golden görüntü, en düşük yazı kontrastı 5,12, koyu tema, 800 dp ve yatay emülatörde görüldü (`docs/screenshots/adim85-*.png`). Talep ekranları da 800 dp ve yatayda görüldü (`docs/screenshots/adim9-*.png`). Yönetim ve arama ekranları koyu temada, 800 dp ve yatayda görüldü; yatayda listelerin üst kısmındaki kayma düzeltildi (2026-12-28, `docs/screenshots/adim13-*.png`) **Parça 4 (2026-12-29):** erişilebilirlik (NFR-10) denetlendi: 31 ekranda dokunma alanı, etiket, kontrast ve öğe türü, %130 ve %200 yazı testli; TalkBack ile beş ekran gezildi. Bulunan altı sorun düzeltildi. **Parça 5 (2026-12-29):** son cila (C1 - C8) bitti: ikon ve açılış, role göre avatar, düğmeyi örtmeyen şerit, yatay hizalar 40 sahnede testli |
| R09 | Online backend, merkezi veri, mock/statik veri yok | 1, 2.2, 2.3, 4, 5 | "uygulamanın yalnızca mock data veya statik verilerle çalışmaması ve gerçek bir backend entegrasyonuna sahip olmasıdır"<br>"API veya backend entegrasyonlarının gerçekleştirilmesi"<br>"Kullanıcıya ait veriler merkezi bir veri kaynağında tutulmalıdır." | ✅ | `backend/Dockerfile`, `config/cloud.json`, `lib/services/api_client.dart`, `lib/repositories/`, `test/repositories/dashboard_repositories_test.dart`, `test/repositories/asset_repository_test.dart`, `docs/screenshots/adim5-sunucu-hazir.png`, `docs/screenshots/adim7-admin-ana-sayfa.png` | Canlı: Render (`https://mobil-itops-manager.onrender.com`) + Neon. Auth, ana sayfa, cihaz, talep, zimmet, bildirim, profil, bakım ve raporlar buluttan çalışıyor; rapor değerleri API cevabıyla karşılaştırıldı (2026-12-28, `docs/screenshots/adim12-*.png`). Yönetim ekranları ve genel arama da buluttan çalışıyor, sayıları API ile aynı (2026-12-28). **Parça 1 (2026-12-28):** `lib/` sahte ve sabit veri için tarandı, bulunmadı; mobilin çağırdığı 64 ucun hepsi backend'de var. **Parça 3b (2026-12-29):** üç rolün `integration_test`'i emülatörde bulutla iki kez geçti |
| R10 | Güvenli iletişim | 2.3 | "Backend ile mobil uygulama arasındaki iletişim uygun güvenlik standartlarına göre gerçekleştirilmelidir." | ✅ | `docs/03-technical-architecture.md`, `lib/core/app_config.dart`, `test/core/app_config_test.dart`, `backend/src/test/java/com/itops/manager/controller/SecurityWebMvcTest.java` | HTTPS canlıda denendi: geçerli sertifika, `http` → `https`, tokensız istek 401. Backend → Neon `verify-full`. **2026-12-31:** release sürümü emülatörde bulutla `https` üzerinden çalıştı; `http` adresini reddetmesi testli (`app_config_test.dart`). **Parça 1 (2026-12-28):** repo geçmişinde demo parolası, JWT ve veritabanı parolası arandı, bulunmadı. Demo parolalarının değişimi R12'de izlenir (Parça 10) |
| R11 | Kayıt, giriş, çıkış | 1, 2.4, 4, 5 | "Kullanıcı kayıt işlemleri"<br>"Kullanıcı giriş ve çıkış işlemleri" | ✅ | `docs/modules/auth.md`, `lib/screens/auth/`, `test/screens/auth/auth_screens_test.dart`, `docs/screenshots/adim6-giris-hatali.png`, `docs/screenshots/adim6-kayit-kurallari.png` | Emülatörde bulutla üç rolle denendi (2026-12-25). Onaylanan başvurunun girişi ve kapatılan hesabın reddi de denendi (2026-12-28, `docs/screenshots/adim13-kapali-hesap-giris.png`). **Denetim (Bulgu 2):** canlıda hesabı olmayan çalışan kalmadığı için kayıt yeni biriyle gösterilemiyordu. 2026-12-31'de üç demo çalışan eklendi (`kayit.demo1` - `3@itops.local`); `kayit.demo1` ile akış aynı gün bulutta baştan sona denendi (`docs/screenshots/final-kayit-*.png`). `kayit.demo2` ve `kayit.demo3` hocaya bırakıldı, adımlar README'de |
| R12 | Oturum yönetimi, kimlik bilgisinin güvenli saklanması | 2.4 | "Oturum yönetimi"<br>"Kullanıcı kimlik bilgilerinin güvenli şekilde yönetilmesi" | 🔶 | `lib/providers/auth_provider.dart`, `lib/services/token_storage.dart`, `test/providers/auth_provider_test.dart`, `docs/screenshots/adim8-oturum-suresi-doldu.png` | Oturumun sürmesi ve çıkışta silinmesi emülatörde denendi. Ertesi gün açılışta "Oturumunuzun süresi doldu" mesajı görüldü (2026-12-26) **Parça 1 (2026-12-28):** eksik kalan, yeni demo parolalarıyla giriş: Parça 10. **Denetim:** değişim, yaygın bir örnek özeti paylaşan hesaplar dahil bütün örnek hesapları kapsar (Bulgu 3). Parola değişince önceki token'lar artık 401 alır (Bulgu 5, `docs/06`, `AuthIntegrationTest`) |
| R13 | Korumalı ekranlara yetkisiz erişimin engellenmesi | 2.4 | "Yetkisiz kullanıcıların uygulama içerisindeki korumalı alanlara erişiminin engellenmesi" | ✅ | `lib/core/app_router.dart` (`redirectFor`), `test/core/app_router_test.dart`, `test/core/asset_routes_test.dart`, `test/core/app_menu_test.dart`, `test/screens/navigation_test.dart` | Oturumu olmayan girişe yönleniyor. Yetkisiz bölüm ana sayfaya yönleniyor (bütün bölümler ve form adresleri × 3 rol testli, `test/core/catalog_routes_test.dart`; emülatörde menü gizlediği için adrese elle gidilemedi) **Parça 1 (2026-12-28):** bütün rotalar `permissions.dart`'a bağlı, testler geçiyor. **Parça 3b (2026-12-29):** telefonda bulutla `EMPLOYEE` 12, `IT_STAFF` 4 yetkisiz adresten ana sayfaya yönlendi (`integration_test/roles_test.dart`, I4) |
| R14 | Ekran/modül ve CRUD bazında yetki | 1, 2.4, 2.5, 4, 5 | "Ekran ve modül bazında erişim kontrolü"<br>"İşlem bazında yetkilendirme (Create, Read, Update, Delete)"<br>"Yetkisiz işlemlerin engellenmesi" | ✅ | `docs/06-authentication-authorization.md`, `lib/core/permissions.dart`, `test/core/permissions_test.dart`, `test/core/app_menu_test.dart` | Yetki tablosu hazır ve testli. Bölüm bazında menü ve rotada, cihaz, talep ve zimmette işlem düğmelerinde kullanılıyor ve üç rolle denendi (2026-12-27); bildirim ve profilde herkes yalnızca kendi kaydında; bakım ve raporlar çalışanda yok, maliyet raporu yalnızca yöneticide; BT personeli kullanıcıları yalnızca görür, kategorileri yönetir, departman ve denetim kaydı yalnızca yöneticide (2026-12-28, `docs/screenshots/adim13-bt-kullanici-detayi.png`) |
| R15 | Yetkinin backend'de de uygulanması | 2.4 | "Yetkilendirme kurallarının backend tarafında da uygulanması"<br>"yalnızca mobil uygulamada buton veya ekran gizleyerek yetkilendirme yapılmamasıdır" | ✅ | `backend/src/main/java/com/itops/manager/config/SecurityConfig.java`, `backend/src/test/java/com/itops/manager/integration/PermissionMatrixIntegrationTest.java` | 59 satır × 3 rol testli (2026-12-28); canlıda 18/18 denendi (2026-12-18). Denetim kaydında `IT_STAFF` 403, kapatılan hesabın token'ı 401 aldı (canlı, 2026-12-28). **Parça 1 (2026-12-28):** `06` tablosu, mobil yetki dosyası ve backend testi karşılaştırıldı, fark yok. **Parça 3b (2026-12-29):** telefondan gönderilen yetkisiz isteklerin hepsi buluttan 403 aldı: `EMPLOYEE` 21, `IT_STAFF` 8 (`integration_test/roles_test.dart`, I5) |
| R16 | Çoklu rol, role göre farklı menü/ekran | 2.5, 4, 5 | "Birden fazla kullanıcı rolünün tanımlanması"<br>"Her rol için farklı erişim yetkilerinin belirlenmesi"<br>"Kullanıcıların rollerine göre farklı ekran veya menüler görmesi" | ✅ | `docs/06-authentication-authorization.md` ("Roller"), `lib/core/app_menu.dart`, `test/core/app_menu_test.dart`, `test/screens/navigation_test.dart`, `docs/screenshots/adim7-bt-diger.png`, `docs/screenshots/adim7-calisan-diger.png`, `docs/screenshots/adim7-calisan-ana-sayfa.png` | Üç rol var: `ADMIN`, `IT_STAFF`, `EMPLOYEE`. Role göre menü ve ana sayfa emülatörde üç rolle denendi (2026-12-25). Duyurudaki "yalnızca görüntüleyen" rol örnektir, zorunlu değildir |
| R17 | Rol/yetki yönetiminin merkezi olması | 2.5 | "Rol ve yetki yönetiminin merkezi bir yapı üzerinden gerçekleştirilmesi" | ✅ | `lib/core/permissions.dart`, `test/core/permissions_test.dart` | Tek yetki tablosu; menü ve rota koruması buradan üretiliyor. Rol uygulamadan değiştirildi ve denetim kaydında göründü (2026-12-28, `lib/screens/users/`, `docs/screenshots/adim13-rol-degistirme.png`) |
| R18 | Android veya iOS'ta sorunsuz çalışma | 1, 2.6, 4, 5 | "Uygulama gerçek cihazda veya uygun bir emülatörde çalıştırılabilmelidir."<br>"Uygulamanın temel fonksiyonları hedef platformda sorunsuz çalışmalıdır." | 🔶 | `android/`, `docs/screenshots/adim5-sunucu-hazir.png` | Hedef Android. Pixel 8, API 36 emülatöründe açıldı. Temel fonksiyonların tamamı Adım 14'te denenecek. **Parça 1 (2026-12-28):** eksik kalan, release APK (Parça 9); 2026-12-31'de üç rolle denendi (E5), E6 Parça 11'de. **Parça 3b (2026-12-29):** `integration_test` emülatörde bulutla geçti; örnek senaryo baştan sona tek akışta denendi (AC-15) |
| R19 | Kapsamlı PDD dokümantasyonu | 3, 5 | "Projenin analiz, mimari ve modül gereksinimlerini içeren kapsamlı PDD dokümantasyonu" | 🔶 | `docs/01-project-overview.md`, `docs/02-functional-requirements.md`, `docs/03-technical-architecture.md`, `docs/04-database-design.md`, `docs/05-ui-ux-guidelines.md`, `docs/06-authentication-authorization.md`, `docs/modules/` | `01`-`06` ve bütün modül dokümanları onaylı. **Parça 1 (2026-12-28):** `01`-`07` ve 13 modül dokümanı kodla karşılaştırıldı, farklar düzeltildi. `testing.md` onaylandı. Parça 7'nin dokümanları güncellendi (2026-12-29); Parça 8 bitince kapanır |
| R20 | Her modül dokümanında 11 başlık | 3 | "Modülün amacı ve kapsamı"<br>"Kodlama standartları ve mimari kurallar" | ✅ | `docs/modules/auth.md`, `docs/modules/dashboard.md`, `docs/modules/assets.md`. `docs/modules/design-system.md`, `docs/modules/tickets.md`, `docs/modules/assignments.md`, `docs/modules/notifications.md`, `docs/modules/profile-settings.md`, `docs/modules/maintenance.md`, `docs/modules/reporting.md`, `docs/modules/user-role-management.md`, `docs/modules/administration.md`, `docs/modules/search.md` | 13 dosyanın hepsinde 11 başlık var, hepsi dolu ve onaylı (2026-12-28). Alıntılar 11 maddenin ilki ve sonuncusudur |
| R21 | Prompt'ların kaydı ve izlenebilirliği | 3, 5, 7 | "Yapay zekâya hangi aşamada, hangi komutların verildiğinin kayıt altına alınması."<br>"Proje boyunca kullanılan prompt'lar ve bunların geliştirme sürecindeki etkileri takip edilebilir olmalıdır." | 🔶 | `docs/prompts/PROMPT_LOG.md`, `docs/prompts/PROMPT_JOURNAL.md`, `docs/prompts/PROMPT_STANDARD.md` | Kayıt defterinde 46 satır, günlükte 18 kayıt var (2026-12-31); kayıt proje sonuna kadar sürer. Standart, her prompt'ta "Sonuç ve sapmalar" bölümünü zorunlu tutar. Denetim bu isteri karşılanmış saydı; genel özet ve son kayıtlar Parça 11'de |
| R22 | Gereksinim → prompt → kod → test izi | 3 | "Gereksinimlerden prompt'lara, prompt'lardan kodlara ve testlere kadar geliştirme sürecinin takip edilebilmesi." | 🔶 | `docs/02-functional-requirements.md` (FR numaraları), `docs/prompts/authentication.md`, `git log` | Adım 5'ten beri kod commit'lerinde FR/NFR numarası var; bütün modüllerde uygulandı (2026-12-28). **Parça 1 (2026-12-28):** FR-01 - FR-62 ve FR-67 - FR-76'nın hepsinde modül dokümanı, prompt, commit ve test bulundu (o gün FR-67 testlerinin adında numara yoktu). FR-63'ün dokümanı, prompt'u, commit'i ve testi var (Parça 7, 2026-12-29). **2026-12-31:** FR-67 testlerin adına yazıldı (Bulgu 10); FR-64 kapsam dışı (Bulgu 4), FR-65 ve FR-66 gibi. Kapsamdaki her FR'nin izi tamam |
| R23 | Üretilen kodun incelenmesi ve test edilmesi | 4, 7 | "Yapay zekâ tarafından üretilen kodlar mutlaka incelenmeli ve test edilmelidir."<br>"Geliştirilen ekranların, iş kurallarının ve kullanıcı senaryolarının test edilmesi." | 🔶 | `test/`, `backend/src/test/`, `.github/workflows/ci.yml`, [ilk CI çalışması](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/runs/51957589554), `docs/prompts/authentication.md` ve `docs/prompts/navigation-and-roles.md` ("Sonuç ve notlar"), `docs/prompts/testing.md` | Son çalıştırmalar (2026-12-31): mobil 1805 test yerelde (110 golden dahil), backend 252 test; her push'ta GitHub'da golden ve piksel kontrastı dışındaki mobil testler ile backend testlerinin tamamı. İlk CI çalışması iki işte de yeşil (2026-12-26). Bütün kullanıcı senaryoları Adım 14'te. **Parça 1 (2026-12-28):** 1229 mobil ve 246 backend testi geçti; Parça 7'den sonra mobil 1800. AC tablosu çıkarıldı: **Parça 3b (2026-12-29):** kapsamdaki 30 kriterin 27'si bulutta denendi (5'i kısmen), 1'i testli, 2'si eksik (AC-20, AC-21). **Parça 7 (2026-12-29):** AC-20 artık testli, emülatör denemesi 31 Aralık (E3); eksik yalnızca AC-21. **2026-12-31:** AC-21 kapsam dışı; AC-20 emülatörde bulutla denendi (E3). Kapsamdaki 29 kriterin 28'i bulutta (5'i kısmen), 1'i testli (AC-13). Denetim bu isteri karşılanmış saydı; son tur Parça 11'de |
| R24 | Doküman ile kodun tutarlı kalması | 7 | "Prompt dokümanları ile uygulamanın gerçek durumu arasında tutarlılık korunmalıdır." | 🔶 | `test/core/permissions_test.dart` (yetki dokümanındaki tablonun testteki karşılığı), `docs/prompts/authentication.md` ("Sonuç ve notlar") | Her adımın sonunda kontrol edilir. **Parça 1 (2026-12-28):** bulunan farklar düzeltildi (liste: `prompts/final-release.md` bölüm 10). Kod değişen her parçadan sonra yeniden bakılır; son kontrol Parça 11 |
| R25 | Excel'e ad, açıklama, GitHub linki (10 Aralık 23:59) | 7 | "BU BİLGİLER PROJENİZİN ADI, PROJENİZİN AÇIKLAMASI VE PROJENİZ İÇİN AÇTIĞINIZ GITHUB REPOSUNUN LİNKİNİ İÇERMEKTEDİR." | ✅ | Kullanıcı teyidi (2026-12-16); Excel repoda değil | Repo: `https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager` |
| R26 | Konunun ve temel iş ihtiyacının belirlenmesi | 4 | "Geliştirilecek mobil uygulamanın konusunun ve temel iş ihtiyaçlarının belirlenmesi." | ✅ | `docs/01-project-overview.md` ("Problem ve çözüm", "Örnek senaryo") | Onaylı (2026-12-16) |
| R27 | Veri bütünlüğü ve tutarlılığı | 2.1 | "Veri bütünlüğünün ve tutarlılığının gözetilmesi" | ✅ | `docs/04-database-design.md` ("Veri bütünlüğü kuralları"), `database/01_schema.sql`, `database/05_triggers.sql`, `backend/src/test/java/com/itops/manager/integration/AssignmentIntegrationTest.java` | Kısıt ve trigger'lar kurulu, backend testli. Mobilden çakışma denemesi (AC-08) bulutta yapıldı: ikinci zimmet reddedildi, kayıt oluşmadı (2026-12-27, `docs/screenshots/adim10-cifte-zimmet-reddi.png`). Aynı cihazda ikinci bakımın başlatılması da reddedildi (2026-12-28, `docs/screenshots/adim12-ikinci-bakim-red.png`). Benzer kategori adı ve cihazı olan kategorinin türü (AC-17), çalışanı olan departmanın pasife alınması (AC-18) engellendi (2026-12-28, `docs/screenshots/adim13-benzer-ad.png`, `adim13-departman-calisanli.png`). **Parça 1 (2026-12-28):** kural tablosu ve backend testleri gözden geçirildi; AC-08, AC-17 ve AC-18 bulutta denenmişti |
| R28 | Duyurudaki örnek ekran türleri (örnek, zorunlu değil) | 2.2 | "Örnek ekran türleri:" | ✅ | `docs/05-ui-ux-guidelines.md` ("Ekran listesi"), `lib/screens/auth/`, `lib/screens/home/home_screen.dart`, `lib/screens/users/`, `lib/screens/search/` | 10 türün hepsi yazıldı ve emülatörde denendi; son tür olan kullanıcı ve rol yönetimi 2026-12-28'de |
| R29 | Önce gereksinim, sonra kod | 4, 7 | "Önce gereksinimler netleştirilmeli, sonra kod üretimine geçilmelidir." | ✅ | `git log`: `b1ea3ef` (doküman) → `1ee2545` (prompt) → `e7814a9` (kod) | Auth'ta uygulandı. Adım 7'de de aynı sıra izlendi: `70e8d38` → `5930083` → `2bef878`. Adım 13'e kadar her modülde aynı sıra izlendi (son: `1b4860e` → `dd2b5b8`) **Parça 1 (2026-12-28):** Adım 8-13'ün 10 modülünde ilk commit sırası denetlendi: doküman ve prompt her birinde koddan önce |
| R30 | Düzenli ve sürdürülebilir doküman yapısı (.md / .txt) | 1, 3, 5 | "düzenli ve sürdürülebilir bir dokümantasyon yapısı oluşturulmalıdır"<br>"Bu dokümanlar Markdown (.md) veya Text (.txt) formatında hazırlanabilir." | ✅ | `docs/`, `docs/modules/`, `docs/prompts/`, `README.md` | Klasör yapısı duyurudaki örneğe uyuyor. **Parça 1 (2026-12-28):** boş şablon kalmadı; `testing.md` onaylandı |
| R31 | Modül bazında ayrıntılı prompt dokümanı | 3, 4, 7 | "Her modülün prompt dokümanı ilgili modülün kapsamını açıkça tanımlamalıdır."<br>"Modül ve özellik bazında AI prompt dokümanlarının oluşturulması." | ✅ | `docs/prompts/project-setup.md`, `docs/prompts/api-client.md`, `docs/prompts/authentication.md`, `docs/prompts/navigation-and-roles.md`, `docs/prompts/assets.md`, `docs/prompts/design-system.md`, `docs/prompts/tickets.md`, `docs/prompts/assignments.md`, `docs/prompts/notifications-profile-settings.md`, `docs/prompts/maintenance-reports.md`, `docs/prompts/administration-and-search.md`, `docs/prompts/PROMPT_STANDARD.md` | 11 prompt dosyası (ve `ci.md`) dolu. Adım 8'den itibaren her modül prompt'u standarda uyar. Backend kopyalandığı için veritabanı prompt'u yok. **Parça 1 (2026-12-28):** `testing.md` ile 11 prompt dosyasında standardın 10 bölümü sırayla var; `testing.md` onaylandı |
| R32 | Modüllerin aynı mimari ve kod standardında olması | 3 | "Farklı modüllerin aynı mimari ve kodlama standartlarına göre geliştirilmesinin sağlanması."<br>"Projeye yeni özellikler eklendiğinde mevcut mimarinin ve gereksinimlerin korunabilmesi." | ✅ | `docs/03-technical-architecture.md` ("Kodlama standartları"), `CLAUDE.md`, `analysis_options.yaml`, `lib/` | Bütün modüller (Auth, ana sayfa, cihaz, talep, zimmet, bildirim, profil ve ayarlar, bakım, raporlar, yönetim, genel arama) aynı katmanlarla ve ortak bileşenlerle yazıldı; sabit renk ve ölçü taraması 0 (`test/core/design_tokens_test.dart`). Her modülde kontrol edilir. **Parça 1 (2026-12-28):** katman kuralı denetlendi: `dio` yalnızca `ApiClient`'ta, ters yönde import yok. **Parça 5 (2026-12-29):** 300 satırı aşan beş dosya bölündü |
| R33 | Mimariyi etkileyen değişiklikte dokümanın güncellenmesi | 7 | "Mevcut mimariyi etkileyen değişikliklerde ilgili dokümanlar güncellenmelidir." | 🔶 | `docs/03-technical-architecture.md`; `git log`: `52bf383` (120 sn sınırı), `70e8d38` (menü yapısı) | Şimdiye kadar uygulandı, proje sonuna kadar sürer. **Parça 1 (2026-12-28):** eskimiş satırlar düzeltildi (`03`, `04`, `05`, modüller). Son kontrol Parça 11 |
| R34 | iOS desteği (teşvik ediliyor, zorunlu değil) | 2.6 | "her iki platformun da desteklenmesi teşvik edilmektedir"<br>"Her iki platformu desteklemek zorunlu değildir." | ⬜ | `ios/` (Flutter'ın oluşturduğu iskelet) | Süre nedeniyle kapsam dışı, Android'de teslim edilecek (2026-12-25). Hiç derlenmedi; zorunlu ister değildir |

### Duyurudan isterlere (ters kontrol)

Duyurunun her bölümünün hangi satırlarda karşılandığı. Duyuru 2026-12-25'te baştan sona yeniden okundu.

| Duyuru bölümü | İçeriği | İster |
|---|---|---|
| 1 | Teknolojiler, online çalışma | R01, R09, R11, R14, R18, R30 |
| 2.1 | Tablo, alan, ilişki, bütünlük, CRUD, dokümanda tanım | R02, R03, R04, R27 |
| 2.2 | Ekran sayısı ve türleri, navigasyon, backend, ekran durumları, responsive, UX | R05, R06, R07, R08, R09, R28 |
| 2.3 | Online backend, merkezi veri, CRUD, güvenli iletişim | R03, R09, R10 |
| 2.4 | Kayıt, giriş, oturum, erişim engeli, CRUD yetkisi, backend kontrolü | R11, R12, R13, R14, R15 |
| 2.5 | Çoklu rol, role göre menü, merkezi yetki | R14, R16, R17 |
| 2.6 | Platform, cihaz veya emülatör, ekran boyutları, iOS teşviki | R08, R18, R34 |
| 3 | PDD dokümanları, 11 başlık, prompt'lar, kayıt, iz, ortak standart | R19, R20, R21, R22, R30, R31, R32 |
| 4 | Önerilen geliştirme sırası | R02, R05, R06, R09, R11, R14, R16, R18, R23, R26, R29, R31 |
| 5 | Nihai hedef (önceki maddelerin özeti) | R01, R02, R05, R09, R11, R14, R16, R18, R19, R21, R30 |
| 6 | Kazanılacak yetkinlikler | İster değil, projenin öğrenme hedefi |
| 7 | Çalışma yaklaşımı ve Excel kaydı | R21, R23, R24, R25, R29, R31, R33 |

Duyuruda proje teslim tarihi **yazmıyor**; tek tarih Excel kaydı içindir. Teslim günü 2027-01-01 (kullanıcı
bildirdi, 2026-12-25).

Commit geçmişi duyuruda yazmıyor, hocanın ayrıca bakacağı söylendi: her küçük adım yapıldığı gün,
kendi commit'iyle gönderilir; tarih değiştirilmez.

## 2. Backend'de bulunan eksikler

İnceleme: `YDG3-ITOps-Manager` deposundaki backend, 2026-12-16.

- ✅ **E1 Silme yok** (düzeltildi: FR-33 yorum silme, FR-44 bildirim silme): Kayıtlar pasifleştiriliyor, DELETE ucu yok. İster için en az bir gerçek silme gerekir
  (öneri: kullanıcının kendi bildirimini veya yorumunu silmesi). Zimmet/cihaz geçmişi silinmez kalır.
- ✅ **E2 Kayıt** (düzeltildi: cevap FR-03 cümlesi, durum ekranda anlatılacak): E-posta çalışan tablosunda yoksa kayıt sessizce hiçbir şey yapmıyor ama "başvuru alındı" dönüyor.
  Varsa hesap `PENDING` açılıyor ve Admin onayı bekliyor. Mobil ekran bunu açıkça anlatmalı.
- ✅ **E3 Oturum** (düzeltildi: 8 saat): Token 30 dakika geçerli, yenileme (refresh token) yok. Mobil için kısa.
- ✅ **E4 Dağıtım** (düzeltildi: `backend/Dockerfile`, Render + Neon; kurulum README'de): Dockerfile ve bulut ayarı yoktu.

## 3. Ekranlar (32)

1 Giriş · 2 Kayıt · 3 Parola değiştirme · 4 Dashboard (role göre) · 5 Cihaz listesi (arama/filtre) · 6 Cihaz detayı ·
7 Cihaz ekle/düzenle · 8 Zimmet listesi · 9 Zimmet detayı ve teslim onayı · 10 Zimmet ver/iade/devir · 11 Talep listesi ·
12 Talep detayı ve yorumlar · 13 Yeni talep · 14 Bakım listesi · 15 Bakım detayı/formu · 16 Bildirimler · 17 Raporlar ·
18 Kullanıcı listesi · 19 Kullanıcı detayı ve rol değiştirme · 20 Profil · 21 Ayarlar · 22 QR / barkod okutma · 23 Kategori listesi ·
24 Kategori ekle/düzenle · 25 Departman listesi · 26 Departman ekle/düzenle · 27 Denetim kaydı · 30 Açılış · 31 Tanıtım · 32 Yardım · 33 Hakkında · 34 Genel arama

**Kapsam dışı (karar 2026-12-28):** 28 Arıza listesi · 29 Arıza ekle/düzenle. Gerekçe: `02`.

Hedef yaklaşık 35'ti; kesin sayı 32. Sayıyı artırmak için içeriksiz ekran eklenmez.

| Adım | Ekranlar | Toplam |
|---|---|---|
| 6, 7 (yazıldı) | 1, 2, 3, 4 | 4 |
| 8 | 5, 6, 7, 22 | 8 |
| 8.5 | 30, 31, 32, 33 | 12 |
| 9 | 11, 12, 13 | 15 |
| 10 | 8, 9, 10 | 18 |
| 11 | 16, 20, 21 | 21 |
| 12 | 14, 15, 17 | 24 |
| 13 | 18, 19, 23, 24, 25, 26, 27, 34 | 32 |

## 4. Yol haritası

**Teslim: 2027-01-01.** Takvim 2026-12-25'te yeniden yapıldı ve onaylandı. 29 Aralık - 1 Ocak satırları 2026-12-28'de yeniden bölündü (onaylandı);
parça numaraları `prompts/final-release.md`'dedir.

**Kapsam katmanları**

| Katman | İçerik |
|---|---|
| **A, zorunlu** | Cihazlar · talepler ve yorumlar · zimmet ve teslim onayı · bildirimler · profil ve parola · bakım · grafikli raporlar · kullanıcı onaylama ve rol atama · kategori ve departman yönetimi · denetim kaydı |
| **B, fark yaratan** | QR / barkod (FR-62) · aşağı çekip yenileme ve sonsuz kaydırma (NFR-02, NFR-09) · kalıcı koyu tema (FR-54) · son görülen listelerin çevrimdışı okunması (FR-63) · tasarım sistemi (NFR-11 - NFR-13) · açılış, tanıtım, yardım, hakkında (FR-67 - FR-70) · genel arama (FR-71) |
| **C, kalite** | GitHub Actions ve rozet · üç rolün `integration_test` senaryosu · erişilebilirlik (NFR-10) · GitHub Release'te APK · rol başına ekran görüntüleri · demo videosu · README · bağımsız denetim |
| **Kapsam dışı** | Arıza kaydı listesi ve formu (FR-65, FR-66; karar 2026-12-28) · form taslağı (FR-64; karar 2026-12-31): zorunlu değil, risk kuralında ilk ertelenecek işti; kod dondurmadan hemen önce üç forma dokunmak riskliydi (gerekçe: `02`) |

**Risk kuralı:** Arıza kaydı kapsam dışı bırakıldı (2026-12-28). Gün kayarsa önce form taslağı (FR-64), sonra çevrimdışı okuma (FR-63) ertelenir. Form taslağı 2026-12-31'de bu kuralla kapsam dışı kaldı; çevrimdışı okuma yapıldı. Adım 8.5 günü aşarsa
`modules/design-system.md` "Gün aşılırsa" sırası uygulanır: kaydırma işlemi, çizilen onay işareti, mini grafik. A katmanı ve teslim paketi (APK, video,
README, bağımsız denetim) ertelenmez.

**Takvim**

| Gün | İş |
|---|---|
| 25 Aralık | Kapsam dokümanı, Adım 8 ve QR |
| 26 Aralık | Adım 8.5 (tasarım sistemi, dört ek ekran), sonra GitHub Actions ve Adım 9 |
| 27 Aralık | Ana sayfa sayılarının kendiliğinden yenilenmesi, sonra Adım 10 |
| 28 Aralık | Adım 11 (tema dahil), Adım 12 |
| 28 Aralık (devam) | Adım 13 (29 Aralık'ın işi, bir gün önce bitti); Adım 14'ün planı |
| 29 Aralık | **Adım 14a, yoğun gün.** Zorunlu kapanış ve `testing.md` (Parça 1) · bulut hatırlatmaları (2) · `integration_test` (3) · erişilebilirlik (4) · son cila (5) · çevrimdışı okumanın kodu ve otomatik testleri (7; bir gün öne alındı) |
| 30 Aralık | **Hafif gün** (kullanıcının başka dersinin demosu var). Kullanıcı yeni oturumda bağımsız denetimi başlatır (6); emülatör yok |
| 31 Aralık, 12.00'ye kadar | **Adım 14b.** Denetim düzeltmeleri · çevrimdışı okumanın emülatör denemesi (form taslağı kapsam dışı) |
| 31 Aralık, 14.00 | **Kod dondurma** |
| 31 Aralık, öğleden sonra | Release APK, README, GitHub Release (9) · demo parolaları (10) · kullanıcı videoyu çeker |
| 1 Ocak sabahı | Temiz klasörden son deneme, son `docs/07` kontrolü, teslim (11). Yeni iş yapılmaz |

| Adım | İş | İlgili isterler | Durum |
|---|---|---|---|
| 0 | Açık kararlar; README, `CLAUDE.md` linki, `macos/` ve Android internet izni temizliği | R01 | ✅ |
| 1 | `01` genel bakış + `02` fonksiyonel gereksinimler (FR-01...) | R19, R22 | ✅ |
| 2 | `04` veritabanı + `06` yetki tablosu | R02, R04, R14 | ✅ |
| 3 | `03` mimari + `05` UI/UX ve ekran akışı | R06-R08, R17 | ✅ |
| 4a | Backend'i bu repoya kopyalama, E1-E3'ü yerelde düzeltme, yetki tablosunu üç rolle doğrulama | R03, R15 | ✅ |
| 4b | Backend'i buluta alma (E4) | R09, R10 | ✅ Canlı (Render + Neon), üç rolle denendi, geçici loglar kaldırıldı, uyanma 75,7 sn ölçüldü (2026-12-22); mobil bekleme sınırı 120 sn |
| 5 | Flutter temeli: tema, API istemcisi, ortak widget'lar | R01, R07 | ✅ 7 commit, 85 test; emülatörde bulut backend'ine bağlandı, uyanma mesajı ve sağlık cevabı görüldü (2026-12-22) |
| 6 | Auth modülü | R11-R13 | ✅ 146 test; emülatörde bulutla üç rolle denendi (2026-12-25). Denenmeyenler: `prompts/authentication.md` |
| 7 | Navigasyon, rol bazlı menü, dashboard | R06, R07, R13, R14, R16, R17 | ✅ 202 test; emülatörde bulutla üç rolle denendi (2026-12-25). Denenmeyenler: `prompts/navigation-and-roles.md` |
| 8 | Cihazlar, QR / barkod | R03, R05-R08, R14, R17 | ✅ 341 test; emülatörde bulutla üç rolle denendi, QR sanal kamerayla okundu, bulunan üç arayüz hatası düzeltildi (2026-12-26). Denenmeyenler: `prompts/assets.md` |
| 8.5 | Tasarım sistemi; açılış, tanıtım, yardım, hakkında; Adım 6-8 ekranlarının geçişi | R05-R08, R32 | ✅ 6 parça; tema, ortak bileşenler, dört ek ekran, Adım 6-8 ekranlarının geçişi, 24 golden. 498 test geçti. Emülatörde bulutla üç rolle denendi (E1 - E7, 2026-12-26); bulunan üç hata düzeltildi. Kalan incelikler Adım 14b'de |
| 9 | GitHub Actions; destek talepleri | R03, R05, R14, R23 | ✅ GitHub Actions; talep listesi, detayı ve formu, yorum, durum akışı. 608 test; emülatörde bulutla üç rolle denendi, bulunan iki hata düzeltildi (2026-12-26). Denenmeyenler: `prompts/tickets.md` |
| 10 | Zimmet; ana sayfa sayılarının kendiliğinden yenilenmesi | R05, R14, R27 | ✅ Zimmet listesi, detayı ve formu (zimmetleme, iade, devir), teslim onayı, ana sayfa ve cihaz detayı bağlantıları. 727 test; emülatörde bulutla üç rolle denendi (E0 - E9, 2026-12-27). Denenmeyenler: `prompts/assignments.md` |
| 11 | Bildirim, profil, ayarlar | R03, R05 | ✅ Bildirim listesi (okundu, silme ve "Geri al"), profil ve telefon, kalıcı tema, çıkışın Ayarlar'a taşınması. 846 test; emülatörde bulutla üç rolle denendi (E0 - E9, 2026-12-28). Denenmeyenler: `prompts/notifications-profile-settings.md` |
| 12 | Bakım ve grafikli raporlar | R03, R05 - R09, R13, R14, R17, R27, R28 | ✅ Bakım listesi, detayı, formu ve durum akışı; dokuz grafikli dört rapor sekmesi. 1024 test; emülatörde bulutla üç rolle denendi (E0 - E9, 2026-12-28), bulunan iki hata düzeltildi. Denenmeyenler: `prompts/maintenance-reports.md` |
| 13 | Kullanıcı ve rol yönetimi; genel arama; kategori, departman, denetim kaydı ve bunların yetki testi; Render'ın CI'ı beklediğinin doğrulanması | R02, R03, R05 - R09, R13 - R17, R20, R27, R28 | ✅ Kullanıcı listesi, detayı, onay, rol ve hesap durumu, hesap açma; kategori, departman, denetim kaydı, genel arama. Yetki testi 59 satır, 241 backend testi; Render'ın CI'ı beklediği doğrulandı (`03`). 1229 test; emülatörde bulutla üç rolle denendi (E0 - E9, 2026-12-28), bulunan bir görünüm hatası düzeltildi. Denenmeyenler: `prompts/administration-and-search.md` |
| 14a | Zorunlu kapanış ve `testing.md`; bulutta bakım ve garanti hatırlatmalarının üretilmesi (`modules/notifications.md` bilinen kısıt 1; yapıldı); üç rolün `integration_test` senaryosu; erişilebilirlik; son cila (C1 - C8: ikon ve açılış logosu, role göre avatar rengi, düğmeyi örten mesaj şeridi, soluk ikon, 300 satırı aşan dosyalar, yatay hizalar, K1 - K34 turu); bağımsız denetim; çevrimdışı okuma. Prompt: `prompts/final-release.md` Parça 1-7 | R02, R08, R09, R13, R15, R18, R19, R21-R24, R27, R29-R33 | ✅ Parça 1 - 7 yapıldı; denetim bulguları kapatıldı ve E3 geçti (2026-12-31, `reviews/2026-12-30-bagimsiz-denetim.md` "Kapanış") |
| 14b | Denetim düzeltmeleri; imzalı release APK ve GitHub Release; README; video senaryosu (videoyu kullanıcı çeker); **bütün örnek hesapların (61) parolasının teslimden önce değiştirilmesi** (karar 2026-12-26, kapsam 2026-12-31'de genişledi); projenin genel özeti; bulut kesintisinin (2026-12-29, yaklaşık 13 dakika) Render loglarından araştırılması ve 31 Aralık - 15 Ocak arası sunucuyu uyanık tutan zamanlanmış iş (Parça 9'da eklenir ve bir kez çalıştığı doğrulanır; karar 2026-12-29); son kontrol ve teslim. Prompt: `prompts/final-release.md` Parça 8-11 | R01, R10, R12, R18, R21, R23, R24 | ⬜ |

R19-R24 ve R29-R33 (doküman, prompt, iz, kod standardı) her modülün döngüsünde uygulanır, 14b'de son kez kontrol edilir. Dokümanlarda
geçen "Adım 14", 14a ve 14b'nin ikisidir. R02 - R09, R11, R13 - R17, R20, R25 - R32 tamamlandı; R10 da 2026-12-31'de; R34 kapsam dışıdır.

**Adım 6-13'te her modülün döngüsü:** modül dokümanı → kullanıcı onayı → prompt dosyası → kod → inceleme ve test →
`PROMPT_LOG` satırı → bu listenin güncellenmesi.

**Modül bitiş kontrolü.** Bir adım, sütunundaki altı satırın hepsi ✅ olmadan "tamam" sayılmaz.

| Kontrol | 8 | 8.5 | 9 | 10 | 11 | 12 | 13 |
|---|---|---|---|---|---|---|---|
| `flutter test` ve `flutter analyze` geçti | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Emülatörde üç rolle, bulut verisiyle denendi | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Ekran görüntüleri `docs/screenshots/` altında | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Doküman ile kod karşılaştırıldı, sapmalar yazıldı | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Bu dosyanın "Kanıt" sütunu güncellendi | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Günlük kaydı önerildi | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

## 5. Kararlar (2026-12-16)

- Backend: mevcut Spring Boot + PostgreSQL.
- Backend kodu bu repoya `backend/` olarak kopyalanır; diğer derslerin klasör ve repolarına dokunulmaz.
- Platform (2026-12-22): şimdilik yalnızca Android, emülatörde; duyuruya göre biri yeterli. iOS süre nedeniyle
  kapsam dışı (2026-12-25).
- Oturum 8 saat sürer, refresh token yok.
- Yorumu yazan kişi ve `ADMIN` silebilir; kapalı talepte silinemez.
- Silinen hatırlatma bildirimi, iş hâlâ bekliyorsa günlük kontrolde yeniden oluşur.
- Mobil: Provider + ChangeNotifier, `go_router`, `dio`, Material 3, indigo tohum renk, alt menü (tablette yan ray).
- Teslim: 2027-01-01 (2026-12-25).
- Tasarım (2026-12-26): modül başına vurgu rengi, gömülü Inter, 8 pt ızgara; iki aşama: Adım 8.5 temel, 30-31 Aralık son cila.
