# Prompt: Ekran 15 · Bakım formu

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/maintenance/new`, `/maintenance/:id/edit`; `MaintenanceFormScreen`. Resmî listede 15 numaranın parçasıdır, ayrı sayılmaz |
| Roller | `ADMIN`, `IT_STAFF` |
| Gereksinimler | FR-38, FR-40, FR-74 · NFR-03, NFR-04, NFR-05 · R03 |
| Dokümanlar | [`docs/modules/maintenance.md`](../../modules/maintenance.md) |
| Dosyalar | `lib/screens/maintenance/maintenance_form_screen.dart`, `lib/screens/maintenance/widgets/maintenance_form.dart`, `lib/screens/maintenance/widgets/maintenance_target_fields.dart`, `lib/screens/maintenance/widgets/maintenance_work_fields.dart`, `lib/screens/maintenance/widgets/maintenance_assignee_sheet.dart`, `lib/widgets/date_field.dart`, `lib/widgets/picker_field.dart` |
| Commit'ler | `8e15d1f`, `f1ae5b2`, `0e866ba` |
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

<!-- ortak: docs/modules/maintenance.md#15. Bakım formu -->
### 15. Bakım formu (`/maintenance/new`, `/maintenance/:id/edit`)

| Alan | Yeni | Düzenle | Kural |
|---|---|---|---|
| Cihaz | Zorunlu; panelden aranır, `?assetId=` ile seçili gelir | Yalnızca okunur | Emekli cihaz pasif: "Emekli cihaza bakım planlanamaz" |
| Tür | Zorunlu | Yalnızca okunur | Önleyici / Düzeltici |
| Planlanan tarih | Zorunlu | Zorunlu | Yeni planda bugünden önce seçilemez; düzenlemede kayıtlı tarih geçmişte kalabilir |
| Sorumlu | İsteğe bağlı | İsteğe bağlı | Aktif BT personeli ve iş yükü (`GET /tickets/workload`); "Atanmamış" seçilebilir |
| Servis sağlayıcı | İsteğe bağlı | İsteğe bağlı | En fazla 150 karakter |
| Açıklama | İsteğe bağlı | İsteğe bağlı | En fazla 5000 karakter |
| Değişen parça | Yok | İsteğe bağlı | En fazla 500 karakter |
| Maliyet (₺) | Yok | İsteğe bağlı | 0 veya üstü; 10 basamak, 2 ondalık |
| Garanti kapsamında | Yok | Anahtar | "Açıkken bu tutar maliyet raporuna eklenmez" |
| Bağlı talep | Yalnızca `?ticketId=` ile gelirse yazar | Yalnızca okunur | |

Kayıttan sonra: yeni planda detay açılır, düzenlemede detaya dönülür. Kaydedilmemiş değişiklik varken geri çıkışta onay sorulur, gönderim
sürerken çıkılamaz (talep ve zimmet formundaki gibi).
<!-- /ortak -->

<!-- ortak: docs/modules/maintenance.md#Yerleşim -->
### Yerleşim

360 dp'de tek sütun; 800 dp'de detayın bölümleri iki sütun, liste ve form en fazla 720 dp. Yatayda ve %130 yazıda taşma olmaz.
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

<!-- ortak: docs/modules/maintenance.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Liste, detay | `maintenanceView` | ✔ | ✔ | ✖ 403 |
| **C** Planla | `maintenanceCreate` | ✔ | ✔ | ✖ 403 |
| **U** Durum değiştir | `maintenanceChangeStatus` | ✔ | ✔ | ✖ 403 |
| **U** Ayrıntı, maliyet | `maintenanceUpdate` | ✔ | ✔ | ✖ 403 |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Dört işlem `permissions.dart`'ta hazırdır; `actionForPath`'e `/maintenance/new`, `/:id` ve `/:id/edit` eklenir. **Backend testi:** beş uç
`PermissionMatrixIntegrationTest`'te (FR-37 - FR-40 satırları) üç rolle deneniyor. Canlıda `EMPLOYEE` için 403 görüldü (2026-12-28).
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

Aynı form iki işi görür: yeni plan ve süren bakımın sonuç bilgileri. Alanlar kipe göre açılır veya salt okunur olur.

### Akış

- **Önce:** bakım detayı, cihaz seçme paneli, `DateField`, `TicketRepository.fetchWorkload`.
- **Üretir:** iki rota.
- **Sonra:** yeni planda detay açılır, düzenlemede detaya dönülür. Girişleri: bakım listesi, ana sayfadaki hızlı işlem, cihaz detayı (`?assetId=`), talep detayı (`?ticketId=`).

## 2. Amaç

Bakım doğru cihaza, uygulanabilir bir tarihe planlansın; maliyet ve değişen parça kapanmadan yazılsın.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md` | "15. Bakım formu", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `maintenance_records`'a satır ekler veya günceller. Bağlı talep aynı cihaza ait olmak zorundadır (bileşik yabancı anahtar).
- Sorumlu yalnızca aktif BT personeli olabilir; tetikleyici denetler.

