# Prompt: Bakım modülü

> Bakım modülünün giriş dosyası. İş sırası, onay noktaları ve sonuçlar buradadır; ayrıntı katman ve ekran dosyalarındadır.

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Bakım listesi, detayı, durum akışı, planlama ve düzenleme |
| Gereksinimler | FR-37 - FR-40, FR-45 (bakım kısmı); FR-12 ve FR-74'ün bakım kısmı · AC-12 · K1 - K12 |
| İsterler | R03, R05 - R08, R13, R14, R17, R27 |
| Modül dokümanı | [`docs/modules/maintenance.md`](../../../modules/maintenance.md) |
| Adım ve commit'ler | Adım 12: `b4987df`, `e1c2f34`, `a70998c`, `8e15d1f`, `8a73a60`, `f1ae5b2` |
| Günlük | [Kayıt 16](../../PROMPT_JOURNAL.md) |

**Dosyalar**

| Dosya | Katman | Sırası |
|---|---|---|
| [`domain.md`](domain.md) | Modeller, enum'lar, iş kuralları | 1 |
| [`repository.md`](repository.md) | API uçları, gövdeler, hata kodları | 2 |
| [`provider.md`](provider.md) | Ekran durumu, yenileme, arama | 3 |
| [`maintenance-list-screen.md`](../../screens/maintenance-list-screen.md), [`maintenance-detail-screen.md`](../../screens/maintenance-detail-screen.md), [`maintenance-form-screen.md`](../../screens/maintenance-form-screen.md) | Ekranlar | 4 |
| [`security/authorization.md`](../../security/authorization.md) | Rotaların ve düğmelerin yetkisi | 2 - 4 |

## Ortak sistem bağlamı

<!-- ortak: base/system-context.md -->
Bu bölüm sistemin 1.0.0 sürümündeki halini anlatır. İlgili özelliğe özgü rol, güvenlik ve veri kuralları aşağıdaki numaralı bölümlerdedir.

### Sistem özeti

ITOps Mobile, bir kurumun BT cihazlarını, zimmetlerini, destek taleplerini ve bakımlarını yöneten Android uygulamasıdır. Çalışan kendi cihazını görür ve sorun bildirir; BT personeli işi yürütür; yönetici hesapları,
maliyeti ve denetim kaydını da yönetir. Bütün veri gerçek bir sunucudan gelir; uygulamada örnek (mock) veri yoktur.

| Katman | Teknoloji |
|---|---|
| Mobil | Flutter 3.47.5, Dart 3.13.4, Material 3; yalnızca Android |
| Mobil paketler | `provider` 6.1.6, `go_router` 18.2.1, `dio` 5.11.1, `flutter_secure_storage` 11.2.0, `shared_preferences` 2.5.6, `intl` 0.20.3, `mobile_scanner` 7.5.1, `fl_chart` 1.3.2 |
| Backend | Java 25, Spring Boot 3.5.6 (Web, Security, Data JPA, Validation), `jjwt` 0.12.6 |
| Veritabanı | PostgreSQL 18, 22 tablo; şema `database/01` - `05` SQL dosyalarındadır, Hibernate yalnızca doğrular (`ddl-auto=validate`) |
| Canlı ortam | Backend Render'da (Docker, ücretsiz plan), veritabanı Neon'da. Adres: `https://mobil-itops-manager.onrender.com`, bütün uçların öneki `/api/v1` |

**Mimari.** Her katman yalnızca bir alttakini çağırır; ekran doğrudan HTTP isteği atmaz:

`screens/` ve `widgets/` → `providers/` (`ChangeNotifier`) → `repositories/` (uçlar, JSON → model) → `services/api_client.dart` (Dio, token, hata çevirme) → Spring Boot (`controller` → `service` → `repository`) → PostgreSQL

`models/` ve `core/` (tema, router, yetki, hata sınıfı, biçimlendirme) her katmandan kullanılır. `main.dart` yalnızca servisleri ve genel provider'ları kurar.

### Roller ve yetki sistemi

Her kullanıcının tek rolü vardır (`users.role`). C: ekleme, R: okuma, U: güncelleme, D: silme.

