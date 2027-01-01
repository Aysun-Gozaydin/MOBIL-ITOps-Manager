# Prompt: Bakım · Veri modelleri

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Bakım modelleri, süzgeçleri ve durum kuralları |
| Gereksinimler | FR-37 - FR-40 · R06, R07 |
| Dokümanlar | [`docs/modules/maintenance.md`](../../../modules/maintenance.md) |
| Dosyalar | `lib/models/maintenance.dart`, `lib/models/maintenance_filters.dart`, `lib/core/maintenance_rules.dart` |
| Commit'ler | `e1c2f34`, `a70998c`, `49a9145`, `28d0430` |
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

<!-- ortak: docs/modules/maintenance.md#Veri modelleri -->
### Veri modelleri

Zorunlu alan eksikse hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

**`MaintenanceItem`** (`models/maintenance.dart`)

| Grup | Alanlar |
|---|---|
| Kimlik | `maintenanceId`, `maintenanceType`, `status`, `overdue` |
| Cihaz | `assetId`, `assetTag`, `assetModel` |
| Tarih | `scheduledDate`, `startedDate`?, `completedDate`? (saatsiz tarih, `yyyy-MM-dd`) |
| Sorumlu | `assignedToId`?, `assigneeName`? |
| Yapılan iş | `cost`?, `coveredByWarranty`, `serviceProvider`?, `description`?, `partsReplaced`? |
| Bağlantı | `ticketId`?, `faultId`? |

`updatedAt` ekranda kullanılmadığı için modele alınmaz.

**`MaintenanceDetail`**: `maintenance` ve `history[]` (`historyId`, `oldStatus`?, `newStatus`, `changedByName`, `changedAt`). Oluşturma, güncelleme ve durum
değişikliği de bu cevabı döner.

**`MaintenanceType`** ve **`MaintenanceStatus`** `enums.dart`'ta hazırdır. Bilinmeyen değer hatadır, çünkü işlemler duruma göre seçilir.

**`MaintenanceFilters`** (`models/maintenance_filters.dart`): durum süzgeci, tür, "Bana atanan", arama, `assetId`?.
<!-- /ortak -->

<!-- ortak: docs/modules/maintenance.md#İş kuralları -->
### İş kuralları

1. **Durum geçişleri:** Planlandı → Devam ediyor, İptal · Devam ediyor → Beklemede, Tamamlandı, İptal · Beklemede → Devam ediyor, Tamamlandı, İptal.
   Planlanan bakım başlatılmadan tamamlanamaz. Ekran yalnızca izin verilen geçişi gösterir, son karar backend'indir.
2. **Cihaz durumunu backend değiştirir.** Mobil cihaza ayrıca istek atmaz.

   | An | Cihaz |
   |---|---|
   | Planlama, planı iptal | Değişmez |
   | Başlatma | Bakımda |
   | Beklemeye alma, devam | Bakımda kalır |
   | Tamamlama veya **süren bakımı iptal** | Açık zimmet varsa Zimmetli, yoksa **Müsait** |

3. **Arızalı cihaz bakımdan "Müsait" çıkar**, iptalde bile; önceki "Arızalı" durumu saklanmaz. İptal onayındaki uyarı bu yüzdendir.
4. Bir cihazda aynı anda en fazla bir **süren veya bekleyen** bakım olur. Planlanmış bakım sayısı sınırsızdır; ikinci bakım başlatılınca 409 gelir.
5. **Kapanan kayıt değiştirilemez.** Maliyet ve parça tamamlamadan önce girilir. Maliyet girilmeden de tamamlanabilir; "Tamamla" onayı sonradan
   eklenemeyeceğini söyler ve "Önce bilgileri gir"i sunar (karar 2026-12-28).
6. **Düzenleme bütün alanları gönderir.** `PUT`'ta gönderilmeyen alan silinir. Form açılırken kayıt yeniden okunur ve yedi alanın hepsi gönderilir.
7. **Maliyeti `ADMIN` ve `IT_STAFF` görür ve girer** (FR-40; backend de iki role döner). `EMPLOYEE` bakım ekranlarına giremez. Kurumun toplam maliyet raporu
   yalnızca `ADMIN`'dedir (FR-47, `reporting.md`).
