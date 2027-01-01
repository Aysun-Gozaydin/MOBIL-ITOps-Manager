# Prompt Rehberi

Bu klasör, projede yapay zekâya verilen prompt'ların konu, katman ve role göre düzenlenmiş halidir. Her dosya tek başına okunabilir:
sistemin özeti, roller, güvenlik, veri, API, akış, ekran, kod, test ve kabul kriterleri içindedir.

Prompt dosyaları 31 Aralık 2026 – 1 Ocak 2027'de konu, katman ve role göre yeniden düzenlendi ve kendi kendine yeterli hale getirildi; içerikleri ilgili adımların commit'leriyle uyumludur. Adım adım kullanılan özgün prompt metinleri git geçmişindedir.

**Nereden başlamalı?** [Bir modülün baştan sona izi](#6-örnek-cihaz-modülünün-baştan-sona-izi) → [`modules/assets/README.md`](modules/assets/README.md) → [`screens/asset-list-screen.md`](screens/asset-list-screen.md).

## 1. Klasör ağacı

```text
docs/prompts/
├── README.md              bu rehber
├── PROMPT_STANDARD.md     prompt yazma kuralları, 10 bölüm
├── PROMPT_LOG.md          hangi gün hangi prompt, ne sonuç verdi
├── PROMPT_JOURNAL.md      önemli prompt'ların metni, sonucu, dersi
├── base/                  ortak temel: mimari kural, kurulum, API istemcisi, tasarım, CI
│   └── system-context.md  ortak sistem bağlamının tek kaynağı
├── security/              giriş ve oturum, yetkilendirme, parola ve token
├── roles/                 yönetici, BT personeli, çalışan
├── data/                  veritabanı
├── modules/<modül>/       on modül; her birinde:
│   ├── README.md          modülün bütünü: parçalar, onay noktaları, sonuç
│   ├── domain.md          model ve iş kuralı
│   ├── repository.md      API uçları ve cevabın okunması
│   ├── provider.md        durum yönetimi
│   └── module-context.md  modülün ortak bağlamının tek kaynağı
├── screens/               ekran başına bir dosya
├── testing/               test stratejisi, uçtan uca test, bağımsız denetim
└── release/               son denetim ve teslim
```

91 prompt dosyası vardır. Ek olarak `system-context.md` ve 11 `module-context.md` ortak metnin kaynağıdır; tek başına prompt değildir.

**Neden 35 ekran dosyası var, ekran sayısı 32?** Resmî sayı [`docs/07`](../07-requirements-checklist.md) bölüm 3'teki 32'dir. Bakım formu 15 numaralı ekranın, hesap açma formu kullanıcı yönetiminin parçasıdır; "Diğer" ise menüdür. Üçünün de kendi dosyası vardır, ama ekran olarak ayrıca sayılmaz.

## 2. PDD akışı

```mermaid
flowchart LR
  A["Gereksinim<br/>docs/02, docs/07"] --> B["Modül dokümanı<br/>docs/modules"]
  B --> C["Prompt<br/>docs/prompts"]
  C --> D["Kod<br/>lib, backend"]
  D --> E["Test<br/>test, emülatör"]
  E --> F["Günlük<br/>PROMPT_LOG, JOURNAL"]
  F -. "sapma varsa" .-> B
```

1. **Gereksinim:** numarası (FR, NFR, AC) yazılır ve onaylanır.
2. **Modül dokümanı:** modülün **ne** yaptığı; backend kodundan doğrulanır.
3. **Prompt:** işin **nasıl** yapılacağı; parçalar, **DUR** noktaları, testler.
4. **Kod:** parça parça yazılır; testi geçen parça gereksinim numarasıyla commit'lenir.
5. **Test:** otomatik testler, sonra emülatörde bulutla üç rol.
6. **Günlük:** sonuç, sapma ve ders yazılır; doküman güncellenir.

## 3. Prompt'ta neden 10 bölüm var?

| Bölüm | Neyi önler? | İçindeki konu başlıkları |
|---|---|---|
| 1 Rol ve bağlam | Projenin durumunu bilmeden başlamayı | Akış |
| 2 Amaç | Gereksinimsiz kod yazmayı | FR, AC, R numaraları |
| 3 Girdiler | Tahmini; alan ve mesaj kaynaktan okunur | Veri, API |
| 4 Kısıtlar | Kapsamın büyümesini | Roller ve yetkiler, Güvenlik |
| 5 Adımlar ve onay noktaları | Hatanın bütün işe yayılmasını | Ekran ve davranış |
| 6 Beklenen çıktı biçimi | Her seferinde farklı dosya ve ad çıkmasını | Kod |
| 7 Kabul kriterleri ve test planı | "Çalışıyor" demenin ölçüsüz kalmasını | Testler |
| 8 Öz denetim listesi | Kontrol edilmemiş teslimi | Kanıt isteyen sorular |
| 9 Bilinen riskler | Aynı hatanın tekrarını | Risk ve önlemi |
| 10 Sonuç ve sapmalar | Doküman ile kodun ayrışmasını | Sonuç, sapma, denenmeyenler |

Ayrıntı ve duyurudaki dayanaklar: [`PROMPT_STANDARD.md`](PROMPT_STANDARD.md).

## 4. Prompt'lar nasıl gelişti?

| | Adım 5 - 7 | Adım 8 - 14 |
|---|---|---|
| Biçim | Doküman tablosu, numaralı maddeler, beklenen çıktı, sonuç | 10 sabit bölüm ([standart](PROMPT_STANDARD.md), Kayıt 10) |
| Rol ve amaç | Çoğunda yazılı değildi | Her prompt'ta var |
| Onay noktası | "Çelişirse dur ve sor" | Her parçada işaretli **DUR** |
| Öz denetim | Hiçbirinde yoktu; en büyük eksik buydu | Her prompt'ta, kanıtıyla |
| Risk | Madde içinde tek tük uyarı | Ayrı bölüm; önceki adımın dersi sonrakine taşınır |
| Emülatör | Sonuç notunda | Numaralı senaryolar (E0 - E9), üç rolle |

Örnek: Adım 9'un emülatör denemesinde parola yanlış alana yazıldı. Bu ders Adım 10'un prompt'unda risk satırı oldu: parola yalnızca giriş ekranı ve odak doğrulandıktan sonra yazılır.
Bu düzenlemede Adım 5 - 7'nin dosyaları da 10 bölüme çevrildi; ilk halleri git geçmişindedir, ilk değerlendirmeleri `PROMPT_STANDARD.md` bölüm 6'dadır.

## 5. Bütün prompt dosyaları

Commit sütunundaki sayı, dosyanın özet kutusunda adı geçen commit sayısıdır; aralıktaki bütün commit'ler o dosyaya ait değildir.

### Ortak temel (`base/`)

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`base/base.md`](base/base.md) | Ortak mimari kurallar | Mimari kural | R07, R08, R12, R17, R22, R23 · NFR-01, NFR-04 - NFR-07 | `df9162b` - `29d3135` (3) | Kayıt 3, Kayıt 6 |
| [`base/project-setup.md`](base/project-setup.md) | Proje kurulumu | Kurulum | R01, R07, R08, R17 · NFR-01, NFR-04, NFR-05 | `df9162b` - `29d3135` (6) | Kayıt 6 |
| [`base/api-client.md`](base/api-client.md) | API istemcisi | Servis | FR-07 · NFR-01, NFR-04, NFR-06 · AC-04, AC-14 · R07, R09, R10, R12 | `df9162b` - `29d3135` (4) | Kayıt 6 |
| [`base/design-system.md`](base/design-system.md) | Tasarım Sistemi ve Ek Ekranlar | Arayüz | FR-67 - FR-70, FR-72 - FR-76 · NFR-01, NFR-02, NFR-05, NFR-08, NFR-10 - NFR-13 · AC-24 - AC-27, AC-29 - AC-31 · R05 - R08, R32 | `cd525d6` - `63c7b47` (11) | Kayıt 12 |
| [`base/ci.md`](base/ci.md) | Sürekli Entegrasyon (GitHub Actions) | Otomasyon | R23, R24 · ölçütler C1 - C7 | `136bcf4` - `2a16dc6` (4) | Kayıt 13 öncesi; `PROMPT_LOG.md` satır 22 |