| Alan | `ADMIN` (yönetici) | `IT_STAFF` (BT personeli) | `EMPLOYEE` (çalışan) |
|---|---|---|---|
| Cihaz | C R U, konum değiştirme | C R U, konum hariç | R: yalnızca kendine zimmetli, fiyatsız |
| Zimmet | C R U (zimmetle, iade, devir) | C R U | R: kendi; U: kendi teslimini onaylama |
| Destek talebi | C R U, atama, her yorumu silme | C R U, atama, kendi yorumunu silme | C R: kendi; yorum; kendi yorumunu silme |
| Bakım | C R U | C R U | Yok |
| Bildirim | R U D: kendi | R U D: kendi | R U D: kendi |
| Rapor | Hepsi, maliyet dahil | Maliyet hariç | Yalnızca kendi özeti |
| Kullanıcı ve rol | C R U | R | Yok |
| Kategori | C R U | C R U | Yalnızca seçim listesi |
| Departman | C R U | Yalnızca seçim listesi | Yalnızca seçim listesi |
| Denetim kaydı | R | Yok | Yok |
| Kendi profili | R U (telefon, parola) | R U | R U |

- **Mobilde:** yetki yalnızca `lib/core/permissions.dart` içindedir (`AppAction`, `can(role, action)`). Ekranda `role == ...` yazılmaz. Menü, rota koruması (`app_router.dart`, `redirectFor`) ve düğmeler aynı dosyayı
  kullanır. Yetkisiz adres `/home`'a, oturumsuz kullanıcı `/login`'e yönlenir.
- **Backend'de asıl karar:** (1) `JwtAuthenticationFilter` token'ı ve hesabı denetler, (2) `SecurityConfig` rolün ucu çağırıp çağıramayacağına bakar, (3) Service kaydın sahibini denetler, (4) veritabanı iş kuralını korur. İstek
  elle gönderilse de bu dört kontrol çalışır.
- **Kanıt:** `PermissionMatrixIntegrationTest` 59 satırlık yetki tablosunu üç rolün token'ıyla dener.

### Güvenlik mekanizması

| Konu | Kural |
|---|---|
| Parola | Veritabanında yalnızca BCrypt özeti (`users.password_hash`); `ck_users_password_bcrypt` düz metni reddeder. En az 8 karakter, en fazla 72 bayt |
| Oturum | JWT (HMAC imzalı), süresi 8 saat. İçinde kullanıcı numarası ve parola özetinin parmak izi (`pwf`) vardır; rol ve parola özeti yoktur. Yenileme anahtarı yoktur |
| Her istekte | Kullanıcı veritabanından okunur: hesap kapatılırsa veya rolü değişirse hemen uygulanır |
| Parola değişince | Önceki bütün token'lar 401 alır; değiştiren telefon cevaptaki yeni token'la sürer |
| Kilit | 5 hatalı denemeden sonra 15 dakika. Hatalı giriş mesajı her nedende aynıdır |
| Telefonda token | `flutter_secure_storage` (Android Keystore), anahtar `access_token`. Parola, rol ve kullanıcı bilgisi diske yazılmaz |
| HTTPS | Yayın sürümü yalnızca `https://` adresini kabul eder (`AppConfig.isConfigured`) |
| Çevrimdışı kopya | Beş listenin ilk 20 satırı, kullanıcı ve role bağlı (`ListCache`). Fiyat, maliyet, seri numarası, konum ve notlar saklanmaz; kullanıcılar, denetim kaydı ve raporlar hiç saklanmaz. Çıkışta silinir; Android yedeği kapalıdır |
| Sırlar | `JWT_SECRET` ve veritabanı parolası yalnızca ortam değişkenindedir; koda, log'a, repoya ve ekran görüntüsüne yazılmaz |

Token iptali `ea1796f` ve `8d13ce3`, çevrimdışı kopya `28d0430` ile eklendi; önceki adımlarda yoktular.

### Veri ve silme politikası

- Kayıt silinmez: cihaz emekliye ayrılır, hesap kapatılır, departman pasife alınır. Silmeyi veritabanı da engeller (`fn_block_delete`). Yalnızca yorum ve bildirim silinir.
- Durum geçmişleri ve denetim kaydı değiştirilemez (`fn_block_modification`).
- Zamanlar UTC saklanır (`TIMESTAMPTZ`), mobilde yerel saate çevrilir.

