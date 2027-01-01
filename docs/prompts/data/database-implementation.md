# Prompt: Veritabanının uygulanması

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Şemanın kaynağı, mobil için uyarlamalar, buluta taşıma, demo veri, doğrulama |
| Gereksinimler | R02, R03, R09, R11, R27 · FR-33, FR-44 |
| Dokümanlar | [`docs/04`](../../04-database-design.md), [`docs/03`](../../03-technical-architecture.md) "Bulut ortamı", [`docs/06`](../../06-authentication-authorization.md) |
| Dosyalar | `database/01_schema.sql`, `database/02_indexes.sql`, `database/03_views.sql`, `database/04_functions.sql`, `database/05_triggers.sql`, `database/06_sample_data.sql`, `database/07_demo_data.sql`, `backend/src/main/resources/application.properties` |
| Commit'ler | `73d796b` (`docs/04`), `490322e` (kopya; kaynak YDG3 `b4f72b9`), `f21004e` (ayrı veritabanı), `457144b`, `f7b846b` (silme uçları), `1aa3632` (Neon), `f2a56a0` (e-postalar) |
| Günlük | [Kayıt 4](../PROMPT_JOURNAL.md), [Kayıt 5](../PROMPT_JOURNAL.md) |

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

## 1. Rol ve bağlam

PostgreSQL ve Spring Boot bilen bir geliştirici olarak çalışıyorsun. Bu projenin veritabanı **sıfırdan üretilmedi**: aynı öğrencinin başka bir dersteki ITOps Manager backend'inden kopyalandı ve mobil için uyarlandı. İş; şemayı anlamak, belgelemek, ayrı bir veritabanına kurmak ve buluta taşımaktır.

### Akış

- **Önce hazır olmalı:** gereksinimler (`docs/02`).
- **1. Belgele:** şema test veritabanına kurulur, 22 tablo oradan okunur, `docs/04` yazılır (Adım 2).
- **2. Kopyala ve ayır:** `backend/` ve `database/` bu repoya alınır, veritabanı adı `itops_mobile` olur (Adım 4a).
- **3. Uyarla:** yorum ve bildirim silme uçları, 8 saatlik oturum, kayıt cevabı (Adım 4a).
- **4. Taşı:** Neon PostgreSQL 18, Render (Adım 4b).
- **Sonraki adım:** Flutter temeli (Adım 5). Her modül bu tabloları API üzerinden kullanır.

## 2. Amaç

