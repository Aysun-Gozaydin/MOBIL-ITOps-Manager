# Prompt: Bakım · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/maintenance` uçları |
| Gereksinimler | FR-37 - FR-40 · R09, R11 |
| Dokümanlar | [`docs/modules/maintenance.md`](../../../modules/maintenance.md) |
| Dosyalar | `lib/repositories/maintenance_repository.dart` |
| Commit'ler | `e1c2f34`, `49a9145` |
| Günlük | Kayıt 16 |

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

<!-- ortak: docs/modules/maintenance.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/maintenance` | `page`, `size`, `sort`, `status`, `open`, `type`, `assetId`, `mine`, `from`, `to`, `q` | 200, `PageResponse` | 401, 403 |
| `GET /api/v1/maintenance/{id}` | yok | 200, detay | 401, 403, 404 |
| `POST /api/v1/maintenance` | `assetId`, `maintenanceType`, `scheduledDate`, `assignedToId`, `ticketId`, `serviceProvider`, `description` | 201, detay | 400, 401, 403, 404 |
| `PUT /api/v1/maintenance/{id}` | `scheduledDate`, `assignedToId`, `cost`, `coveredByWarranty`, `serviceProvider`, `description`, `partsReplaced` | 200, detay | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/maintenance/{id}/status` | `status` | 200, detay | 400, 401, 403, 404, 409 |
| `GET /api/v1/tickets/workload` | yok | 200, BT personeli ve iş yükü | 401, 403 |

- `size` varsayılan 20, en fazla 100. Sıralanabilen alanlar: `scheduledDate`, `status`, `assetTag`, `cost`; başkası sessizce yok sayılır.
- Kullanılmayanlar: `assigneeId` parametresi, istekteki `faultId`, `/faults`, `/warranty-services`.
- Aynı duruma geçme isteği 200 döner ve kayıt yazmaz.
<!-- /ortak -->

<!-- ortak: docs/modules/maintenance.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

| Alan | Mesaj |
|---|---|
| Cihaz, tür, tarih | "Cihaz zorunludur" · "Bakım türü zorunludur" · "Planlanan tarih zorunludur" |
| Tarih, yeni plan | "Planlanan tarih bugünden önce olamaz" (yalnızca mobilde) |
| Servis, açıklama | "Servis sağlayıcı en fazla 150 karakter" · "Açıklama en fazla 5000 karakter" |
| Değişen parça | "Değişen parçalar en fazla 500 karakter" |
| Maliyet | "Maliyet negatif olamaz" · "Maliyet en fazla 10 basamak ve 2 ondalık" |

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 400, alan | Doğrulama | Mesaj alanın altında |
| 400, sorumlu | Kişi bu sırada pasife alınmış | "Bu kişiye artık bakım atanamıyor. Başka birini seçin." |
| 404 | Kayıt veya cihaz yok | Mesaj ve "Geri dön" |
| 409, ikinci bakım | Cihazda süren bakım var | "Bu cihazda zaten açık (devam eden/bekleyen) bir bakım var"; kayıt Planlandı kalır |
| 409, geçiş veya kapanmış kayıt | Başkası bu sırada değiştirmiş | Backend mesajı; ardından detay yenilenir |
| 409, emekli cihaz | Cihaz emekliye ayrılmış | "Emekli cihaz için bakım başlatılamaz" |
| 401 | Oturum bitti | Giriş ekranı |
| Ağ, 5xx | | Listede hata görünümü; formda yazılanlar kalır, yeni planda "Bakım oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol edin." eklenir; durum değişikliğinde SnackBar, kayıt değişmez |
<!-- /ortak -->

## 1. Rol ve bağlam

Beş metot bakımın bütün hayatını karşılar; silme yoktur.

### Akış

- **Önce:** `domain.md`, `ApiClient`.
- **Üretir:** `MaintenanceRepository`.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Bakım istekleri tek yerde toplansın, cihaz ekranları değişikliği öğrensin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- Durum değişikliği `assets.status`'u da değiştirir (tetikleyici); mobil ikinci istek atmaz.

### API

- `fetchPage`, `fetchDetail`, `plan`, `update`, `changeStatus`.
- Sayfa cevabı `PageResult`'tır: `content`, `page` (0'dan başlar), `size`, `totalElements`, `totalPages`.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.

### Roller ve yetkiler

- Bütün uçlar `ADMIN` ve `IT_STAFF`; `EMPLOYEE` hepsinde 403 alır.

### Güvenlik

- Maliyet sayı olarak gider; biçimlendirilmiş metin gönderilmez.

## 5. Adımlar ve onay noktaları

1. Süzgeçli liste.
2. Detay.
3. Planlama ve güncelleme.
4. Durum değişikliği ve `changes`.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MaintenanceRepository` | Bakım uçları (`/api/v1/maintenance`); yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır. Bakım silinmez; yanlış plan iptal edilir. Üyeler: `MaintenanceRepository(_api)`, `pageSize`, `fetchDetail(id)`, `update(id, input)`. <br>`changes`: Bakım eklenince veya değişince haber verir. Bakım cihazın durumunu da değiştirdiği için cihaz ekranları da bunu dinler (iş kuralı 12). <br>`fetchPage({page, size, filters, now})`: `now` gün süzgeçleri içindir; testte sabitlenir. <br>`plan(input)`: Kayıt "Planlandı" olarak açılır (FR-38). <br>`changeStatus(id, status)`: Cihazın durumunu da backend değiştirir (FR-39). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/maintenance_repository_test.dart` | 5 | T02 liste: sayfa ve süzgeçler; haber vermez (FR-37) · T02 detay (FR-37) · T02 planlama gövdesi; boş metin null gider (FR-38) · T02 güncelleme yedi alanın hepsini gönderir (FR-40) · T02 durum değiştirme; reddedilirse haber verilmez (FR-39) |

- Backend: `MaintenanceIntegrationTest`.

## 8. Öz denetim listesi

- [ ] Geciken ve yaklaşan süzgecinin tarihleri testte sabit mi?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| `sort` unutulursa yapılacak iş listenin sonunda kalır | Repository testi parametreyi karşılaştırır |

## 10. Sonuç ve sapmalar

- Adım 12'de yazıldı; sekiz süzgecin toplamı bulutta API ile karşılaştırıldı (E1).