### API kuralları

İstek ve cevap JSON'dur; giriş ve kayıt dışında her istek `Authorization: Bearer <token>` taşır. Sayfalı cevap: `{"content": [], "page": 0, "size": 20, "totalElements": 0, "totalPages": 0}`. Hata biçimi her uçta aynıdır:

```json
{"timestamp": "2026-12-16T10:00:00Z", "status": 409, "error": "Conflict", "message": "Bu seri numarası başka bir cihaza kayıtlı", "path": "/api/v1/assets"}
```

`ApiClient` her hatayı `AppException`'a (`type`, `message`, `fieldErrors`) çevirir; ekran HTTP kodunu bilmez:

| Durum | `type` | Kullanıcının gördüğü |
|---|---|---|
| İnternet yok, zaman aşımı | `network` | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." ve "Tekrar dene"; token silinmez |
| 400 | `validation` | `fieldErrors` ilgili alanın altında, yoksa `message` |
| 401, girişte | `unauthorized` | Backend'in mesajı |
| 401, diğer | `sessionExpired` | Giriş ekranı: "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." |
| 403 | `forbidden` | "Bu işlem için yetkiniz yok." |
| 403, parola zorunlu | `mustChangePassword` | Parola değiştirme ekranı |
| 404 | `notFound` | "Kayıt bulunamadı veya kaldırılmış." |
| 409 | `conflict` | Backend'in Türkçe mesajı; formda girilenler kalır |
| 5xx, okunamayan cevap | `server` | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." |

### Ekran kuralları

- Veri çeken ekran dört durumu gösterir (`AsyncView`, `ViewStatus`): yükleniyor (iskelet), hata ("Tekrar dene"), boş (açıklama), veri. Yenileme hatasında eski veri kalır.
- 600 dp altında tek sütun ve alt menü; 600 dp ve üstünde yan ray, liste en fazla 720 dp, form en fazla 560 dp. 360 dp, 800 dp ve %130 yazıda taşma olmaz.
- Erişilebilirlik: dokunma alanı en az 48 dp, ikon düğmesinin ipucu vardır, anlam yalnızca renkle verilmez, kontrast WCAG AA.
- Renk, boşluk ve yazı boyutu `app_theme.dart` ve `app_colors.dart`'tan gelir; ekranda sabit değer yazılmaz. Metinler Türkçedir, ham değer (`IN_PROGRESS`) gösterilmez.

### Kod kuralları

- Dosya `snake_case.dart`, sınıf `PascalCase`, üye `camelCase`; ekran `XxxScreen`, durum `XxxProvider`, API `XxxRepository`. Kod İngilizce, yorum ve ekran metni Türkçe.
- JSON elle okunur; eksik zorunlu alan ve bilinmeyen enum hatadır. Tarih ve para `core/formatters.dart` ile yazılır.
- 300 satırı geçen ekran `screens/<modül>/widgets/` altında bölünür. Yeni paket ancak modülün dokümanında yazıyorsa eklenir.
- Her parçada `dart format .`, `flutter analyze` (0 sorun) ve `flutter test` geçer; commit mesajı ve test adı gereksinim numarası taşır.
- Testler `test/` altında `lib/` ile aynı klasör yapısındadır ve gerçek sunucuya gitmez; sahte sınıflar yalnızca `test/fakes/` içindedir.
<!-- /ortak -->

## Ortak modül bağlamı

<!-- ortak: modules/maintenance/module-context.md -->
### Bakımın tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `maintenance_records` | `maintenance_id`, `asset_id`, `ticket_id`?, `fault_id`?, `maintenance_type` (`PREVENTIVE`, `CORRECTIVE`), `status` (varsayılan `PLANNED`), `scheduled_date`, `started_date`?, `completed_date`?, `assigned_to_id`?, `cost`? (12,2; negatif olamaz), `covered_by_warranty`, `service_provider`? (150), `description`?, `parts_replaced`? (500) |
| `maintenance_status_history` | `history_id`, `maintenance_id`, `old_status`?, `new_status`, `changed_by_id`, `changed_at` |

