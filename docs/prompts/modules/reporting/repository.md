# Prompt: Rapor · Uç noktalar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/reports` uçları |
| Gereksinimler | FR-10, FR-11, FR-46, FR-47 · R09, R11 |
| Dokümanlar | [`docs/modules/reporting.md`](../../../modules/reporting.md) |
| Dosyalar | `lib/repositories/report_repository.dart` |
| Commit'ler | `2bef878`, `55025e7`, `9c3bd35`, `36ccc85` |
| Günlük | Kayıt 16; özet uçları Kayıt 9 |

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

<!-- ortak: modules/reporting/module-context.md -->
### Raporların veri kaynağı

Modül hiçbir tabloya yazmaz. Backend sayıları `ReportQueryRepository` içindeki SQL ile üretir: `assets`, `asset_categories`, `assignments`, `departments`, `support_tickets`, `maintenance_records`, `warranty_service_records`, `purchases`;
görünümler `v_department_asset_distribution`, `v_maintenance_schedule`, `v_maintenance_due_by_interval`; fonksiyon `fn_asset_total_maintenance_cost`. Alan adları SQL sütunlarının camelCase halidir.

### Raporların API örnekleri

Aynı sırayla `/reports/inventory`, `/reports/tickets`, `/reports/maintenance` ve `/reports/costs` (yalnızca `ADMIN`); her diziden bir satır ve yalnızca okunan alanlar:

```json
[{"assetStatus": [{"status": "ASSIGNED", "count": 62}], "categories": [{"category": "Yazıcı", "count": 19}],
  "departmentDistribution": [{"departmentName": "Muhasebe", "usageType": "PERSONAL", "assetCount": 30}]},
 {"byCategory": [{"category": "HARDWARE", "total": 66, "open": 12, "resolved": 54, "avgResolutionHours": 30.5}], "trend": [{"month": "2026-12", "opened": 21, "resolved": 9}]},
 {"schedule": [{"maintenanceId": 1, "status": "PLANNED", "overdue": true, "daysUntil": -3}], "due": [{"daysOverdue": 12, "hasPendingPlan": false}]},
 {"byCategory": [{"category": "Yazıcı", "purchaseValue": 120000, "maintenanceCost": 28700}],
  "topMaintenanceCost": [{"assetId": 18, "assetTag": "YZ-0018", "brand": "HP", "model": "LaserJet", "maintenanceCost": 20450}]}]
```

`usageType` üç değerlidir: `PERSONAL` (zimmetli), `SHARED` (departmanın ortak cihazı), `UNASSIGNED`.

### Rapor modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/reports.dart` |
| Repository | `lib/repositories/report_repository.dart` |
| Provider | `lib/providers/report_provider.dart` |
| Ekran | `lib/screens/reports/reports_screen.dart` ve `widgets/` (dört sekme, özet kutuları) |
| Grafik | `lib/widgets/charts/` (`fl_chart` yalnızca burada kullanılır) |
| Backend | `ReportController`, `ReportQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#API uç noktaları -->
### API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/reports/inventory` | yok | 200 | 401, 403 |
| `GET /api/v1/reports/tickets` | yok | 200 | 401, 403 |
| `GET /api/v1/reports/maintenance` | yok | 200 | 401, 403 |
| `GET /api/v1/reports/costs` | yok | 200 | 401, 403 (`IT_STAFF`, `EMPLOYEE`) |

Sayfalama yoktur. Kullanılmayanlar: `/warranty`, `/asset-risk`, `/department-costs`, `/recent-activity`.
<!-- /ortak -->

<!-- ortak: docs/modules/reporting.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

Giriş alanı yoktur. 401'de giriş ekranı açılır. 403, ağ hatası ve 5xx sekmenin içinde gösterilir; yenilemede hata olursa eski grafikler kalır ve SnackBar çıkar.
<!-- /ortak -->

## 1. Rol ve bağlam

Sınıf Adım 7'de ana sayfa özetleri için yazıldı, Adım 12'de dört rapor eklendi.

### Akış

- **Önce:** `domain.md`, `dashboard_summary.dart`.
- **Üretir:** `ReportRepository`.
- **Sonra:** provider bu sınıfı çağırır (`provider.md`); ekran repository'yi doğrudan yalnızca seçim panelinde kullanır.

## 2. Amaç

Bütün sayısal özetler tek sınıftan gelsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/reporting.md` | "API uç noktaları", "Hata yönetimi" |

### Veri

- Yalnızca okur.

### API

- `GET /reports/me`, `/overview`, `/inventory`, `/tickets`, `/maintenance`, `/costs`.

## 4. Kısıtlar

- `dio` yalnızca `ApiClient` içinde kullanılır; cevap `parseObject` ve `parseList` ile, sayfa `PageResult.fromJson` ile okunur.
- Cevap beklenen biçimde değilse teknik ayrıntı gösterilmez, sunucu hatası verilir.

### Roller ve yetkiler

- `/reports/me` üç role açıktır. `/overview`, `/inventory`, `/tickets`, `/maintenance`: `ADMIN`, `IT_STAFF`. `/costs`: yalnızca `ADMIN`.

### Güvenlik

- `/overview` cevabındaki liste alanları okunmaz; yalnızca `summary` ve aylık seri kullanılır.

## 5. Adımlar ve onay noktaları

1. Özet uçları.
2. Dört rapor ucu.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Hatalar `AppException` olarak yükselir; metnini ve yerini ekran belirler ("Hata yönetimi" tablosu).

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `ReportRepository` | Rapor uçları (`/api/v1/reports`): ana sayfa özetleri ve Raporlar ekranı. Üyeler: `ReportRepository(_api)`, `fetchTickets()`, `fetchMaintenance()`. <br>`fetchMySummary()`: Kullanıcının kendi özeti; bütün roller çağırabilir (FR-10). <br>`fetchOrgSummary()`: Kurum özeti; yalnızca ADMIN ve IT_STAFF, EMPLOYEE 403 alır (FR-11). <br>`fetchInventory()`: Cihaz, talep ve bakım raporları; yalnızca ADMIN ve IT_STAFF (FR-46). <br>`fetchCosts()`: Yalnızca ADMIN; IT_STAFF 403 alır (FR-47). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/repositories/report_repository_test.dart` | 2 | T16 GET /reports/… (FR-46, FR-47) · T16 /reports/…: 403 yetki, bozuk cevap sunucu hatası olur (NFR-04) |
| `test/repositories/dashboard_repositories_test.dart` | 5 | T02 kendi özeti /reports/me ucundan gelir (FR-10) · T02 kurum özeti summary nesnesinden okunur, dıştaki openTickets listesiyle karışmaz (FR-11) · T02 okunmamış sayısı (FR-42) · T02 beklenmeyen veya eksik cevap server hatası olur (NFR-04) · T02 403 yetki hatası olarak döner (FR-11) |

- Backend: `ReportIntegrationTest`, `InsightIntegrationTest`.

## 8. Öz denetim listesi

- [ ] `openTickets` listesi sayıyla karışıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Aynı adlı iki alan (`openTickets`) karışır | Model yalnızca `summary` içindekini okur |

## 10. Sonuç ve sapmalar

- Bulutta iki rolle denendi.