### Güvenlik (`security/`)

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`security/authentication.md`](security/authentication.md) | Kimlik doğrulama ve oturum | Uçtan uca | FR-01 - FR-03, FR-06 - FR-08 · NFR-04, NFR-06 · AC-01 - AC-04 · R11, R12 | `d35466d` - `41b53e1` (5) | Kayıt 7 |
| [`security/authorization.md`](security/authorization.md) | Rol bazlı yetkilendirme | Yetki | FR-09 · AC-05 · R13 - R17 | `78890d9` - `3baca88` (5) | Kayıt 4, 9, 17 |
| [`security/credentials.md`](security/credentials.md) | Parola ve gizli bilgiler | Kimlik bilgisi | FR-04, FR-05 · NFR-06 · R10, R12 | `726c837` - `8d13ce3` (4) | Kayıt 7, 18.5 |

### Roller (`roles/`)

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`roles/admin.md`](roles/admin.md) | Yönetici rolü (`ADMIN`) | Rol | FR-09, FR-11, FR-13 - FR-40, FR-46 - FR-61, FR-71 · AC-02, AC-05, AC-13, AC-19 · R13 - R17 | `78890d9` - `895d736` (6) | Kayıt 4, 9, 11 - 18 |
| [`roles/it-staff.md`](roles/it-staff.md) | BT personeli rolü (`IT_STAFF`) | Rol | FR-09, FR-11, FR-13 - FR-19, FR-21 - FR-40, FR-46, FR-48, FR-55, FR-56, FR-71 · AC-05, AC-19, AC-28, AC-30 · R13 - R17 | `78890d9` - `895d736` (6) | Kayıt 4, 9, 11 - 18 |
| [`roles/employee.md`](roles/employee.md) | Çalışan rolü (`EMPLOYEE`) | Rol | FR-09, FR-10, FR-14, FR-16, FR-23, FR-25, FR-28, FR-30 - FR-33, FR-41 - FR-44, FR-53 · AC-05 - AC-07 · R13 - R17 | `78890d9` - `895d736` (5) | Kayıt 4, 9, 11, 13 - 17, 18 |