- **Kısıtlar:** cihaz başına tek süren bakım (`uq_maintenance_open_asset`); bağlı talep ve arıza aynı cihazın olmalıdır (bileşik yabancı anahtar); tarihler durumla tutarlıdır (`ck_maintenance_started`, `ck_maintenance_completed`).
- **Tetikleyiciler:** `trg_maintenance_02_guard` geçişi ve sorumlunun BT personeli olmasını denetler; `trg_maintenance_03_sync_asset` cihazı "Bakımda" yapar, bitince geri çevirir; `trg_maintenance_04_history` geçmişi yazar.
- **Silme politikası:** bakım silinmez (`trg_maintenance_no_delete`); yanlış plan iptal edilir.

### Bakımın API örnekleri

`GET /maintenance` cevabındaki `content` satırı:

```json
{"maintenanceId": 5, "assetId": 1, "assetTag": "A-0001", "assetModel": "Dell Latitude 5440", "maintenanceType": "PREVENTIVE", "status": "PLANNED", "scheduledDate": "2026-12-30",
 "startedDate": null, "completedDate": null, "assignedToId": 3, "assigneeName": "Ad Soyad", "cost": null, "coveredByWarranty": false, "serviceProvider": null,
 "description": "Toz temizliği", "partsReplaced": null, "ticketId": null, "faultId": null, "overdue": false, "updatedAt": "2026-12-20T08:00:00Z"}
```

Detay ve yazma cevapları `{"maintenance": …, "history": […]}` biçimindedir; geçmiş satırı:

```json
{"historyId": 1, "oldStatus": null, "newStatus": "PLANNED", "changedByName": "Ad Soyad", "changedAt": "2026-12-20T08:00:00Z"}
```

`POST` ve `PUT` gövdeleri; `PUT`'ta gönderilmeyen alan silinir, bu yüzden yedi alan da gider:

```json
[{"assetId": 1, "maintenanceType": "PREVENTIVE", "scheduledDate": "2026-12-30", "assignedToId": 3, "ticketId": null, "serviceProvider": null, "description": "Toz temizliği"},
 {"scheduledDate": "2026-12-30", "assignedToId": 3, "cost": 100, "coveredByWarranty": true, "serviceProvider": null, "description": "Toz temizliği", "partsReplaced": "Fan"}]
```

### Bakım modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model ve kural | `lib/models/maintenance.dart`, `lib/models/maintenance_filters.dart`, `lib/core/maintenance_rules.dart` |
| Repository | `lib/repositories/maintenance_repository.dart` |
| Provider | `lib/providers/maintenance_list_provider.dart`, `lib/providers/maintenance_detail_provider.dart` |
| Ekran | `lib/screens/maintenance/maintenance_list_screen.dart`, `lib/screens/maintenance/maintenance_detail_screen.dart`, `lib/screens/maintenance/maintenance_form_screen.dart` ve `widgets/` |
| Backend | `MaintenanceController`, `MaintenanceService`, `MaintenanceDtos`, `MaintenanceQueryRepository` |
<!-- /ortak -->

## 1. Rol ve bağlam

Kıdemli bir Flutter geliştiricisi olarak çalışıyorsun. Kullanıcı öğrenci; kodu hocaya anlatacak, bu yüzden sade ve açıklanabilir kod yaz.

- **Biten:** Adım 0-11. 21 ekran, 846 mobil test, 228 backend testi, CI yeşil.
- **Hazır parçalar:** `PagedListProvider`, `PagedListView`, `AppListRow`, `ModuleBadge`, `StatusChip`, `FilterMenu`, `AppSearchBar`, `ModuleFab`, `GradientHeader`,
  `SectionCard`, `CardAction`, `ActionBar`, `showAppSheet`, `showConfirmDialog`, `SearchPicker`, `showAssetPicker`, `DateField`, `FormCard`, `SubmitButton`,
  `FormSubmitProvider`, `AppTimeline`, `AsyncView`, `SkeletonList`, `TicketRepository.fetchWorkload`, bakım `AppAction`'ları,
  `MaintenanceType`, `MaintenanceStatus`. Yenisi yazılmaz, bunlar kullanılır.