8. Cihazın toplam bakım maliyetine yalnızca **tamamlanmış ve garanti dışı** bakımlar girer.
9. Sorumlu yalnızca aktif `IT_STAFF` olabilir. Sorumlusu olmayan bakım da başlatılabilir.
10. **"Bugün" sunucunun gününe göredir (UTC).** Geciken ve yaklaşan sınırları `DateTime.now().toUtc()` ile hesaplanır; yoksa Türkiye'de 00.00 - 03.00 arası
    kart ile liste farklı sayı gösterir. "Gecikti" etiketi hesaplanmaz, cevaptaki `overdue` okunur.
11. Kartın sayısı ile açtığı listenin toplamı aynıdır (canlıda 9 = 9, 8 = 8).
12. `MaintenanceRepository.changes` bakım listesini, ana sayfayı, cihaz listesini ve açık cihaz detayını yeniler.
13. "Geri al" yoktur: durum değişikliği geçmişe yazılır ve geri alınamaz.

**Bilinen kısıtlar**

Backend'de bulunan uyumsuzluklar (backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Geciken ve yaklaşan için parametre yok; `overdue` yalnızca cevapta | Durum ve tarihle süzülür (iş kuralı 10) |
| 2 | Arızalı cihaz bakım iptalinden sonra "Müsait" olur | İptal onayında uyarı |
| 3 | Durum değişikliği not almaz; iptal nedeni yazılamaz | İsteyen önce "Düzenle" ile açıklamaya yazar |
| 4 | `PUT` eksik alanı siler, sürüm denetimi yok | Kayıt formdan önce yeniden okunur; iki kişi aynı anda düzenlerse son kaydeden kalır |
| 5 | Emekli cihaza ve geçmiş tarihe plan yapılabiliyor | Yeni plan formu ikisini de engeller (karar 2026-12-28) |
| 6 | Bitiş tarihine göre sıralama yok | Tamamlananlar planlanan tarihe göre sıralanır |
| 7 | Arama cihaz modelini kapsamaz | Arama ipucu neyin arandığını yazar |
| 8 | Bilinmeyen `status` hata vermez, boş liste döner | Değerler yalnızca enum'dan gönderilir |
| 9 | Sorumlu hatasında ham rol adı var ("IT_STAFF") | Mobil kendi cümlesini yazar |
<!-- /ortak -->

## 1. Rol ve bağlam

Model kaydı, `maintenance_rules.dart` geçişleri taşır; ikisi de ekrandan bağımsız denenir.

### Akış

- **Önce:** `AssetStatus`, `permissions.dart`.
- **Üretir:** bakım modelleri, süzgeçler, dört kural fonksiyonu.
- **Sonra:** repository bu modelleri döndürür (`repository.md`), ekranlar yalnızca modeli görür.

## 2. Amaç