### Veritabanı (`data/`)

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`data/database-implementation.md`](data/database-implementation.md) | Veritabanının uygulanması | Veritabanı | R02, R03, R09, R11, R27 · FR-33, FR-44 | `73d796b` - `f2a56a0` (8) | Kayıt 4, Kayıt 5 |

### Modüller (`modules/`)

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`modules/assets/README.md`](modules/assets/README.md) | Cihaz modülü | Bütün modül | FR-12 (kart filtresi), FR-13 - FR-21, FR-62 · AC-14, AC-16 · K1 - K9 | Adım 8: `537a7cc` - `0e76318` | Kayıt 11 |
| [`modules/assets/domain.md`](modules/assets/domain.md) | Cihaz · modeller ve iş kuralları | Model ve kural | FR-13 - FR-21 · R03, R17 | `55025e7` - `c30a1b0` (4) | Kayıt 11 |
| [`modules/assets/repository.md`](modules/assets/repository.md) | Cihaz · repository ve API | Repository ve API | FR-13 - FR-21, FR-62 · NFR-04 · R03, R09 | `55025e7` - `ba25dc7` (3) | Kayıt 11 |
| [`modules/assets/provider.md`](modules/assets/provider.md) | Cihaz · provider'lar | Durum yönetimi | FR-12 - FR-21, FR-62 · NFR-01, NFR-02, NFR-09 · R09 | `7deee7b` - `28d0430` (6) | Kayıt 11; ortak liste Kayıt 13; çevrimdışı Kayıt 18.4 |
| [`modules/tickets/README.md`](modules/tickets/README.md) | Destek Talepleri | Bütün modül | FR-28 - FR-36; FR-12 ve FR-74'ün talep kısmı · AC-07, AC-10, AC-11 · K1 - K11 | Adım 9: `28001cf` - `db95e95` | Kayıt 13 |
| [`modules/tickets/domain.md`](modules/tickets/domain.md) | Talep · Veri modelleri | Model ve kural | FR-28 - FR-36 · R06, R07 | `02bbfb9` - `28d0430` (6) | Kayıt 13 |
| [`modules/tickets/repository.md`](modules/tickets/repository.md) | Talep · Uç noktalar | Repository ve API | FR-28 - FR-36 · R09, R11 | `02bbfb9` - `49a9145` (2) | Kayıt 13 |
| [`modules/tickets/provider.md`](modules/tickets/provider.md) | Talep · Durum yönetimi | Durum yönetimi | FR-28, FR-29, FR-31 - FR-36 · NFR-01, NFR-02, NFR-09 | `4601ff7` - `7c7badb` (7) | Kayıt 13 |
| [`modules/assignments/README.md`](modules/assignments/README.md) | Zimmet İşlemleri | Bütün modül | FR-22 - FR-27; FR-12 ve FR-74'ün zimmet kısmı · AC-08, AC-09 · K1 - K13 | Adım 10: `0483dab` - `d9e12a1` | Kayıt 14 |
| [`modules/assignments/domain.md`](modules/assignments/domain.md) | Zimmet · Veri modelleri | Model ve kural | FR-22 - FR-27 · R06, R07 | `50ddb37` - `28d0430` (5) | Kayıt 14 |
| [`modules/assignments/repository.md`](modules/assignments/repository.md) | Zimmet · Uç noktalar | Repository ve API | FR-22 - FR-27 · R09, R11 | `50ddb37` - `49a9145` (4) | Kayıt 14 |
| [`modules/assignments/provider.md`](modules/assignments/provider.md) | Zimmet · Durum yönetimi | Durum yönetimi | FR-22, FR-23, FR-25 · NFR-01, NFR-02, NFR-09 | `5041971` - `28d0430` (5) | Kayıt 14 |
| [`modules/maintenance/README.md`](modules/maintenance/README.md) | Bakım modülü | Bütün modül | FR-37 - FR-40, FR-45 (bakım kısmı); FR-12 ve FR-74'ün bakım kısmı · AC-12 · K1 - K12 | Adım 12: `b4987df` - `59af7bf` | Kayıt 16 |
| [`modules/maintenance/domain.md`](modules/maintenance/domain.md) | Bakım · Veri modelleri | Model ve kural | FR-37 - FR-40 · R06, R07 | `e1c2f34` - `28d0430` (4) | Kayıt 16 |
| [`modules/maintenance/repository.md`](modules/maintenance/repository.md) | Bakım · Uç noktalar | Repository ve API | FR-37 - FR-40 · R09, R11 | `e1c2f34` - `49a9145` (2) | Kayıt 16 |
| [`modules/maintenance/provider.md`](modules/maintenance/provider.md) | Bakım · Durum yönetimi | Durum yönetimi | FR-37, FR-39 · NFR-01, NFR-02, NFR-09 | `a70998c` - `28d0430` (3) | Kayıt 16 |
| [`modules/reporting/README.md`](modules/reporting/README.md) | Rapor modülü | Bütün modül | FR-46, FR-47 · K13 - K18 · R05, R07 - R09, R13, R14, R17 | Adım 12: `b4987df` - `59af7bf` | Kayıt 16 |
| [`modules/reporting/domain.md`](modules/reporting/domain.md) | Rapor · Veri modelleri | Model ve kural | FR-46, FR-47 | `36ccc85` - `8cc16e9` (2) | Kayıt 16 |
| [`modules/reporting/repository.md`](modules/reporting/repository.md) | Rapor · Uç noktalar | Repository ve API | FR-10, FR-11, FR-46, FR-47 · R09, R11 | `2bef878` - `36ccc85` (4) | Kayıt 16; özet uçları Kayıt 9 |
| [`modules/reporting/provider.md`](modules/reporting/provider.md) | Rapor · Durum yönetimi | Durum yönetimi | FR-46, FR-47 · NFR-01, NFR-02 | `36ccc85` | Kayıt 16 |
| [`modules/notifications/README.md`](modules/notifications/README.md) | Bildirim modülü | Bütün modül | FR-41 - FR-45 · K1 - K10, K18 | Adım 11: `3d7cda4` - `7197350` | Kayıt 15 |
| [`modules/notifications/domain.md`](modules/notifications/domain.md) | Bildirim · Veri modelleri | Model ve kural | FR-41, FR-45 · NFR-04 | `46c0c49` - `28d0430` (3) | Kayıt 15 |
| [`modules/notifications/repository.md`](modules/notifications/repository.md) | Bildirim · Uç noktalar | Repository ve API | FR-41 - FR-44 · R03, R11 | `2bef878` - `46c0c49` (2) | Kayıt 15; sayaç Kayıt 9 |
| [`modules/notifications/provider.md`](modules/notifications/provider.md) | Bildirim · Durum yönetimi | Durum yönetimi | FR-41 - FR-44 · NFR-02, NFR-08, NFR-09 | `83a5978` - `28d0430` (4) | Kayıt 15 |
| [`modules/profile-settings/README.md`](modules/profile-settings/README.md) | Profil ve ayarlar modülü | Bütün modül | FR-53, FR-54; FR-05, FR-08, FR-68 - FR-70'in girişleri · AC-22 · K11 - K17 · R05 - R08, R12, R17 | Adım 11: `3d7cda4` - `7197350` | Kayıt 15 |
| [`modules/profile-settings/domain.md`](modules/profile-settings/domain.md) | Profil ve ayarlar · Veri modelleri | Model ve kural | FR-53, FR-54 | `e7814a9` - `dd2b5b8` (6) | Kayıt 7, 15 |
| [`modules/profile-settings/repository.md`](modules/profile-settings/repository.md) | Profil ve ayarlar · Uç noktalar | Repository ve API | FR-08, FR-53, FR-54, FR-68 | `e7814a9` - `8d13ce3` (7) | Kayıt 15; tercih deposu Kayıt 12 |
| [`modules/profile-settings/provider.md`](modules/profile-settings/provider.md) | Profil ve ayarlar · Durum yönetimi | Durum yönetimi | FR-53, FR-54, FR-68 · NFR-02, NFR-11 | `fac64f3` - `2d7dc26` (3) | Kayıt 12, 15 |
| [`modules/administration/README.md`](modules/administration/README.md) | Yönetim modülü | Bütün modül | FR-48 - FR-52, FR-55 - FR-61 · AC-02, AC-13, AC-17, AC-18, AC-19 · K1 - K12 | Adım 13: `1b4860e` - `5b8ab3f` | Kayıt 17 |
| [`modules/administration/domain.md`](modules/administration/domain.md) | Yönetim · Veri modelleri | Model ve kural | FR-48 - FR-61 · R13 - R15 | `55025e7` - `5113ea4` (5) | Kayıt 17 |
| [`modules/administration/repository.md`](modules/administration/repository.md) | Yönetim · Uç noktalar | Repository ve API | FR-48 - FR-61 · R09, R11 | `55025e7` - `5113ea4` (4) | Kayıt 17 |
| [`modules/administration/provider.md`](modules/administration/provider.md) | Yönetim · Durum yönetimi | Durum yönetimi | FR-48 - FR-60 · NFR-01, NFR-02, NFR-09 | `dd2b5b8` - `5113ea4` (3) | Kayıt 17 |
| [`modules/search/README.md`](modules/search/README.md) | Genel arama modülü | Bütün modül | FR-71, FR-72 · AC-28, AC-29 · K13 - K16 · R07, R08, R13, R14, R17 | Adım 13: `1b4860e` - `5b8ab3f` | Kayıt 17 |
| [`modules/search/domain.md`](modules/search/domain.md) | Genel arama · Veri modelleri | Model ve kural | FR-71 | `55025e7` - `28d0430` (7) | Kayıt 17 |
| [`modules/search/repository.md`](modules/search/repository.md) | Genel arama · Uç noktalar | Repository ve API | FR-71 · R07, R08 | `55025e7` - `49a9145` (10) | Kayıt 17 |
| [`modules/search/provider.md`](modules/search/provider.md) | Genel arama · Durum yönetimi | Durum yönetimi | FR-71 · NFR-01, NFR-08 | `49a9145` | Kayıt 17 |
| [`modules/dashboard/README.md`](modules/dashboard/README.md) | Ana sayfa, menü ve navigasyon modülü | Bütün modül | FR-09 - FR-12, FR-42; sonradan FR-72 - FR-74, FR-76 · AC-05, AC-14, AC-29, AC-31 · R06 - R08, R13, R14, R16, R17 | Adım 7: `70e8d38` - `2dae5d6`; yenileme `df1ac2f` - `c3230e8` | Kayıt 9 |
| [`modules/dashboard/domain.md`](modules/dashboard/domain.md) | Ana sayfa · Veri modelleri | Model ve kural | FR-09 - FR-12, FR-42, FR-76 · R13, R14 | `2fdfe74` - `49a9145` (14) | Kayıt 9; eğilim grafiği Kayıt 12 |
| [`modules/dashboard/repository.md`](modules/dashboard/repository.md) | Ana sayfa · Uç noktalar | Repository ve API | FR-10, FR-11, FR-42 · R09 | `2bef878` - `36ccc85` (5) | Kayıt 9 |
| [`modules/dashboard/provider.md`](modules/dashboard/provider.md) | Ana sayfa · Durum yönetimi | Durum yönetimi | FR-10, FR-11, FR-42 · NFR-01, NFR-02 | `83a5978` - `86d77a3` (3) | Kayıt 9; kendiliğinden yenileme 2026-12-27 |