- **Henüz yok:** `/maintenance` `ComingSoonScreen` gösteriyor. Ana sayfadaki iki bakım kartı bu sayfayı açıyor, "Tümünü gör" yok. Bakım bildirimi
  cihaz detayını açıyor.
- **Backend:** Render'da canlı; gereken uçların hepsi hazır ve testli. Bulutta bakım hatırlatmaları üretilmiyor (bilinen kısıt, karar Adım 14b'de).

### Akış

- **Önce:** zimmet (Adım 10) ve bildirimler (Adım 11).
- **Üretir:** üç bakım ekranı; ortak `PickerField`, `ChoiceField`.
- **Sonra:** aynı adımda raporlar (`../reporting/README.md`), ardından yönetim ekranları (Adım 13).
- **İlişkiler:** başlayan bakım cihazı "Bakımda" yapar; bakım bir talebe bağlanabilir; geciken ve yaklaşan bakım bildirim üretir; maliyeti rapora girer.

## 2. Amaç

BT ekibi geciken ve yaklaşan bakımı görsün, bakımı planlayıp bitirsin, maliyetini yazsın.

- **FR:** FR-37 - FR-40, FR-45 (bakım kısmı), FR-12 (zorunlu); FR-69, FR-74. Ortak: NFR-01 - NFR-05, NFR-09 - NFR-13
- **AC:** AC-12. Modülün kendi kriterleri: K1 - K12 (`maintenance.md`)
- **R:** R03, R05, R06, R07, R08, R09, R13, R14, R17, R27, R28

## 3. Girdiler

