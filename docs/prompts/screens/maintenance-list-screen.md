# Prompt: Ekran 14 · Bakım listesi

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/maintenance`, `MaintenanceListScreen`; `?filter=`, `?assetId=` ve `?q=` alır |
| Roller | `ADMIN`, `IT_STAFF`; `EMPLOYEE` menüde görmez, adresten ana sayfaya döner |
| Gereksinimler | FR-12, FR-37, FR-63 · AC-12 · NFR-01, NFR-02, NFR-09, NFR-10 |
| Dokümanlar | [`docs/modules/maintenance.md`](../../modules/maintenance.md) |
| Dosyalar | `lib/screens/maintenance/maintenance_list_screen.dart`, `lib/screens/maintenance/widgets/maintenance_filter_bar.dart`, `lib/screens/maintenance/widgets/maintenance_tile.dart` |
| Commit'ler | `a70998c`, `8e15d1f`, `49a9145`, `28d0430`, `7c7badb` |
| Günlük | Kayıt 16; çevrimdışı Kayıt 18.4 |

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

<!-- ortak: docs/modules/maintenance.md#14. Bakımlar -->
### 14. Bakımlar (`/maintenance`)

| Konu | Davranış |
|---|---|
| Kaynak | `GET /maintenance`, 20'şer kayıt; `PagedListProvider` ve `PagedListView` |
| Açılış | Menüden: "Açık". Kart: "Geciken" veya "Yaklaşan". "Tümünü gör": süzgeçsiz |
| Adres | `?filter=open`, `overdue`, `upcoming`, `all`; cihaz detayından `?assetId=285`. Bilinmeyen değer "Açık" sayılır |
| Arama | "Etiket, açıklama veya servis". Backend cihaz modelinde ve sorumlunun adında aramaz |
| Üst yazı | "{n} bakım" |
| Ekleme | `ModuleFab` "Bakım planla" (`maintenanceCreate`) |

**Durum süzgeci**

| Seçenek | İstek | Sıra | Canlıda |
|---|---|---|---|
| Açık ("planlı, süren ve bekleyen") | `open=true` | En eski tarih üstte | 26 |
| Geciken | `status=PLANNED&to={dün}` | En eski üstte | 9 |
| Yaklaşan ("30 gün içinde") | `status=PLANNED&from={bugün}&to={bugün+30}` | En yakın üstte | 8 |
| Planlandı | `status=PLANNED` | En eski üstte | 19 |
| Devam ediyor · Beklemede | `status=IN_PROGRESS` · `WAITING` | En eski üstte | 4 · 3 |
| Tamamlandı · İptal edildi | `status=COMPLETED` · `CANCELLED` | En yeni üstte | 74 · 1 |
| Süzgeç yok | parametre yok | En yeni üstte | 101 |

Eski üstte sıra `sort=scheduledDate,asc` ile, yeni üstte sıra backend'in varsayılanıyla gelir. Diğer süzgeçler: tür; "Bana atanan" (`mine=true`), yalnızca
`IT_STAFF`'ta görünür, çünkü `ADMIN`'e bakım atanamaz. `assetId` ile açılan listede "Yalnızca bu cihaz" çipi vardır, kapatınca bütün bakımlar gelir.

**Satır** (`AppListRow`): solda `ModuleBadge` (durum ikonu); başlıkta cihaz modeli; altında "PC-0053 · Önleyici bakım" ve "Planlanan: 09.02.2027 · Deniz Kurt"
(sorumlu yoksa "Atanmamış"); durum etiketi.

| Durum | Etiket | Ton | İkon |
|---|---|---|---|
| `overdue` = true | Gecikti | Kırmızı | `event_busy` |
| `PLANNED` | Planlandı | Indigo | `event` |
| `IN_PROGRESS` | Devam ediyor | Indigo | `autorenew` |
| `WAITING` | Beklemede | Turuncu | `hourglass_top` |
| `COMPLETED` | Tamamlandı | Yeşil | `check_circle` |
| `CANCELLED` | İptal edildi | Gri | `do_not_disturb_on` |

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonList`; sonraki sayfada altta gösterge |
| Error | Çizim, mesaj, "Tekrar dene" |
| Empty | Süzgeçsiz: "Henüz bakım yok" ve "Bakım planla". Geciken: "Geciken bakım yok". Yaklaşan: "30 gün içinde planlı bakım yok". Diğer: "Bu ölçütlere uyan bakım yok" ve "Filtreleri temizle" |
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

`MaintenanceListProvider` süzgeci istek parametresine çevirir. Backend'de "geciken" diye bir parametre yoktur; durum ve tarihle istenir.

### Akış

- **Önce:** ortak sayfalı liste, bakım modeli ve kuralları.
- **Üretir:** "Diğer" menüsünden açılan `/maintenance`.
- **Sonra:** satırdan `/maintenance/{id}`, düğmeden `/maintenance/new`. Ana sayfanın "Geciken bakım" ve "Yaklaşan bakım" kartları ile cihaz detayındaki "Bakım kayıtları" buraya gelir.

## 2. Amaç