### Ekranlar (`screens/`)

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`screens/login-screen.md`](screens/login-screen.md) | 1. Giriş | Ekran | FR-01, FR-03, FR-06, FR-07 · AC-01, AC-03 · NFR-03, NFR-04 · R12, R23 | `41b53e1` - `852d694` (5) | Kayıt 7; yeni görünüm Kayıt 12 |
| [`screens/register-screen.md`](screens/register-screen.md) | 2. Kayıt | Ekran | FR-02, FR-03 · AC-02 · NFR-03, NFR-04 · R12 | `41b53e1` - `dd2b5b8` (5) | Kayıt 7 |
| [`screens/change-password-screen.md`](screens/change-password-screen.md) | 3. Parola değiştirme | Ekran | FR-04, FR-05 · AC-04 · NFR-03, NFR-08 · R12, R13 | `41b53e1` - `dd2b5b8` (4) | Kayıt 7; eski token'ların geçersizliği Kayıt 18.5 |
| [`screens/home-screen.md`](screens/home-screen.md) | 4. Ana sayfa | Ekran | FR-10 - FR-12, FR-42, FR-72 - FR-76 · NFR-01, NFR-02, NFR-05 · AC-29, AC-31 · R06, R08, R14 | `83a5978` - `49a9145` (11) | Kayıt 9, 12 |
| [`screens/asset-list-screen.md`](screens/asset-list-screen.md) | 5. Cihaz listesi | Ekran | FR-12 - FR-15, FR-63, FR-75 · NFR-01, NFR-02, NFR-05, NFR-09 · R05 - R08, R14 | `7deee7b` - `b85b0af` (9) | Kayıt 11, 12, 18.4 |
| [`screens/asset-detail-screen.md`](screens/asset-detail-screen.md) | 6. Cihaz detayı | Ekran | FR-16, FR-19 - FR-21 · AC-05, AC-06, AC-14 · NFR-03, NFR-08 · R03, R13, R14 | `7deee7b` - `8e15d1f` (13) | Kayıt 11, 12; zimmet bağlantıları Kayıt 14 |
| [`screens/asset-form-screen.md`](screens/asset-form-screen.md) | 7. Cihaz ekle / düzenle | Ekran | FR-17, FR-18, FR-74 · NFR-03, NFR-04, NFR-05 · R03 | `fd22aed` - `0e866ba` (5) | Kayıt 11 |
| [`screens/assignment-list-screen.md`](screens/assignment-list-screen.md) | 8. Zimmet listesi | Ekran | FR-12, FR-22, FR-23, FR-63 · NFR-01, NFR-02, NFR-09 · R05 - R08, R14 | `5041971` - `7c7badb` (6) | Kayıt 14; çevrimdışı Kayıt 18.4 |
| [`screens/assignment-detail-screen.md`](screens/assignment-detail-screen.md) | 9. Zimmet detayı | Ekran | FR-23, FR-25 - FR-27 · NFR-01, NFR-08 · R05, R13, R14 | `2a33b39` - `a9d1a46` (3) | Kayıt 14 |
| [`screens/assignment-form-screen.md`](screens/assignment-form-screen.md) | 10. Zimmet ver / iade / devir | Ekran | FR-24, FR-26, FR-27, FR-74 · AC-08, AC-09 · NFR-03, NFR-04 · R03, R27 | `a9d1a46` - `0e866ba` (5) | Kayıt 14 |
| [`screens/ticket-list-screen.md`](screens/ticket-list-screen.md) | 11. Talep listesi | Ekran | FR-12, FR-28, FR-29, FR-63 · NFR-01, NFR-02, NFR-05, NFR-09, NFR-10 · R05 - R08, R14 | `7187d8a` - `7c7badb` (8) | Kayıt 13; çevrimdışı Kayıt 18.4 |
| [`screens/ticket-detail-screen.md`](screens/ticket-detail-screen.md) | 12. Talep detayı ve yorumlar | Ekran | FR-31 - FR-36 · AC-07, AC-10, AC-11 · NFR-03, NFR-08, NFR-10 · R03, R13, R14 | `3caa9cc` - `8e15d1f` (4) | Kayıt 13 |
| [`screens/ticket-form-screen.md`](screens/ticket-form-screen.md) | 13. Yeni talep | Ekran | FR-30, FR-74 · NFR-03, NFR-04, NFR-05 · R03, R07, R13 | `426cc3b` - `0e866ba` (4) | Kayıt 13 |
| [`screens/maintenance-list-screen.md`](screens/maintenance-list-screen.md) | 14. Bakım listesi | Ekran | FR-12, FR-37, FR-63 · AC-12 · NFR-01, NFR-02, NFR-09, NFR-10 | `a70998c` - `7c7badb` (5) | Kayıt 16; çevrimdışı Kayıt 18.4 |
| [`screens/maintenance-detail-screen.md`](screens/maintenance-detail-screen.md) | 15. Bakım detayı | Ekran | FR-37, FR-39, FR-40, FR-45 · AC-12 · NFR-03, NFR-04 · R27 | `a70998c` - `8e15d1f` (2) | Kayıt 16 |
| [`screens/maintenance-form-screen.md`](screens/maintenance-form-screen.md) | 15. Bakım formu | Ekran | FR-38, FR-40, FR-74 · NFR-03, NFR-04, NFR-05 · R03 | `8e15d1f` - `0e866ba` (3) | Kayıt 16 |
| [`screens/notification-list-screen.md`](screens/notification-list-screen.md) | 16. Bildirimler | Ekran | FR-41 - FR-45, FR-63 · AC-13 · NFR-01, NFR-02, NFR-09 · R03, R14 | `86d77a3` - `7c7badb` (6) | Kayıt 15; çevrimdışı Kayıt 18.4 |
| [`screens/reports-screen.md`](screens/reports-screen.md) | 17. Raporlar | Ekran | FR-46, FR-47 · NFR-01, NFR-05, NFR-10 · R14, R16 | `36ccc85` - `0e866ba` (4) | Kayıt 16 |
| [`screens/user-list-screen.md`](screens/user-list-screen.md) | 18. Kullanıcı listesi | Ekran | FR-48 · NFR-01, NFR-02 · R05 - R07, R13, R14 | `dd2b5b8` - `0e866ba` (2) | Kayıt 17 |
| [`screens/user-detail-screen.md`](screens/user-detail-screen.md) | 19. Kullanıcı detayı ve rol | Ekran | FR-48 - FR-51 · AC-02 · NFR-03, NFR-08 · R03, R13 - R16 | `dd2b5b8` | Kayıt 17 |
| [`screens/user-form-screen.md`](screens/user-form-screen.md) | 19. Hesap aç | Ekran | FR-52 · NFR-03, NFR-04 · R12, R14 | `dd2b5b8` | Kayıt 17 |
| [`screens/profile-screen.md`](screens/profile-screen.md) | 20. Profil | Ekran | FR-05, FR-53 · NFR-01 - NFR-04 · R13 | `2d7dc26` | Kayıt 15 |
| [`screens/settings-screen.md`](screens/settings-screen.md) | 21. Ayarlar | Ekran | FR-08, FR-54, FR-68 - FR-70 · AC-22 · NFR-11 | `fac64f3` - `2d7dc26` (3) | Kayıt 15 |
| [`screens/asset-scan-screen.md`](screens/asset-scan-screen.md) | 22. QR / barkod okutma | Ekran | FR-62 · AC-24 · NFR-01, NFR-10 · R14 | `ba25dc7` - `63c7b47` (5) | Kayıt 11; görünüm Kayıt 12 |
| [`screens/category-list-screen.md`](screens/category-list-screen.md) | 23. Kategori listesi | Ekran | FR-55 · NFR-01, NFR-02 · R05, R14 | `6b25196` | Kayıt 17 |
| [`screens/category-form-screen.md`](screens/category-form-screen.md) | 24. Kategori ekle / düzenle | Ekran | FR-56 · AC-17 · NFR-03, NFR-04 · R03, R27 | `a9d1a46` - `6b25196` (2) | Kayıt 17 |
| [`screens/department-list-screen.md`](screens/department-list-screen.md) | 25. Departman listesi | Ekran | FR-57 · NFR-01, NFR-02 · R05, R14 | `6b25196` | Kayıt 17 |
| [`screens/department-form-screen.md`](screens/department-form-screen.md) | 26. Departman ekle / düzenle | Ekran | FR-58, FR-59 · AC-18 · NFR-03, NFR-04, NFR-08 · R03, R27 | `6b25196` | Kayıt 17 |
| [`screens/audit-list-screen.md`](screens/audit-list-screen.md) | 27. Denetim kaydı | Ekran | FR-60, FR-61 · AC-19 · NFR-01, NFR-09 · R08, R14, R15 | `5113ea4` - `0e866ba` (2) | Kayıt 17 |
| [`screens/startup-screen.md`](screens/startup-screen.md) | 30. Açılış | Ekran | FR-06, FR-67 · AC-25 · NFR-01, NFR-07 · R09, R12 | `29d3135` - `9c3bd35` (5) | Kayıt 6, 7 ve 12; yeni işaret Kayıt 18 |
| [`screens/intro-screen.md`](screens/intro-screen.md) | 31. Tanıtım | Ekran | FR-68 · AC-26 · NFR-10 - NFR-12 | `fac64f3` - `63c7b47` (2) | Kayıt 12 |
| [`screens/help-screen.md`](screens/help-screen.md) | 32. Yardım | Ekran | FR-69 · NFR-05, NFR-10 · R14 | `fac64f3` - `852d694` (9) | Kayıt 12; sonraki sorular Kayıt 13 - 17 |
| [`screens/about-screen.md`](screens/about-screen.md) | 33. Hakkında | Ekran | FR-70 · NFR-10 | `df5df4e` - `fac64f3` (3) | Kayıt 12 |
| [`screens/search-screen.md`](screens/search-screen.md) | 34. Genel arama | Ekran | FR-71, FR-72 · AC-28 · NFR-01, NFR-05, NFR-08 · R14 | `49a9145` - `60ca96a` (3) | Kayıt 17 |
| [`screens/more-screen.md`](screens/more-screen.md) | "Diğer" sayfası | Ekran | FR-09, FR-49 · NFR-05, NFR-10 · R13, R14 | `958b747` - `0e866ba` (14) | Kayıt 9 |