### API

- `POST /maintenance` ve `PUT /maintenance/{id}`; `PUT` gövdesi yedi alanın hepsini taşır.
- Sorumlu seçimi: `GET /tickets/workload`; cihaz seçimi: `GET /assets?q=`.

## 4. Kısıtlar

- Yeni planda bugünden önceki gün ve emekli cihaz seçilemez; ikisini backend engellemez, kural mobildedir.
- Düzenlemede cihaz ve tür değişmez.
- Form açılırken kayıt yeniden okunur; eski bilgiyle gönderilmez.

### Roller ve yetkiler

- `maintenanceCreate` ve `maintenanceUpdate`: `ADMIN` ve `IT_STAFF`.
- `EMPLOYEE` iki adresten de ana sayfaya döner; `POST` ve `PUT` ona 403 verir.
- `ADMIN` bakımı başkasına atar, kendisi sorumlu olamaz.

### Güvenlik

- Maliyet sayı olarak doğrulanır; "₺" ve nokta biçimi yalnızca ekrandadır.
- Sorumlu hatasındaki ham rol adı gösterilmez, mobilin cümlesi yazılır.

## 5. Adımlar ve onay noktaları

1. Cihaz, tür, tarih ve sorumlu alanları (`maintenance_target_fields.dart`).
2. Servis, açıklama ve düzenlemede parça, maliyet, garanti (`maintenance_work_fields.dart`).
3. Sorumlu paneli: ad ve süren bakım sayısı, "Atanmamış" seçeneği.
4. Doğrulama, çıkış onayı, gönderim kilidi.
5. Yeni planda ağ hatasına "Bakım oluşmuş olabilir" uyarısı.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "15. Bakım formu" bölümündedir.
- **Doğrulama:** "Cihaz zorunludur", "Bakım türü zorunludur", "Planlanan tarih zorunludur", "Maliyet negatif olamaz"; tamamı "Hata yönetimi" tablosundadır.
- "Garanti kapsamında" açıkken tutarın maliyet raporuna eklenmeyeceği yazar. Form tablette en fazla 560 dp'dir.
- Tarih seçilince hata yazısı hemen kalkar.