Bir durumdan hangisine geçilebileceği ve neyin düzenlenebileceği tek yerde yazılsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md` | "Veri modelleri", "İş kuralları" |

### Veri

- `MaintenanceItem` = `maintenance_records`, `MaintenanceEvent` = `maintenance_status_history`.
- `isOverdue` cevaptaki `overdue` alanıdır.

### API

- `MaintenancePlanInput` `POST`, `MaintenanceUpdateInput` `PUT` gövdesidir; ikincisinin yedi alanı da zorunlu parametredir.

## 4. Kısıtlar

- Kod üretici paket yok; `fromJson` elle yazılır. Model HTTP'yi ve ekranı bilmez.
- Zorunlu alan eksikse veya enum değeri bilinmiyorsa hata olur; varsayılan değer uydurulmaz.
- Gecikme telefonda hesaplanmaz. Gün süzgeçlerinin "bugün"ü UTC'dir.

### Roller ve yetkiler

- `nextMaintenanceStatuses`, `canUpdateMaintenance`, `canPlanMaintenance`: `EMPLOYEE` için boş veya yanlış.
- `canBeAssignedMaintenance` yalnızca `IT_STAFF`'ta doğrudur.

### Güvenlik

- `toCacheJson` maliyet, firma, açıklama ve değişen parça yazmaz.

## 5. Adımlar ve onay noktaları

1. Enum'lar ve `MaintenanceItem`.
2. `MaintenanceDetail`, `MaintenanceEvent`.
3. İki istek gövdesi.
4. `MaintenanceStatusFilter` ve `MaintenanceFilters.toQuery(now)`.
5. `maintenance_rules.dart`.

Geçişler veritabanındaki `fn_maintenance_guard` ile aynı değilse **DUR** ve sor.

| Enum | Değer (API) ve ekrandaki adı |
|---|---|
| `MaintenanceStatus` | `PLANNED` Planlandı · `IN_PROGRESS` Devam ediyor · `WAITING` Beklemede · `COMPLETED` Tamamlandı · `CANCELLED` İptal edildi |
| `MaintenanceType` | `PREVENTIVE` Önleyici bakım · `CORRECTIVE` Düzeltici bakım |

### Ekran ve davranış

- Bu katmanın ekranı yoktur. Ekranlar enum'un `label` alanını ve hazır metinleri gösterir; ham API değeri ekrana çıkmaz.

**Kodda geçen diğer metinler** ({…}: değişken): "planlı, süren ve bekleyen" · "planlanan günü geçmiş" · "30 gün içinde"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MaintenanceItem` | Bir cihazın bakım kaydı: `GET /maintenance` (FR-37). Üyeler: `MaintenanceItem({id, assetId, assetTag, assetModel, type, status, scheduledDate, coveredByWarranty, isOverdue, startedDate, completedDate, assigneeId, assigneeName, cost, serviceProvider, description, partsReplaced, ticketId, faultId})`, `id`, `assetId`, `assetTag`, `type`, `status`, `scheduledDate`, `startedDate`, `completedDate`, `assigneeId`, `assigneeName`, `cost`, `serviceProvider`, `description`, `partsReplaced`, `ticketId`, `faultId`. <br>`toCacheJson()`: Telefondaki kopya (FR-63): yalnızca satırda görünenler ve okumak için zorunlu olanlar. Maliyet, firma, açıklama ve değişen parça yazılmaz. <br>`assetModel`: Marka ve model birlikte. <br>`coveredByWarranty`: true ise tutar garantiye aittir, maliyet toplamına girmez (iş kuralı 8). <br>`isOverdue`: Planlanan günü geçmiş ve başlatılmamış. Backend hesaplar, telefonda hesaplanmaz. |
| `MaintenanceEvent` | Durum geçmişinin bir satırı. Üyeler: `MaintenanceEvent({id, newStatus, changedByName, changedAt, oldStatus})`, `id`, `oldStatus`, `newStatus`, `changedByName`, `changedAt`. |
| `MaintenanceDetail` | Kayıt ve durum geçmişi. Bütün işlemler de bunu döner. Üyeler: `MaintenanceDetail({item, history})`, `item`. <br>`history`: En eski üstte. |
| `MaintenancePlanInput` | Bakım planlama isteği (FR-38). Üyeler: `MaintenancePlanInput({assetId, type, scheduledDate, assigneeId, ticketId, serviceProvider, description})`, `assetId`, `type`, `scheduledDate`, `assigneeId`, `ticketId`, `serviceProvider`, `description`, `toJson()`. |
| `MaintenanceUpdateInput` | Bakım güncelleme isteği (FR-40). Backend gönderilmeyen alanı siler; bu yüzden bütün alanlar zorunlu parametredir ve hepsi gider (iş kuralı 6). Üyeler: `MaintenanceUpdateInput({scheduledDate, assigneeId, cost, coveredByWarranty, serviceProvider, description, partsReplaced})`, `scheduledDate`, `assigneeId`, `cost`, `coveredByWarranty`, `serviceProvider`, `description`, `partsReplaced`, `toJson()`. |
| `MaintenanceStatusFilter` (enum) | Bakım listesinin durum süzgeci (FR-37). İlk üçünün backend'de kendi durumu yoktur. Üyeler: `open`, `overdue`, `upcoming`, `planned`, `inProgress`, `waiting`, `completed`, `cancelled`, `MaintenanceStatusFilter(label, {status, scope})`, `label`, `status`. <br>`scope`: Yalnızca seçim panelinde yazar. <br>`oldestFirst`: Yapılacak işlerde en eski tarih, biten işlerde en yeni tarih üstte. |
| `MaintenanceFilters` | Bakım listesinin araması ve süzgeçleri (FR-37). Üyeler: `MaintenanceFilters({query, status, type, mine, assetId})`, `query`, `status`, `type`, `assetId`, `isEmpty`, `copyWith({query, status, type, mine, assetId})`. <br>`MaintenanceFilters.initial({name, assetId, query})`: Adresteki `?filter=` ve `?assetId=` değerleri. Cihazın kayıtlarında ve `all` değerinde durum süzülmez; verilmezse veya tanınmazsa "Açık" (docs "14. Bakımlar"). `query` genel aramadan gelen metindir. <br>`upcomingDays`: Ana sayfadaki "Yaklaşan bakım (30 gün)" sayısının aralığı. <br>`mine`: Bana atanan. <br>`toQuery(now)`: Sunucuya giden parametreler; boş süzgeç gönderilmez.  Backend'de "geciken" parametresi yoktur, durum ve tarihle süzülür. |
| `nextMaintenanceStatuses(role, current)` | Bakımın geçebileceği durumlar (FR-39); ilki birincil işlemdir. Kuralı veritabanı uygular (`fn_maintenance_guard`): başlatılmayan bakım tamamlanamaz, kapanan kayıt hiç değişmez. |
| `canUpdateMaintenance(role, current)` | Tamamlanan veya iptal edilen bakımın maliyeti ve açıklaması da değişmez (FR-40). |
| `canPlanMaintenance(role, status)` | Emekli cihaza bakım planlanmaz; backend bunu ancak başlatırken reddeder (karar 2026-12-28). |
| `canBeAssignedMaintenance(role)` | Bakım yalnızca BT personeline atanır; ADMIN atar ama kendisi üstlenemez (iş kuralı 9). |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/models/maintenance_test.dart` | 10 | dolu kayıt · boş alanlar null kalır; "Gecikti" cevaptan okunur · eksik zorunlu alan ve bilinmeyen durum hatadır · detay: ilk satırda önceki durum yoktur (FR-39) · dokuz durum seçeneğinin isteği · tür, bana atanan, cihaz ve arama birlikte gider · gün sunucunundur: Türkiye'de 01.30 iken UTC hâlâ önceki gündür · ay ve yıl sonu · adresteki değerler: kart, "Tümünü gör", menü ve cihaz (FR-12) · copyWith süzgeci hem değiştirir hem kaldırır |
| `test/core/maintenance_rules_test.dart` | 4 | T04 durum geçişleri veritabanı kuralıyla aynıdır (FR-39) · T04 birincil işlem: Başlat, Tamamla, Devam et (FR-39) · T04 kapanan kayıt düzenlenmez (FR-40) · T04 emekli cihaza plan yapılmaz; ADMIN'e bakım atanmaz (FR-38) |

## 8. Öz denetim listesi

- [ ] Planlanan kayıttan doğrudan tamamlamaya geçiş var mı? (Beklenen: hayır)
- [ ] `PUT` gövdesinde eksik alan kalıyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Gece yarısı sayılar kayar | UTC gün ve sabitlenebilen `now` |

## 10. Sonuç ve sapmalar

- Adım 12, Parça 1'de yazıldı; gün sınırı testle sabitlendi.
