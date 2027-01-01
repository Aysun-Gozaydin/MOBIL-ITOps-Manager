# Prompt: Ekran 15 · Bakım detayı

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/maintenance/:id`, `MaintenanceDetailScreen`; durum akışı ve onaylar |
| Roller | `ADMIN`, `IT_STAFF`; aralarında fark yoktur |
| Gereksinimler | FR-37, FR-39, FR-40, FR-45 · AC-12 · NFR-03, NFR-04 · R27 |
| Dokümanlar | [`docs/modules/maintenance.md`](../../modules/maintenance.md) |
| Dosyalar | `lib/screens/maintenance/maintenance_detail_screen.dart`, `lib/screens/maintenance/widgets/maintenance_sections.dart`, `lib/screens/maintenance/widgets/maintenance_action_bar.dart`, `lib/screens/maintenance/widgets/maintenance_complete_dialog.dart`, `lib/screens/maintenance/widgets/maintenance_errors.dart` |
| Commit'ler | `a70998c`, `8e15d1f` |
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

<!-- ortak: docs/modules/maintenance.md#15. Bakım detayı -->
### 15. Bakım detayı (`/maintenance/:id`)

`GradientHeader` (cihaz modeli, etiket, tür, durum etiketi) ve bölümler:

| Bölüm | İçerik |
|---|---|
| Plan | Planlanan, başlangıç ve bitiş tarihi; sorumlu |
| Yapılan iş | Açıklama, değişen parça, servis sağlayıcı, maliyet, "Garanti kapsamında". Boş alan "Girilmedi" |
| Bağlantılar | "Cihazı aç"; varsa "Talep #309" (talep detayı) ve "Arıza kaydı #12" (yalnızca yazı) |
| Geçmiş | `AppTimeline`: durum, kişi, zaman; en yeni üstte |

**İşlem çubuğu**

| Durum | Birincil | "İşlemler" paneli |
|---|---|---|
| Planlandı, Gecikti | Başlat | Düzenle · İptal et |
| Devam ediyor | Tamamla | Beklemeye al · Düzenle · İptal et |
| Beklemede | Devam et | Tamamla · Düzenle · İptal et |
| Tamamlandı, İptal edildi | Çubuk yok | "Kapanan bakım kaydı değiştirilemez" yazar |

**Onaylar** (`showConfirmDialog`). "Beklemeye al" ve "Devam et" geri döndürülebildiği için onay istemez.

| İşlem | Metin |
|---|---|
| Başlat | "Bakım başlatılsın mı?" "{etiket} cihazı "Bakımda" olur. Cihaz birine zimmetliyse zimmet sürer." |
| Tamamla | "Bakım tamamlansın mı?" Girilmiş maliyet ve parça gösterilir. "Tamamlanan kayıt değiştirilemez." Maliyet boşsa: "Maliyet girilmedi, sonradan eklenemez." Düğmeler: "Önce bilgileri gir" (düzenleme formu), "Tamamla" |
| İptal et | "Bakım iptal edilsin mi?" "İptal edilen kayıt yeniden açılamaz." Bakım başlamışsa ek: "Cihaz bakımdan çıkar ve kullanılabilir görünür. Arızası sürüyorsa durumunu cihaz detayından "Arızalı" yapın." |

Sonuç mesajları: "Bakım başlatıldı", "Bakım beklemeye alındı", "Bakıma devam ediliyor", "Bakım tamamlandı", "Bakım iptal edildi".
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

Bakımın başladığı, beklediği ve bittiği yer burasıdır. Hangi düğmenin görüneceğini `nextMaintenanceStatuses`, son kararı veritabanı verir.

### Akış

- **Önce:** bakım listesi, `MaintenanceDetailProvider`, `maintenance_rules.dart`.
- **Üretir:** `/maintenance/:id`.
- **Sonra:** "Düzenle" `/maintenance/{id}/edit` formunu, bağlantılar cihaz ve talep detayını açar. Bakım bildirimleri buraya gelir.

## 2. Amaç

Bakımın ne aşamada olduğu, kimin ne yaptığı ve cihazın bundan nasıl etkilendiği açık olsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/maintenance.md` | "15. Bakım detayı", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- `maintenance_records` ve `maintenance_status_history` tek cevapta gelir.
- Başlatınca cihaz "Bakımda" olur; bitince açık zimmeti varsa "Zimmetli", yoksa "Müsait". Bunu `trg_maintenance_03_sync_asset` yapar.

### API

- `GET /maintenance/{id}`; `PATCH /maintenance/{id}/status`, gövde `{"status": "IN_PROGRESS"}`.
- Cihazda süren bakım varken ikinci bakım başlatılırsa 409: "Bu cihazda zaten açık (devam eden/bekleyen) bir bakım var".

## 4. Kısıtlar

- Mobil cihaza ayrı durum isteği göndermez.
- Kapanan kayıtta hiçbir işlem düğmesi yoktur.
- Durum değişikliğinin not alanı yoktur; iptal nedeni önce "Düzenle" ile açıklamaya yazılır.

### Roller ve yetkiler

| İşlem | Yetki | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|
| Görme | `maintenanceView` | Var | 403 |
| Başlat, beklet, tamamla, iptal | `maintenanceChangeStatus` | Duruma göre | 403 |
| Düzenle | `maintenanceUpdate` | Kayıt kapanmamışsa | 403 |

### Güvenlik

- Maliyet `ADMIN` ve `IT_STAFF`'a görünür; kurumun toplam maliyet raporu yalnızca `ADMIN`'dedir.
- Kapanan kayda yazma isteğini veritabanı da reddeder (409).

## 5. Adımlar ve onay noktaları