Hocanın istediği en az 15 tabloyu, silme dahil bütün işlemleri ve gerçek online veriyi sağlayan, kurallarını kendisi koruyan bir veritabanı hazır olsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/00` | En az 15 tablo, CRUD, online veri |
| `docs/04` | Tabloların alanları, ilişkiler, bütünlük kuralları, durum geçişleri |
| `database/01` - `05` | Tek doğru kaynak; doküman bunlardan üretilir |
| Backend `entity/`, `AuditAction`, `TicketService`, `NotificationService` | Silme uçlarının dokunduğu sınıflar |

### Veri

22 tablo, dört grupta:

| Grup | Tablolar |
|---|---|
| Kişiler | `departments`, `employees`, `users` |
| Envanter | `asset_categories`, `assets`, `computer_specs`, `printer_specs`, `network_device_specs`, `monitor_specs`, `asset_location_history`, `suppliers`, `purchases` |
| İş | `assignments`, `support_tickets`, `ticket_comments`, `ticket_status_history`, `maintenance_records`, `maintenance_status_history`, `fault_records`, `warranty_service_records` |
| Sistem | `notifications`, `audit_logs` |

| Dosya | İçeriği |
|---|---|
| `01_schema.sql` | Tablolar, `CHECK` ve tekil kısıtlar; bütün yabancı anahtarlar `ON DELETE RESTRICT` |
| `02_indexes.sql` | Arama indeksleri |
| `03_views.sql` | Raporların okuduğu 9 görünüm |
| `04_functions.sql` | Zimmet, iade, devir ve günlük bildirim üretimi (`fn_generate_due_notifications`) |
| `05_triggers.sql` | Durum uyumu, geçiş kuralları, durum geçmişi, silme ve değiştirme yasağı (`fn_block_delete`, `fn_block_modification`), atama denetimi (`fn_assert_it_staff`) |
| `06`, `07` | Örnek ve demo veri; gerçek kişi bilgisi içermez |

**Önemli kurallar:** bir cihaz aynı anda en fazla bir kişide ve en fazla bir açık bakımdadır (kısmi tekil indeks); hasarlı iadede ve kapanan talepte açıklama zorunludur (`CHECK`); geçmiş ve denetim satırı değiştirilemez.

### API

- Veritabanına yalnızca backend ulaşır; mobil hiçbir zaman doğrudan bağlanmaz.
- Mobil için eklenen iki uç: `DELETE /tickets/{id}/comments/{commentId}` (FR-33) ve `DELETE /notifications/{id}` (FR-44).
- Sağlık: `GET /api/health` veritabanına gider, `GET /api/health/live` gitmez.
- Kısıt hatasını `DatabaseErrorMapper` Türkçe 409 mesajına çevirir.

## 4. Kısıtlar

- Yeni tablo ve sütun eklenmez; mobil için gerekmediği `docs/04`'te yazılıdır.
- Şemayı Hibernate değil SQL dosyaları kurar (`ddl-auto=validate`).
- Başka derslerin veritabanlarına (`iots_manager`, `iots_manager_test` ve diğerleri) dokunulmaz; yerelde `itops_mobile` ve `itops_mobile_test` kullanılır.
- Buluttaki veriye elle yazılan her SQL önce gösterilir, onaylanır ve tek işlem olarak çalışır.

### Roller ve yetkiler

- Rol `users.role` sütunundadır: `ADMIN`, `IT_STAFF`, `EMPLOYEE`. Satırın sahibi `employee_id`, `requester_id` ve `recipient_id` sütunlarından okunur.
- Talep ve bakım yalnızca aktif `IT_STAFF`'a atanabilir; tetikleyici denetler.
- Silme yalnızca yorumda ve bildirimde vardır: yorumu yazanı veya `ADMIN`, bildirimi alıcısı siler.
- Yetki tablosu `PermissionMatrixIntegrationTest` ile denenir (ilk hali 46 satır, `78890d9`; Adım 13'te 59).

### Güvenlik

- Bağlantı adresi ve parola yalnızca ortam değişkenindedir (`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`).
- Neon bağlantısı `sslmode=verify-full` ve `channelBinding=require` ile kurulur; `sslmode=disable` reddedildi.
- Parola yalnızca BCrypt özetidir; `ck_users_password_bcrypt` düz metni reddeder.

## 5. Adımlar ve onay noktaları

1. Şemayı boş bir test veritabanına kur, tabloları ve kısıtları oradan oku, `docs/04`'ü yaz.
2. Backend'i ve SQL dosyalarını kopyala; kaynağı commit mesajına ve README'ye yaz.
3. Veritabanı adını değiştir; bütün backend testlerini yeni ad ile çalıştır.
4. İki silme ucunu ekle: yetki, denetim kaydı ve testleriyle.
5. Yetki tablosunu üç rolle dene.
6. Neon'da boş veritabanı aç, `01` - `07` dosyalarını sırayla yükle; Render'ı bağla; üç rolle canlıda dene.
7. Görünen ad değişecekse önce uygulamadan, olmuyorsa onaylı tek işlem SQL ile değiştir (31 Aralık).

Kopyalanan şema dokümandan farklıysa, kural değişikliği gerekiyorsa veya bulut verisine yazılacaksa **DUR** ve sor.

### Ekran ve davranış

- Kendi ekranı yoktur. Kuralın sonucu ekranda görülür: zimmetlenen cihaz "Zimmetli" olur, kilitli işlemde neden yazar, kısıt ihlali Türkçe 409 mesajıdır.
- Silinen hatırlatma bildirimi iş sürüyorsa ertesi gün yeniden oluşur; nedeni Yardım'da yazar.

## 6. Beklenen çıktı biçimi

`database/`, `backend/` kopyası, `docs/04`, README "Backend kurulumu" bölümü.

### Kod

- Kurulum sırası: `01_schema` → `02_indexes` → `03_views` → `04_functions` → `05_triggers` → `06_sample_data` → `07_demo_data`. `99_drop_all.sql` yalnızca yerelde kullanılır.
- `AuditAction`'a yorum silme işlemi eklendi; `01_schema.sql`'deki `CHECK` listesi aynı commit'te güncellendi (`457144b`).
- Çalışan adresleri `07_demo_data.sql`'de `@itops.local` yapıldı (`f2a56a0`); önceki uzantı "demo" içeriyordu.

## 7. Kabul kriterleri ve test planı

- R02: en az 15 tablo; şemada 22 tablo vardır. R03, R27: ekleme, okuma, güncelleme ve silme gerçek veride denenir.

- **Backend entegrasyon testleri** gerçek PostgreSQL üzerinde çalışır: `InventoryIntegrationTest`, `AssignmentIntegrationTest`, `TicketIntegrationTest`, `MaintenanceIntegrationTest`, `NotificationAuditIntegrationTest`, `EmployeeDepartmentIntegrationTest`, `AuthIntegrationTest`, `ReportIntegrationTest`.
- Silme yasağı ve kısıtlar: `AuthIntegrationTest.databaseRejectsUserDelete`, `AuthIntegrationTest.databaseRejectsPlainTextPassword`, `TicketIntegrationTest.invalidTransitionRejectedByDb`, `MaintenanceIntegrationTest.adminCannotBeMaintenanceAssignee`.
- SQL düzeyinde: `database/tests/vize_db_tests.sql` (kaynak projeden gelir).

## 8. Öz denetim listesi

- [ ] `docs/04`'teki tablo ve alanlar `01_schema.sql` ile aynı mı?
- [ ] `lib/` altında veritabanı adresi veya sahte veri var mı? (Beklenen: hayır)
- [ ] Repoda bağlantı parolası var mı? (Beklenen: hayır)
- [ ] Yerelde başka projenin veritabanına yazıldı mı? (Beklenen: hayır)

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Kopya iki projede ayrışır | Mobil kendi kopyasını kullanır, kaynak commit yazılıdır |
| Ücretsiz Neon uyur, ilk sorgu gecikir | 120 sn bekleme ve "Sunucu uyanıyor" mesajı |
| Elle SQL yanlış satırı değiştirir | Numarayla seçim, beklenen satır sayısı, yoksa `ROLLBACK` |

## 10. Sonuç ve sapmalar

- **Sapma, açıkça:** şema bu projede sıfırdan prompt'la üretilmedi. Kaynağı, öğrencinin başka bir dersteki projesinin `b4f72b9` commit'idir. Bu projede yapılan iş; belgeleme, ayırma, iki silme ucu, yetki doğrulaması ve buluta taşımadır.
- Adım 2'de 22 tablo test veritabanından çıkarıldı; silinen hatırlatmanın yeniden oluştuğu görüldü ve dokümana yazıldı.
- Adım 4b'de veri Neon'a (PostgreSQL 18.7) yüklendi; üç rolle canlıda denendi (`2909673`).
- Adım 14, Parça 1'de `docs/04` şema ile yeniden karşılaştırıldı; kullanılmayan tablo bulunmadı (`a9b4365`).
- 31 Aralık'ta görünen kayıt adları ve e-postalar gerçekçi hale getirildi; tablo `testing/testing.md` bölüm 10'dadır. `LT-0135`'in konum geçmişindeki eski ad duruyor; geçmiş kaydı değiştirilmedi.