BT ekibi geciken bakımı gözden kaçırmasın, sıradaki işi tarih sırasıyla görsün.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md` | "14. Bakımlar", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- Satır `maintenance_records`, cihazın etiketi ve modeli, sorumlunun adından gelir. `overdue` sunucuda hesaplanır, telefonda hesaplanmaz.

### API

- `GET /maintenance?page=&size=20&status=&open=&type=&assetId=&mine=&from=&to=&q=&sort=`.
- Geciken: `status=PLANNED&to={dün}`; yaklaşan: `status=PLANNED&from={bugün}&to={bugün+30}`. "Bugün" UTC gününe göredir.

## 4. Kısıtlar

- Gecikme telefonda yeniden hesaplanmaz; etiket cevaptaki `overdue` alanından yazılır.
- Gün sınırı telefonun saatine göre alınmaz; yoksa gece 00.00 - 03.00 arasında kart ile liste farklı sayı gösterir.

### Roller ve yetkiler

| Öğe | Yetki | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| Liste | `maintenanceView` | Var | Var | Yok, 403 |
| "Bana atanan" | `canBeAssignedMaintenance` | Yok | Var | Yok |
| "Bakım planla" | `maintenanceCreate` | Var | Var | Yok |

### Güvenlik

- `EMPLOYEE` için backend `/maintenance` altındaki bütün istekleri 403 ile reddeder.
- Çevrimdışı kopyada maliyet, açıklama ve servis firması yoktur.

## 5. Adımlar ve onay noktaları

1. Başlangıç süzgeci (`MaintenanceFilters.initial`): bilinmeyen değer "Açık" sayılır.
2. Arama, durum, tür ve kişi süzgeçleri (`MaintenanceFilterBar`); cihazdan gelince "Yalnızca bu cihaz" çipi.
3. Satır (`MaintenanceTile`): durum ikonu, cihaz, etiket ve tür, tarih ve sorumlu, `StatusChip.maintenance`.
4. Süzgece göre boş durum metinleri.
5. Kartlardan ve "Tümünü gör" bağlantısından gelen süzgeçler.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "14. Bakımlar" bölümündedir. Form ve doğrulama yoktur.
- Çevrimdışıyken "Açık" süzgecinin son kopyası görünür; arama ve süzgeçler kapalıdır.
- Erişilebilirlik: satır tek düğme olarak okunur, dokunma alanı en az 48 dp'dir, durum renkle birlikte yazıyla da anlatılır.

**Kodda geçen diğer metinler** ({…}: değişken): "Filtreler temizlendi" · "Planlanan bakımlar burada görünür." · "Planlanan günü geçip başlatılmayan bakımlar burada görünür." · "Daha sonraki bakımlar için durum filtresini değiştirin." · "Aramayı kısaltın veya filtreleri kaldırın." · "Bakım ara…" · "Cihaz filtresini kaldır" · "Planlanan: {…} · ${item.assigneeName ?? "

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MaintenanceListScreen` | Ekran 14: Bakım listesi (FR-37). Yalnızca yönetici ve BT. Üyeler: `MaintenanceListScreen({initialFilter, initialQuery, assetId})`. <br>`initialFilter`: Ana sayfa kartının istediği süzgeç (FR-12). <br>`initialQuery`: Genel aramadan gelen metin (FR-71). <br>`assetId`: Cihaz detayından gelindiyse yalnızca o cihazın bakımları. |
| `MaintenanceFilterBar` | Arama ve süzgeçler (FR-37). Üyeler: `MaintenanceFilterBar({searchController, role})`, `searchController`, `role`. |
| `MaintenanceTile` | Bakım satırı: bakım listesi ve genel arama. Üyeler: `MaintenanceTile({item})`, `item`. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/maintenance/maintenance_list_screen_test.dart` | 10 | T06 satır ve altı etiket; "Gecikti" yazıyla ve ikonla ayrılır (FR-37, NFR-10) · T06 yükleniyor, hata ve "Tekrar dene" (NFR-01) · T06 süzgeçler ve arama birlikte gider; boş sonuç temizlenir ve geri alınır (FR-37) · T06 geciken ve yaklaşan boşken kendi mesajı (NFR-01) · T06 ADMIN'e bakım atanamadığı için "Bana atanan" yok (FR-37) · T06 tek cihazın bakımları; çip kapanınca hepsi (FR-37) · T06 sonraki sayfa kaydırınca gelir (NFR-09) · T07 …: iki kart ve "Tümünü gör ›" doğru süzgeçle açar (FR-12) · T07 EMPLOYEE ana sayfasında bakım yok (R14) · T13 liste …×…, %130 yazı: taşma yok (NFR-05) |
| `test/repositories/maintenance_repository_test.dart` | 5 | T02 liste: sayfa ve süzgeçler; haber vermez (FR-37) · T02 detay (FR-37) · T02 planlama gövdesi; boş metin null gider (FR-38) · T02 güncelleme yedi alanın hepsini gönderir (FR-40) · T02 durum değiştirme; reddedilirse haber verilmez (FR-39) |

- Golden: `bakim-listesi-*.png`, `bakim-listesi-sonu-*.png`.
- Emülatör: E1; sekiz süzgecin toplamı API ile aynı (26, 9, 8, 19, 4, 3, 74, 1).

## 8. Öz denetim listesi

- [ ] "Geciken" kartının sayısı listenin toplamıyla aynı mı?
- [ ] Gün sınırı UTC mi?
- [ ] `ADMIN`'de "Bana atanan" var mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Telefon ile sunucunun günü farklıdır | UTC gün; `now` testte sabitlenir |
| Son satır düğmenin altında kalır | Ortak bileşendeki pay |

## 10. Sonuç ve sapmalar

- Emülatörde Geciken 9 ve Yaklaşan 8; kart ile liste aynı (E1, 2026-12-28).
- Son satırın düğmenin altında kalması DUR 1'de bulundu, dört listede birden düzeltildi (`8a73a60`).
- Cihaz modelinde arama yapılmaz; backend desteklemediği için arama ipucunda yazar.