1. Başlık ve dört bölüm: plan, yapılan iş, bağlantılar, geçmiş.
2. İşlem çubuğu ve "İşlemler" paneli.
3. Başlatma, tamamlama ve iptal onayları; maliyet boşsa tamamlama onayında uyarı ve "Önce bilgileri gir".
4. Başlamış bakımın iptalinde cihazın "Müsait" görüneceği uyarısı.
5. 409'da mesaj ve detayın yenilenmesi.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "15. Bakım detayı" bölümündedir. Giriş alanı yoktur.
- "Beklemeye al" ve "Devam et" geri döndürülebildiği için onay istemez; diğer üçü ister.
- Tablette bölümler iki sütundur. Erişilebilirlik: geçmiş satırı durum, kişi ve zamanı birlikte okur.

**Kodda geçen diğer metinler** ({…}: değişken): "Bakım #{…}" · "Başlangıç" · "Atanmamış" · "Maliyet: {…}${item.coveredByWarranty ? " · "Değişen parça: ${item.partsReplaced ?? "

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `MaintenanceDetailScreen` | Ekran 15: Bakım detayı, işlemleri ve durum geçmişi (FR-37, FR-39, FR-40). Üyeler: `MaintenanceDetailScreen({maintenanceId, icon})`, `maintenanceId`. <br>`icon`: Listeden gelen durum ikonu: kutu detay yüklenmeden yerine uçar. |
| `MaintenanceSections` | Bakım detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05). Üyeler: `MaintenanceSections({detail})`, `detail`. |
| `maintenanceClosedMessage` | Kapanan kaydın değişmeyeceği; işlem çubuğunda ve düzenleme formunda yazar. |
| `MaintenanceActionBar` | Bakımın işlem çubuğu (FR-39, FR-40). Hangi durumda ne yapılabileceği `maintenance_rules.dart` dosyasındadır; kapanan kayıtta işlem yoktur. Üyeler: `MaintenanceActionBar({item, role})`, `item`, `role`. |
| `CompleteChoice` (enum) | — |
| `showMaintenanceCompleteDialog(context, item)` | Tamamlama onayı (FR-39). Kapanan kayda maliyet ve parça eklenemediği için ikisini gösterir ve önce düzenlemeyi de sunar (karar 2026-12-28). Vazgeçilirse null döner. |
| `assigneeErrorOf(error)` | Sorumlu bu sırada pasife alınmışsa alanın altındaki yazı. Backend metni ham rol adı içerir ("IT_STAFF"); mobil kendi cümlesini yazar. |
| `maintenanceFormError(error, {isPlan})` | Alanın altında veya pencerede gösterilmeyen hata; yoksa null. |

**Ayrıntı adları.** İşlem çubuğunun değerleri: `start` "Başlat", `resume` "Devam et", `hold` "Beklemeye al", `complete` "Tamamla", `cancel` "İptal et"; her birinin `label` ve `icon` alanı vardır. Tamamlama onayında maliyetin yanına " (garanti kapsamında)" eklenir.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/maintenance/maintenance_detail_screen_test.dart` | 14 | T08 bölümler, bağlantılar ve geçmiş (FR-37, FR-40) · T08 boş alanlar "Girilmedi"; talep yoksa bağlantısı da yok (FR-37) · T08 listeden açılır ve geri dönülür; olmayan kayıtta "Geri dön" (FR-37, NFR-01) · T05 bakım bildirimi bakım detayını açar (FR-45) · T08 … işlemleri (FR-39, FR-40) · T08 …: işlem yok, nedeni yazar (FR-40) · T09 başlatma onayla; "Vazgeç" istek göndermez; çift dokunma tek istek (FR-39, NFR-08) · T09 beklemeye alma ve devam onay istemez (FR-39) · T09 tamamlama: maliyet yoksa uyarır, "Önce bilgileri gir" formu açar (FR-40) · T09 tamamlama onayı girilmiş maliyeti ve parçayı gösterir (FR-40) · T09 … iptali: cihaz uyarısı … (FR-39) · T09 409 "…": pencere, sonra yenileme (FR-39) · T09 ağ hatasında kayıt değişmez, mesaj çıkar (NFR-01) · T13 detay …×…, %130 yazı: taşma yok (NFR-05) |
| `test/core/maintenance_rules_test.dart` | 4 | T04 durum geçişleri veritabanı kuralıyla aynıdır (FR-39) · T04 birincil işlem: Başlat, Tamamla, Devam et (FR-39) · T04 kapanan kayıt düzenlenmez (FR-40) · T04 emekli cihaza plan yapılmaz; ADMIN'e bakım atanmaz (FR-38) |

- Golden: `bakim-detayi-*.png`. Backend: `MaintenanceIntegrationTest`.
- Emülatör: E3, E4, E5, E8; AC-15 uçtan uca senaryosunda bakım #202 bu ekrandan tamamlandı.

## 8. Öz denetim listesi

- [ ] Kapanan kayıtta işlem düğmesi var mı? (Beklenen: hayır)
- [ ] Maliyetsiz tamamlamada uyarı çıkıyor mu?
- [ ] Cihaz ve ana sayfa elle yenilenmeden güncelleniyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Arızalı cihaz iptalden sonra "Müsait" görünür | İptal onayında uyarı |
| Maliyet girilmeden tamamlanır, sonradan eklenemez | Onayda uyarı ve düzenlemeye geçiş |

## 10. Sonuç ve sapmalar

- Emülatörde #200 tamamlandı, #201 iptal edildi; ikinci bakımın başlatılması reddedildi (E4).
- Onaya "Vazgeç" düğmesi eklendi; prompt iki düğme yazıyordu.
- **Denenmeyen:** internetsiz durum değiştirme yalnızca testlidir.