**Kodda geçen diğer metinler** ({…}: değişken): "Bakımı düzenle" · "Bakım planlandı" · "Cihaz ve tür" · "Bakımı planla" · "Şu anki seçim" · "Atanabilecek BT personeli yok" · "Sorumlu sonra seçilebilir" · "{…} süren bakım · {…} işlemdeki talep" · "{…} tarihini temizle"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MaintenanceFormScreen` | Ekran 15: Bakım formu. Planlama ve düzenleme aynı ekrandır (FR-38, FR-40). Üyeler: `MaintenanceFormScreen.edit({maintenanceId})`, `maintenanceId`, `assetId`, `ticketId`. <br>`MaintenanceFormScreen.plan({assetId, ticketId})`: `assetId` verilirse o cihaz seçili açılır; `ticketId` o cihazın talebidir. |
| `MaintenanceForm` | Bakım formunun alanları. `item` varsa düzenleme, yoksa yeni plan. Üyeler: `MaintenanceForm({role, item, assetId, ticketId})`, `editTitle`, `role`, `item`, `assetId`, `ticketId`. |
| `MaintenanceTargetFields` | Formun cihaz ve tür alanları. Düzenlemede (`item` varsa) ikisi de yalnızca okunur. Üyeler: `MaintenanceTargetFields({item, form, assetLabel, onPickAsset, type, onTypeChanged, ticketId})`, `item`, `form`, `assetLabel`, `onPickAsset`, `type`, `onTypeChanged`, `ticketId`. |
| `MaintenanceWorkValues` | Formun "İş" bölümündeki değerler; düzenlemede kayıttakilerle dolu gelir. Üyeler: `MaintenanceWorkValues(item)`, `provider`, `description`, `parts`, `cost`, `coveredByWarranty`. |
| `MaintenanceWorkFields` | Servis, açıklama; düzenlemede (`showsResult`) parça, maliyet ve garanti de (FR-38, FR-40). Üyeler: `MaintenanceWorkFields({fields, form, showsResult, onChanged})`, `fields`, `form`, `onChanged`. <br>`showsResult`: Yeni planda henüz yapılan iş yoktur; backend de bu alanları almaz. |
| `showMaintenanceAssigneeSheet(context, {repository, currentId})` | Bakımın sorumlusunu seçtirir (FR-38): aktif BT personeli, iş yüküyle. Vazgeçilirse null döner. |
| `DateField` | Takvimden seçilen tarih alanı; zorunlu değilse temizlenebilir. Üyeler: `DateField({label, onChanged, initialValue, validator, isRequired, firstDate, serverError})`. |
| `PickerField` | Panelden seçilen kayıt alanı (cihaz, çalışan, sorumlu). Değeri form tutar; dokununca `onPick` paneli açar. Üyeler: `PickerField({label, value, emptyError, onPick, serverError})`, `label`, `onPick`, `serverError`. <br>`value`: Seçilen kaydın yazısı; seçilmediyse null. <br>`emptyError`: Seçilmediyse gösterilen hata; null ise alan isteğe bağlıdır. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/maintenance/maintenance_form_screen_test.dart` | 20 | eksik alan doldurulunca hatası hemen kalkar (NFR-03) · zorunlu alanlar boşken istek gitmez (NFR-03) · cihaz, tür, tarih ve sorumlu gider; detay formun yerine açılır · geçmiş gün takvimde seçilemez · form açıkken gün değişirse tarih reddedilir (NFR-03) · emekli cihaz panelde pasif, adresle gelirse seçilmez · talep kendi cihazıyla bağlanır; cihaz değişince bağ kalkar · ağ hatası: yazılanlar kalır, listeye bakması söylenir (NFR-01) · sunucunun alan ve sorumlu hatası alanın altında (NFR-03) · yazılmış formdan çıkış onay ister · bütün alanlar dolu gelir ve değişmeden geri gider; geçmiş tarih kalabilir · virgüllü maliyet; boşaltılan alan null gider · sınırlar istek gitmeden söylenir (NFR-03) · kayıttan sonra detay yeni değerlerle görünür (NFR-02) · kapanmış kayıt formu açmaz; kaydederken kapanmışsa pencere ve detaya dönüş · kapanmış kaydın düzenleme adresi nedeni söyler · durum değişince cihaz detayı, liste ve ana sayfa yeniden istenir (NFR-02) · cihaz detayı, …, …: "Bakım" bölümü (FR-38, R14) · talep …, cihaz …: "Bakım planla" … (FR-38) · T13 … …×…, %130 yazı: taşma yok (NFR-05) |

- Golden: `bakim-formu-*.png`.
- Emülatör: E2, E5, E9 (internetsiz gönderimde kayıt oluşmadı, girilenler kaldı).

## 8. Öz denetim listesi

- [ ] `PUT` yedi alanın hepsini gönderiyor mu?
- [ ] Seçilen tarih hata yazısını kaldırıyor mu?
- [ ] Emekli cihaz panelde seçilebiliyor mu? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| `PUT` gönderilmeyen alanı siler | Kayıt yeniden okunur, bütün alanlar gider |
| Açık bakım sayısı yanlış anlaşılır | Metin "süren bakım"dır; planlananlar sayılmaz |

## 10. Sonuç ve sapmalar

- Emülatörde iki hata bulundu ve düzeltildi: tarih seçilince kalan hata yazısı ve yanlış "açık bakım" metni (E2).
- `PickerField` ve `ChoiceField` zimmet klasöründen ortak bileşenlere taşındı.
- `maintenance_form.dart` 314 satır kaldı; tek formun durumu olduğu için daha fazla bölünmedi.