### Test ve teslim

| Dosya | Konu | Katman | FR / AC / R | Commit aralığı | Günlük |
|---|---|---|---|---|---|
| [`testing/testing.md`](testing/testing.md) | Testler ve Test Stratejisi | Test | Bütün FR ve NFR'ler · AC-01 - AC-31 · R07, R15, R18, R22, R23 | `a9b4365` - `33e0d3a` (9) | Kayıt 18 |
| [`testing/integration-tests.md`](testing/integration-tests.md) | Uçtan uca testler | Test | R09, R13, R15, R18, R23 · AC-06, AC-07, AC-15, AC-28 | `139edc0` - `33e0d3a` (4) | Kayıt 18.2 |
| [`testing/independent-review.md`](testing/independent-review.md) | Bağımsız Denetim | Denetim | R19, R23, R24 · ölçütler D1 - D6 | `4f14762` - `1744433` (7) | Kayıt 18.5 |
| [`release/final-release.md`](release/final-release.md) | Final ve Teslim | Teslim | FR-41, FR-45, FR-63 · AC-01 - AC-31'in son kontrolü · R01, R02, R08 - R10, R12, R13, R15, R18, R19, R21 - R24, R27, R29 - R33 | `4f14762` - `4cae8c4` (12) | Kayıt 18 |