**Dokümanlar**

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md` | Tamamı. Alanlar, metinler, iş kuralları ve mesajlar buradan alınır |
| `docs/modules/design-system.md` | Bileşenler, hızlı işlemler (FR-74), golden kuralları |
| `docs/modules/dashboard.md`, `assets.md`, `tickets.md`, `notifications.md` | Bakıma giden bağlantılar |
| `docs/02-functional-requirements.md` | FR-37 - FR-40, NFR'ler, AC-12 |
| `docs/03-technical-architecture.md` | Katmanlar, durum yönetimi, paket listesi |
| `docs/05-ui-ux-guidelines.md` | Renk tabloları, durum renkleri, responsive kurallar |
| `docs/06-authentication-authorization.md` | "Bakım" yetki tablosu |

**Backend** (`backend/src/main/java/com/itops/manager/` altında; yalnızca okunur)

| Dosya | Doğrulanacak bilgi |
|---|---|
| `controller/MaintenanceController.java`, `dto/MaintenanceDtos.java` | Yollar, alan adları, doğrulama mesajları |
| `service/MaintenanceService.java`, `repository/query/MaintenanceQueryRepository.java`, `repository/query/SqlPaging.java` | `PUT` davranışı, süzgeçler, sıra |
| `exception/DatabaseErrorMapper.java` | 400 ve 409 mesajları |
| `database/03_views.sql`, `04_functions.sql`, `05_triggers.sql` (repo kökünde) | Gecikme tanımı, maliyet hesabı, durum geçişleri, cihaz durumu |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

`maintenance_records` yazılır; `maintenance_status_history` ve `assets.status` tetikleyiciyle değişir. Silme yoktur, karşılığı iptaldir.

### API

Beş istek: liste, detay, planlama (`POST`), güncelleme (`PUT`), durum (`PATCH`). Sorumlu seçimi `GET /tickets/workload`, cihaz seçimi `GET /assets`.

## 4. Kısıtlar

- Yalnızca Adım 12. Arıza ve garanti servisi ekranlarına, form taslağına, genel aramaya, kullanıcı ekranlarına geçilmez.
- `backend/`, `database/` ve `docs/00-hoca-duyurusu.md` değişmez. Backend'de eksik bulunursa **DUR** ve sor.
- `POST /notifications/generate` ne koddan ne betikten çağrılır.
- Beklentisi değişebilecek testler yalnızca şunlardır: `/maintenance` için `ComingSoonScreen` bekleyenler, ana sayfanın bakım kartları ve hızlı işlemleri,
  bakım bildiriminin hedefi. Her biri bölüm 10'a yazılır. `DateField` ve `showAssetPicker` genişlerken diğer formların testleri değişmeden geçer.
- Ekranda `role == ...`, renk kodu, sabit `fontSize` ve değişken dışı ölçü yazılmaz.
- Kod İngilizce, yorum ve ekran metni Türkçe. Token ve parola koda, çıktıya, teste veya dokümana girmez.
- **Bulutta yalnızca `MOB-TEST-002` için bakım açılır, tam 2 kayıt.** Demo parolası değiştirilmez.

### Roller ve yetkiler

- `ADMIN` ve `IT_STAFF`: bütün işlemler. Bakım yalnızca `IT_STAFF`'a atanır; yönetici sorumlu olamaz.
- `EMPLOYEE`: erişimi yoktur. Menüde görmez, adresten ana sayfaya döner, istekte 403 alır.
- **Yetki testi satırları** (`ADMIN`, `IT_STAFF`, `EMPLOYEE`): `/maintenance` altındaki bütün satırlar Y Y N.

### Güvenlik

- Kapanan kaydı veritabanı da korur; API'ye doğrudan istek atılsa 409 döner.
- Maliyet çevrimdışı kopyaya yazılmaz.

## 5. Adımlar ve onay noktaları

Her parça kendi testleriyle biter. `dart format`, `flutter analyze` ve `flutter test` geçince commit'lenip push edilir (mesajda FR numarası) ve CI'ın yeşil olduğu görülür.

1. **Parça 1: Bakım modeli ve kuralları (FR-37 - FR-40)**
   1. Bölüm 3'teki backend dosyalarını modül dokümanıyla karşılaştır.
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
4. **DUR 1:** Bakım listesinin, detayının ve formunun açık ve koyu telefon görüntüsünü, test sayısını ve sapmaları göster. Onaysız raporlara geçme.
5. **Emülatör denemesi:** E0 - E9, profile sürümü (`flutter build apk --profile`, bulut ayarıyla). Derlemeden önce boş disk alanına bak; 3 GB'ın altındaysa **DUR** ve sor.
   Emülatör, kullanıcı Docker ve diğer Claude oturumu için "kapattım" dedikten sonra `-gpu host -dns-server 8.8.8.8` ile açılır.
   - **Girişleri sen yap.** Hesaplar: `kerem.erdogan@demo.itops.local` (`EMPLOYEE`), `deniz.kurt@demo.itops.local` (`IT_STAFF`), `ahmet.yilmaz@itops.local` (`ADMIN`).
   - **Giriş ekranını doğrulamadan parola yazma.** Sıra: `uiautomator dump` → "Giriş yap" düğmesi ve parola alanı var mı bak → parola alanına dokun → listeyi yeniden al, odağın
     **parola alanında** olduğunu gör → ancak o zaman `source ~/.itops-env` ile `adb shell input text "$DEMO_PASSWORD"`. Koşullardan biri sağlanmazsa betik parola göndermeden durur.
   - Parola ekrana, çıktıya, dosyaya veya komut metnine açık yazılmaz. Parola alanı doluyken görüntü alınmaz. Aynı hesapta iki giriş başarısız olursa **DUR** ve sor.
   - **"Bakım planla" ve "Kaydet"ten önce** seçili cihazın `MOB-TEST-002` olduğu ekrandan okunarak doğrulanır. Değilse betik durur.
   - **E5'te** "Tamamla"dan önce kaydın maliyetinin 100 ve "Garanti kapsamında"nın açık olduğu API'den okunur; değilse tamamlanmaz.
   - `MOB-TEST-002`'de ikiden fazla bakım görülürse veya başka cihazın kaydı değişirse **DUR** ve sor.
   - Bulunan her hata için önce testi yaz, sonra düzelt.
6. **Bitiş kontrolü (E9):** cihaz Müsait ve İyi, açık bakımı ve zimmeti yok; bakım toplamı E0'dakinden tam 2 fazla; maliyet toplamı aynı. Değilse önce bu düzeltilir.
7. **Kapanış:** bölüm 8 cevaplanır, bölüm 10 doldurulur; `docs/07`, `PROMPT_LOG.md`, `CLAUDE.md` güncellenir.
8. **DUR 2:** Emülatör sonuçlarını, hocanın sorabileceği üç soruyu cevaplarıyla ve günlük kaydı önerisini göster. Adım 13'e geçme.

Doküman ile kod çelişirse **DUR** ve sor. Bir test, beklentisi değiştirilerek geçirilmez (bölüm 4'te sayılanlar dışında).

### Ekran ve davranış

| Ekran | Rota | Görevi |
|---|---|---|
| `MaintenanceListScreen` | `/maintenance` | Süzgeçli liste; geciken ve yaklaşan |
| `MaintenanceDetailScreen` | `/maintenance/:id` | Plan, yapılan iş, bağlantılar, geçmiş; durum akışı |
| `MaintenanceFormScreen` | `/maintenance/new`, `/maintenance/:id/edit` | Planlama ve sonuç bilgileri |

Başlatma, tamamlama ve iptal onay ister.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/maintenance.dart`, `maintenance_filters.dart`; `lib/core/maintenance_rules.dart`; `lib/repositories/maintenance_repository.dart` |
| 2 | `lib/providers/maintenance_list_provider.dart`, `maintenance_detail_provider.dart`; `lib/screens/maintenance/`; `lib/widgets/status_chip.dart`; `lib/core/app_router.dart`, `app_menu.dart`, `permissions.dart`, `notification_target.dart`; `lib/screens/home/home_screen.dart`; `lib/main.dart` |
| 3 | `lib/screens/maintenance/`; `lib/widgets/date_field.dart`, `asset_picker_sheet.dart`; `lib/screens/assets/`, `lib/screens/tickets/`; `lib/screens/home/widgets/home_header.dart` |
| Test | `test/` altında aynı yapıda karşılıkları; `test/golden/` |
| Görüntü | `docs/screenshots/adim12-*.png` |