## 6. Örnek: cihaz modülünün baştan sona izi

| Sıra | Ne? | Nerede? |
|---|---|---|
| 1 | Gereksinim | [`docs/02`](../02-functional-requirements.md): FR-13 - FR-21 (liste, detay, form, durum, konum, yaşam döngüsü), FR-62 (QR) |
| 2 | Modül dokümanı | [`docs/modules/assets.md`](../modules/assets.md): ekranlar, form kuralları, K1 - K9, test listesi (`537a7cc`) |
| 3 | Prompt | [`modules/assets/README.md`](modules/assets/README.md) (`6ab31c9`); katmanları [`domain`](modules/assets/domain.md), [`repository`](modules/assets/repository.md), [`provider`](modules/assets/provider.md); ekranları [`liste`](screens/asset-list-screen.md), [`detay`](screens/asset-detail-screen.md), [`form`](screens/asset-form-screen.md), [`QR`](screens/asset-scan-screen.md) |
| 4 | Kod | `55025e7` (model ve repository) → `7deee7b` (liste) → `fd22aed` (detay) → `c30a1b0` (form, durum, konum) → `ba25dc7` (QR) |
| 5 | Test | `test/models/asset_test.dart`, `test/repositories/asset_repository_test.dart`, `test/screens/assets/`; adım sonunda 341 test |
| 6 | Emülatör | E1 - E10, bulutla üç rolle; bulunan üç hata düzeltildi, ekran görüntüleri `docs/screenshots/adim8-*.png` |
| 7 | Günlük | [`PROMPT_LOG.md`](PROMPT_LOG.md) satır 18, [Kayıt 11](PROMPT_JOURNAL.md#kayıt-11-cihaz-modülü-ve-qr-adım-8) |
| 8 | Kontrol | [`docs/07`](../07-requirements-checklist.md): R03, R05 - R08, R14, R17 |

## 7. Aynı sonucu yeniden üretmek

Sıra, bir dosyanın dayandığı dosyalar önce gelecek biçimdedir:

1. `docs/01` - `docs/07` okunur.
2. `data/database-implementation.md`: veritabanı ve backend.
3. `base/base.md` → `base/project-setup.md` → `base/api-client.md`.
4. `security/`: `authentication` → `authorization` → `credentials`; `roles/` yanında okunur.
5. `modules/dashboard/` (menü ve ana sayfa) → `modules/assets/` → `base/design-system.md` → `base/ci.md`.
6. `modules/`: `tickets` → `assignments` → `notifications`, `profile-settings` → `maintenance`, `reporting` → `administration`, `search`.
7. `testing/` → `release/`.

Bir modülün içinde sıra: `README.md` → `domain.md` → `repository.md` → `provider.md` → modülün ekran dosyaları. Her dosyada **DUR** noktasında beklenir, bölüm 7'deki testler geçmeden sonrakine geçilmez.

PDD aynı kodu satır satır üretmeyi vaat etmez; aynı kuralı, ekranı, uçları ve testleri üretmeyi hedefler.

## 8. Ortak bölümler ve betik

Bir prompt'un kendi kendine yetmesi için sistem özeti ve modül bilgisi her dosyada bulunur. Bunları elle kopyalamak zamanla farklı sürümler doğururdu. Bu yüzden ortak metin tek yerde yazılır, [`tool/sync_prompts.py`](../../tool/sync_prompts.py) yerleştirir:

| Kaynak | Nereye gider? |
|---|---|
| `base/system-context.md` | Bütün prompt dosyaları |
| `modules/<modül>/module-context.md`, `security/module-context.md` | O modülün dosyaları ve ekranları |
| `docs/modules/<modül>.md` içindeki bir bölüm | Onu anlatan prompt (ekran davranışı, test listesi) |

Yerleşen metin dosyada `<!-- ortak: … -->` ile `<!-- /ortak -->` arasındadır ve elle değiştirilmez. Kaynak değişince:

```bash
python3 tool/sync_prompts.py            # ortak bölümleri yazar
python3 tool/sync_prompts.py --check    # yazmaz; farklı dosya varsa hata verir
python3 tool/sync_prompts.py --report   # on konu başlığı her dosyada var mı, gösterir
```

`--check` her push'ta GitHub Actions'ta çalışır; kaynak ile kopya ayrışırsa CI kırmızı olur. `--report` yalnızca başlığın varlığına bakar, içeriğin doğruluğuna bakmaz; doğruluk kod, test ve commit ile karşılaştırılarak denetlenir.

## 9. Eski ve yeni dosya adları

Günlükteki özgün prompt metinlerinde ve eski commit mesajlarında geçen adların karşılığı:

| Eski ad | Yeni yer |
|---|---|
| `project-setup.md`, `api-client.md`, `design-system.md`, `ci.md` | `base/` |
| `authentication.md` | `security/authentication.md` |
| `navigation-and-roles.md` | `modules/dashboard/README.md` |
| `assets.md`, `tickets.md`, `assignments.md` | `modules/<modül>/README.md` |
| `notifications-profile-settings.md` | `modules/notifications/README.md`, `modules/profile-settings/README.md` |
| `maintenance-reports.md` | `modules/maintenance/README.md`, `modules/reporting/README.md` |
| `administration-and-search.md` | `modules/administration/README.md`, `modules/search/README.md` |
| `testing.md`, `independent-review.md` | `testing/` |
| `final-release.md` | `release/final-release.md` |