300 satırı geçen ekran `widgets/` altında bölünür.

**Sohbette gösterilecekler:** her parçada commit numarası, test sayısı, CI sonucu ve sapmalar; DUR 1'de görüntüler; emülatörde senaryo başına sonuç; en sonda
öz denetim cevapları ve denenmeyenler.

### Kod

Sınıflar: `MaintenanceRepository`, `MaintenanceListProvider`, `MaintenanceDetailProvider`, `MaintenanceItem`, `MaintenanceDetail`, `MaintenancePlanInput`, `MaintenanceUpdateInput`, `MaintenanceFilters`. Kurallar: `nextMaintenanceStatuses`, `canUpdateMaintenance`, `canPlanMaintenance`, `canBeAssignedMaintenance`.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K12; AC-12
- **Otomatik testler:** T01 - T13, G14; rapor testleri (T14 - T20) `../reporting/README.md`'dedir. Test adında FR numarası geçer.
- **Emülatör:** E0 - E9, bulut backend'iyle, üç rolle.
- **Komutlar:** `flutter analyze` 0 sorun; `flutter test -j 6` tamamı geçer (golden dahil, bu Mac'te, tek süreçte); CI iki işte de yeşil.

| Gereksinim | Kriter | Otomatik test | Emülatör |
|---|---|---|---|
| FR-37 | K1, K2, K3 | T01, T03, T06 | E1 |
| FR-38 | K4 | T02, T10 | E2, E4 |
| FR-39, AC-12, R27 | K5, K6, K8 | T04, T08, T09, T12 | E3, E4, E5 |
| FR-40 | K5, K7 | T02, T09, T11 | E5 |
| FR-45 | K9 | T05 | E8 |
| FR-12, FR-74 | K2 | T07 | E1 |
| FR-69 | K10 | Yardım'ın hazır rol testi; yeni sorular eklenir | E8 |
| R13, R14, R17 | K10 | T05, T07 | E6, E8 |
| NFR-01, NFR-02, NFR-05, NFR-09 | K1, K11, K12 | T06, T12, T13 | E1, E9 |
| NFR-03, NFR-04 | K4 | T10, T11 | E2 |
| NFR-10 - NFR-13 | K1 | T06, G14 | E6, E9 |

**Emülatörde kalıcı değişiklik:** 2 bakım kaydı (1 tamamlandı, 1 iptal), 7 durum geçmişi satırı, 8 denetim satırı. Cihaz sonunda Müsait ve İyi.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt (test adı, komut çıktısı, dosya) yazılır.

- [x] Bölüm 7'deki her satırın testi var mı ve geçiyor mu?
- [x] Alan adları, mesajlar ve geçişler backend dosyalarıyla karşılaştırıldı mı?
- [x] `PUT` isteği yedi alanın hepsini gönderiyor mu? Hangi test bunu deniyor?
- [x] Kartların sayısı açılan listelerin toplamıyla aynı mı? Emülatördeki sayılar kaç?
- [x] Gün sınırı telefonun gününe göre mi hesaplanıyor? (Beklenen: hayır, UTC)
- [x] Kapanan kayıtta herhangi bir işlem düğmesi var mı? (Beklenen: hayır)
- [x] Her grafiğin değeri renk ve dokunma olmadan okunabiliyor mu?
- [x] Cihaz, talep, zimmet ve bildirim testleri bölüm 4'te sayılanlar dışında değişmeden geçti mi?
- [x] `git diff --stat` içinde `backend/` veya `database/` var mı? (Beklenen: hayır)
- [x] `MOB-TEST-002` Müsait ve İyi mi, bakım sayısı tam 2 mi, maliyet toplamı değişmedi mi?
- [x] Parola, giriş ekranı ve odak doğrulanmadan gönderildi mi? (Beklenen: hayır)
- [x] Modül dokümanı ile kod aynı mı? Farklar bölüm 10'da yazılı mı?
- [x] Denenmeyenler ayrı listelendi mi?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| `PUT` gönderilmeyen alanı siler | Maliyet veya açıklama kaybolur | Form kaydı yeniden okur, bütün alanlar gider; T02, T11 |
| Telefon ile sunucunun günü farklı | Kart 9, liste 10 gösterir | UTC gün; T03 |
| Maliyet girilmeden tamamlanır | Sonradan eklenemez | Onayda uyarı ve "Önce bilgileri gir"; T09 |
| Arızalı cihaz iptalden sonra "Müsait" görünür | Bozuk cihaz zimmetlenebilir | İptal onayında uyarı; T09 |
| Emülatörde yanlış cihaza bakım açılır | Gerçek demo kaydı değişir, silinemez | Kayıttan önce etiket doğrulanır (bölüm 5, madde 8) |
| Golden yalnızca bu Mac'te aynı çıkar | CI kırmızı olur | Golden testleri CI'da çalışmaz (mevcut düzen) |
| Takvim: Adım 12'nin günü 28 Aralık | Adım 13 kayar | Kayarsa docs/07'deki risk kuralı uygulanır; A katmanı ertelenmez |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-28. `b4987df` (dokümanlar), `e1c2f34` (model, kurallar, uçlar), `a70998c` (liste, detay), `8e15d1f` (durum akışı,
  form), `8a73a60` (son satır payı) ve kapanış commit'i.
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
  - Önceki modüllerin testleri değişmeden geçti mi? Yalnızca yukarıda sayılan beklentiler değişti.
  - `backend/` veya `database/` değişti mi? Hayır.
  - Cihaz, kayıt sayısı ve maliyet toplamı beklenen gibi mi? Evet (E9). Parola doğrulanmadan gönderildi mi? Hayır.
  - Modül dokümanları ile kod aynı mı? Evet, farklar yukarıda.
- **Denenmeyenler:** internetsiz durum değiştirme, talebe bağlı bakım, zimmetli cihazın bakımdan "Zimmetli"ye dönmesi, arızalı cihazın "Müsait" olması,
  %130 yazı (hepsi testli); gerçek telefon, ekran okuyucu.
- **Kalıcı kayıtlar:** bakım #200 (Tamamlandı) ve #201 (İptal edildi).
- **Güncellenen dokümanlar:** `07`, `modules/maintenance.md`, `PROMPT_LOG.md`, `CLAUDE.md`.
