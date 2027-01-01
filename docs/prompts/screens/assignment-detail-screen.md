# Prompt: Ekran 9 · Zimmet detayı

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/assignments/:id`, `AssignmentDetailScreen`; teslim onayı burada verilir |
| Roller | `ADMIN`, `IT_STAFF`: bütün zimmetler, iade ve devir · `EMPLOYEE`: kendi zimmeti ve teslim onayı |
| Gereksinimler | FR-23, FR-25 - FR-27 · NFR-01, NFR-08 · R05, R13, R14 |
| Dokümanlar | [`docs/modules/assignments.md`](../../modules/assignments.md) |
| Dosyalar | `lib/screens/assignments/assignment_detail_screen.dart`, `lib/screens/assignments/widgets/assignment_sections.dart`, `lib/screens/assignments/widgets/assignment_history_section.dart`, `lib/screens/assignments/widgets/assignment_action_bar.dart`, `lib/screens/assignments/widgets/assignment_errors.dart` |
| Commit'ler | `2a33b39`, `61eeff3`, `a9d1a46` |
| Günlük | Kayıt 14 |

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

<!-- ortak: modules/assignments/module-context.md -->
### Zimmetin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `assignments` | `assignment_id`, `asset_id`, `employee_id`, `assigned_by_id`, `assigned_at`, `delivery_condition` (varsayılan `GOOD`), `acknowledged_at`?, `returned_at`?, `returned_by_id`?, `return_type`? (`RETURN`, `TRANSFER`), `return_condition`?, `damage_description`? (500), `notes`? (255) |

- **Kısıtlar:** cihaz başına tek açık zimmet (`uq_assignments_active_asset`); iade alanları birlikte dolar (`ck_assignments_return_all_or_none`); "Hasarlı" iadede açıklama zorunludur (`ck_assignments_damage_required`).
- **Tetikleyiciler:** `trg_assignments_01_before_insert` cihazın müsait ve kişisel, çalışanın aktif olduğunu denetler; `trg_assignments_02_after_insert` cihazı "Zimmetli" yapar ve bildirim üretir; `trg_assignments_03_guard_update` kapanan kaydı korur;
  `trg_assignments_04_after_return` iadeden sonra cihazı "Müsait" yapar.
- **Silme politikası:** zimmet silinmez (`trg_assignments_no_delete`); karşılığı iadedir.

### Zimmetin API örnekleri

Liste satırı, detay ve bütün işlemler aynı nesneyi döner:

```json
{"assignmentId": 7, "assetId": 1, "assetTag": "A-0001", "categoryName": "Laptop", "brand": "Dell", "model": "Latitude 5440", "assetStatus": "ASSIGNED",
 "serialNumber": "SN-1", "employeeId": 34, "employeeName": "Ad Soyad", "departmentName": "Muhasebe", "employeeTitle": "Uzman", "assignedAt": "2026-12-20T07:00:00Z",
 "assignedByName": "Ad Soyad", "deliveryCondition": "GOOD", "acknowledgedAt": null, "returnedAt": null, "returnedByName": null, "returnType": null,
 "returnCondition": null, "damageDescription": null, "notes": "Çantasıyla verildi"}
```

Gövdeler sırayla zimmetle, iade al ve devret (durum alanının adı üçünde farklıdır):

```json
[{"assetId": 1, "employeeId": 34, "deliveryCondition": "GOOD", "notes": null},
 {"returnCondition": "DAMAGED", "damageDescription": "Ekran kırık", "markFaulty": true},
 {"newEmployeeId": 35, "condition": "GOOD", "damageDescription": null}]
```

`GET /employees?active=true` satırı:

```json
{"employeeId": 34, "departmentId": 3, "departmentName": "Muhasebe", "firstName": "Ad", "lastName": "Soyad", "email": "ad.soyad@itops.local", "phone": null, "jobTitle": "Uzman", "hireDate": "2024-01-01", "active": true}
```

### Zimmet modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/assignment.dart`, `lib/models/assignment_filters.dart`, `lib/models/employee.dart` |
| Repository | `lib/repositories/assignment_repository.dart`, `lib/repositories/employee_repository.dart` |
| Provider | `lib/providers/assignment_list_provider.dart`, `lib/providers/assignment_detail_provider.dart`, `lib/providers/assignment_history_provider.dart` |
| Ekran | `lib/screens/assignments/assignment_list_screen.dart`, `lib/screens/assignments/assignment_detail_screen.dart`, `lib/screens/assignments/assignment_form_screen.dart` ve `widgets/` |
| Backend | `AssignmentController`, `AssignmentService`, `AssignmentDtos`, `AssignmentQueryRepository` |
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#9. Zimmet detayı -->
### 9. Zimmet detayı (`/assignments/:id`)

| Bölüm | İçerik | Kim görür? |
|---|---|---|
| Başlık (`GradientHeader`) | Durum ikonu, marka ve model, "{etiket} · {kategori}", durum etiketi | Hepsi |
| Cihaz | Etiket, kategori, seri no. "Cihaz detayını aç" | Hepsi. Bağlantı `EMPLOYEE`'de yalnızca **aktif** zimmette vardır: iade edilen cihaz ona 403 döner |
| Kişi | Avatar, ad, birim, unvan | Hepsi |
| Teslim | Veriliş zamanı, veren, teslim durumu, not, teslim onayı zamanı veya "Bekliyor" | Hepsi |
| İade | İade zamanı, alan, türü, durumu, hasar açıklaması. Yalnızca geçmiş zimmette | Hepsi |
| Zimmet akışı (`AppTimeline`) | "Zimmetlendi", "Teslim onaylandı", "İade alındı" / "Devredildi"; en yeni üstte. Bu kaydın tarihlerinden kurulur, istek yoktur | Hepsi |
| Cihazın zimmet geçmişi (`AppTimeline`) | `GET /assets/{id}/assignments`: cihazı bugüne kadar kullananlar, en yeni üstte; bakılan kayıt "Şu an baktığınız kayıt" diye işaretli. Kendi yükleme, hata ve "Tekrar dene" durumu vardır | `ADMIN`, `IT_STAFF` |

Onaylanmadan iade edilen kayıtta onay satırı "Onaylanmadı" yazar; akışta o adım görünmez.

**İşlem çubuğu** (`ActionBar`)

| Zimmet | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Teslim bekliyor, **bana** zimmetli | Birincil "Teslim aldım", ikincil "İşlemler" (İade al, Devret) | Birincil "Teslim aldım" |
| Aktif, diğer | Birincil "İade al", ikincil "Devret" | Çubuk yok |
| Aktif, cihaz "Bakımda" veya "Arızalı" | Birincil "İade al"; "Devret" yok, "Cihaz" bölümünde "Bakımdaki cihaz devredilemez" veya "Arızalı cihaz devredilemez" (iş kuralı 5) | Aynı kural: yalnızca onay |
| İade edildi, Devredildi | Düğme yok: "Kapanan zimmet değiştirilemez" | Çubuk yok |

**Teslim onayı:** `showConfirmDialog`: "Cihazı teslim aldınız mı?", "{marka model} ({etiket}) cihazını aldığınızı onaylıyorsunuz. Onay geri alınamaz.",
"Vazgeç" / "Teslim aldım". Bu sorudan önce istek gitmez (test: T10). Sonuç: `showSuccessMessage` "Teslim onaylandı".

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonDetail`; ikon kutusu listeden Hero ile gelir |
| Error | Mesaj ve "Tekrar dene". 403 ve 404'te "Geri dön" |
| Empty | Kayıt ya vardır ya 404'tür; boş alanın satırı yazılmaz |
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#Etiketler -->
### Etiketler

| Durum | Ton | İkon |
|---|---|---|
| Teslim bekliyor | Turuncu | `assignment_late` |
| Teslim alındı | Yeşil | `check_circle` |
| İade edildi | Gri | `assignment_return` |
| Devredildi | Gri | `swap_horiz` |

`StatusChip.assignment` ile gösterilir. Dört ikon da fontta vardır, yeni ikon gerekmez.
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#Yerleşim -->
### Yerleşim

| Ekran | 600 dp altı | 600 dp ve üstü |
|---|---|---|
| Liste | Tek sütun, tam ekran | Tek sütun, en fazla 720 dp |
| Detay | Bölümler alt alta: cihaz, kişi, teslim, iade, akış, geçmiş | İki sütun: solda cihaz, kişi, teslim, iade; sağda akış, geçmiş |
| Form ve paneller | Tam genişlik | En fazla 560 dp, ortada |

360 dp'de, yatayda ve %130 yazıda taşma olmaz. Klavye açılınca hasar açıklaması ve not alanı görünür kalır.
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#İş kuralları -->
### İş kuralları

1. **Akış** (veritabanı uygular; `ADMIN` ve `IT_STAFF` aynıdır):

   | İşlem | Zimmet | Cihazın durumu | Cihazın fiziksel durumu |
   |---|---|---|---|
   | Zimmetle | Yeni kayıt, "Teslim bekliyor" | Müsait → Zimmetli | Teslim durumu olur |
   | Teslim onayı | "Teslim alındı" | Değişmez | Değişmez |
   | İade al | "İade edildi" | Zimmetli → Müsait; Bakımda ve Arızalı aynen kalır | İade durumu olur |
   | İade al + "Arızalı" yap | "İade edildi" | Zimmetli → Müsait → Arızalı | İade durumu olur |
   | Devret | Eski "Devredildi", yeni "Teslim bekliyor" | Zimmetli kalır | Devir durumu olur |

2. Yalnızca **Müsait** ve **ortak kullanımda olmayan** (`departmentId` boş) cihaz, yalnızca **aktif** çalışana zimmetlenir. Bir cihazın aynı anda
   tek aktif zimmeti olur.
3. **Teslimi yalnızca cihazı alan kişi onaylar.** `ADMIN` başkasının yerine onaylayamaz (403). `ADMIN` ve `IT_STAFF` kendilerine zimmetli
   cihazı onaylar. Karşılaştırma `employeeId` ile yapılır. Onay beklemek iade ve deviri engellemez. İkinci onay isteği hata vermez, aynı kaydı döner.
4. Hasarlı iade cihazı kendiliğinden "Arızalı" yapmaz, cihaz "Müsait" olur. "Arızalı" yapmak yetkilinin ayrı seçimidir.
5. **Devir yalnızca cihaz "Zimmetli" iken olur.** Bakımdaki cihazın da sahibi olabilir (canlıda 65 aktif zimmetin 3'ü); devir istenirse backend
   409 döner. Düğme bu yüzden gösterilmez. İade her durumda alınabilir.
6. "Arızalı yap" yalnızca iadeden sonra cihaz Müsait olduysa uygulanır; bakımdaki cihazda backend bunu **sessizce atlar**. Anahtar bu yüzden
   yalnızca "Zimmetli" cihazda görünür, sonuç mesajı da isteğe göre değil cevaptaki `assetStatus`'a göre yazılır.
7. Fiziksel durum her istekte gönderilir. Gönderilmezse backend "İyi" yazar ve hasar kaydı kaybolur.
8. "Hasarlı" seçiminden vazgeçilirse yazılmış açıklama gönderilmez.
9. **İki sayı aynı değildir:** "Zimmetli" kartı durumu Zimmetli olan cihazları (62), "Aktif zimmet" kartı açık zimmetleri (65) sayar; fark sahibi olan
   bakımdaki cihazlardır. Her kart kendi saydığı listeyi açar, sayı ile listenin toplamı aynı çıkar.
10. "Geri al" yoktur: iade ve onay geri alınamaz, zimmet yeni sahibine bildirim gönderir.
11. Her işlem güncel kaydı döner, ekranda o gösterilir. `AssignmentRepository.changes` zimmet listesini, cihaz listesini, açık cihaz detayını ve
    ana sayfayı yeniler; zimmet, cihazın da durumunu değiştirdiği için cihaz ekranları da bunu dinler.
12. Notun ve açıklamanın başındaki ve sonundaki boşluk atılır; boş not `null` gider.

**Bilinen kısıtlar**

Backend'de bulunan uyumsuzluklar (backend değiştirilmedi):

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Onay bekleyen sayısı var (`pendingAcknowledgements`) ama listede süzen parametre yok | Yönetim tarafında filtre sunulmaz; sayı kartın açıklamasında, durum satırın etiketinde görünür |
| 2 | Bakımdaki cihaz devredilemez, mesajı da yanıltıcıdır ("yalnızca AVAILABLE...") | "Devret" gösterilmez, nedeni yazılır (iş kuralı 5) |
| 3 | `markFaulty` bakımdaki cihazda sessizce atlanır | Anahtar gizlenir, sonuç cevaptan okunur (iş kuralı 6) |
| 4 | Müsait cihaz listesi ortak kullanımdakileri de içerir, süzen parametre yok | Panelde pasif gösterilir |
| 5 | İki hata mesajında ham durum adı var ("AVAILABLE", "DAMAGED") | Mobil kendi cümlesini yazar ("Sunucudan gelen hatalar") |
| 6 | Zimmet cevabında cihaz türü (`specType`) yok | Satırda zimmet durumunun ikonu |
| 7 | Zimmet bildirimi cihaz numarasını taşır, zimmet numarasını taşımaz | Adım 11: bildirim cihaz detayını açar, oradan zimmet detayına geçilir |
| 8 | Eski sahibine iade veya devir bildirimi gitmez | Kendi listesinde görür; ekran bildirim gittiğini söylemez |

Diğerleri:

- Hesabı olmayan veya kapalı çalışana da zimmet yapılabilir (canlıda 55 aktif çalışanın 2'si); o kişi teslimi onaylayamaz, kayıt "Teslim bekliyor"
  kalır. Çalışan listesi hesabın olup olmadığını söylemez.
- `EMPLOYEE` zimmeti reddedemez; yanlışlık varsa talep açar.
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#Yetkilendirme -->
### Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Bütün zimmetler | `assignmentListAll` | ✔ | ✔ | ✖ 403 |
| **R** Kendi zimmetleri | `assignmentListOwn` | ✔ | ✔ | ✔ |
| **R** Zimmet detayı | `assignmentView` | ✔ | ✔ | Kendi; başkasınınki 403 |
| **R** Cihazın zimmet geçmişi | `assignmentListAll` | ✔ | ✔ | ✖ 403 |
| **R** Çalışan seçimi | `assignmentCreate` | ✔ | ✔ | ✖ 403 |
| **C** Zimmetle | `assignmentCreate` | ✔ | ✔ | ✖ 403 |
| **U** Teslimi onayla | `assignmentAcknowledge` | Yalnızca kendi | Yalnızca kendi | Yalnızca kendi |
| **U** İade al | `assignmentReturn` | ✔ | ✔ | ✖ 403 |
| **U** Devret | `assignmentTransfer` | ✔ | ✔ | ✖ 403 |
| **D** Zimmet silme | yok | ✖ | ✖ | ✖ |

İşlemlerin hepsi `permissions.dart`'ta hazırdır. Eklenecek yardımcılar: `canAcknowledge(user, assignment)`, `canReturn(role, assignment)`,
`canTransfer(role, assignment)`, `canAssignAsset(role, status, departmentId)`. Yetki üç yerde uygulanır:

1. **Ekran:** düğme, filtre ve bölümler bu yardımcılarla gösterilir. `EMPLOYEE`'de bütün zimmetler, cihaz geçmişi ve çalışan uçları **hiç çağrılmaz**.
2. **Rota:** `/assignments/new` `assignmentCreate`, `/:id` `assignmentView`, `/:id/return` `assignmentReturn`, `/:id/transfer` `assignmentTransfer` ister (R13).
3. **Backend:** `SecurityConfig` rolü, `AssignmentService` "kendi" kuralını uygular.

**Backend testleri:** yedi zimmet satırı `PermissionMatrixIntegrationTest`'te üç rolle, "kendi" kuralları `AssignmentIntegrationTest`'te deneniyor.
`GET /assets/{id}/assignments` için `EMPLOYEE` reddini deneyen backend testi **yoktur**; canlıda 403 döndüğü görüldü (2026-12-27). Satır, Adım 13'te
`PermissionMatrixIntegrationTest`'e eklendi (2026-12-28).
<!-- /ortak -->

<!-- ortak: docs/modules/assignments.md#Hata yönetimi -->
### Hata yönetimi ve validasyon

**Form kuralları** (hata alanın altında, NFR-03)

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Cihaz `assetId` | ✔ | Müsait ve kişisel | "Cihaz zorunludur" |
| Çalışan `employeeId` | ✔ | Aktif | "Çalışan zorunludur" |
| Yeni çalışan `newEmployeeId` | ✔ | Aktif, şimdiki sahibi değil | "Yeni çalışan zorunludur" |
| Teslim durumu `deliveryCondition` | Hazır seçili | Listeden | Yok |
| İade durumu `returnCondition` | ✔ | Listeden | "İade fiziksel durumu zorunludur" |
| Devir durumu `condition` | ✔ (mobil kuralı, iş kuralı 7) | Listeden | "Fiziksel durum zorunludur" |
| Hasar açıklaması `damageDescription` | "Hasarlı" ise ✔ | Boş olamaz, en fazla 500 | "Hasar açıklaması zorunludur" / "Hasar açıklaması en fazla 500 karakter" |
| Not `notes` | | En fazla 255 | "Not en fazla 255 karakter" |

**Sunucudan gelen hatalar**

| Kod | Ne zaman? | Kullanıcının gördüğü mesaj | Gösterim |
|---|---|---|---|
| 400, `fieldErrors` dolu | Alan kuralı | Backend'in alan mesajı | Alanın altında |
| 400, devir | Aynı çalışan | "Cihaz zaten bu çalışanda" | SnackBar |
| 401 | Oturum bitti | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| 403, detay | Başkasının zimmeti | "Bu işlem için yetkiniz yok." | Hata görünümü, "Geri dön" |
| 404 | Zimmet, cihaz veya çalışan yok | "Kayıt bulunamadı veya kaldırılmış." | Detayda hata görünümü; formda SnackBar |
| 409, zimmetle veya devret | Cihaz artık müsait değil (AC-08) | "Bu cihaz artık zimmetlenemez; durumu değişmiş. Listeden yeniden seçin." Mobilin cümlesi; devirde "Bu cihaz şu anda devredilemez; durumu değişmiş." | Diyalog. Zimmetlemede cihaz seçimi temizlenir, diğer alanlar kalır |
| 409, zimmetle | Çifte zimmet, ortak cihaz, pasif çalışan | Backend mesajı ("Bu cihazın zaten aktif bir zimmeti var (çift zimmet engellendi)", "Ortak kullanım (departmana ait) cihaz kişiye zimmetlenemez", "Pasif çalışana zimmet yapılamaz") | Diyalog; girilenler kalır |
| 409, iade | Zaten kapanmış | "Bu zimmet zaten iade edilmiş veya bulunamadı" | Diyalog; form kapanır, detay yenilenir |
| 409, devir | Zaten kapanmış | "Bu zimmet zaten iade edilmiş; devredilemez" | Aynı |
| 409, onay | Bu sırada iade alınmış | "İade edilmiş zimmet onaylanamaz" | Diyalog; detay yenilenir |
| Ağ hatası | | "Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin." | Ekranda "Tekrar dene"; formda SnackBar |
| 5xx | | "Beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin." | Aynı |

Ham durum adı içeren mesaj (`AVAILABLE`) metninden tanınır ve mobilin cümlesiyle değiştirilir; tanınmayan 409 mesajı olduğu gibi gösterilir.

**Cevabı gelmeyen istek.** Talepten farklı olarak çift kayıt oluşmaz: ikinci zimmet, iade veya devir isteği 409, ikinci onay 200 döner. Yine de ilk istek
kaydedilmiş olabileceği için formda ağ hatasına "İşlem kaydedilmiş olabilir; yeniden denemeden önce zimmet listesini kontrol edin." eklenir.
<!-- /ortak -->

## 1. Rol ve bağlam

`AssignmentDetailProvider` zimmeti ve onayı, `AssignmentHistoryProvider` cihazın önceki sahiplerini yürütür. İki istek ayrıdır: geçmişin hatası detayı bozmaz.

### Akış

- **Önce:** zimmet listesi, iki provider, `canAcknowledge`, `canReturn`, `canTransfer`.
- **Üretir:** `/assignments/:id`.
- **Sonra:** iade ve devir formu (`/assignments/{id}/return`, `/transfer`), cihaz detayı. Cihaz detayındaki "Zimmet detayını aç" buraya gelir.

## 2. Amaç

Cihazın kime, ne zaman, hangi durumda verildiği ve teslim alınıp alınmadığı tartışmasız görünsün.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/assignments.md` | "9. Zimmet detayı", "Etiketler", "Yerleşim", "İş kuralları", "Yetkilendirme", "Hata yönetimi" |

### Veri

- Kayıt `assignments`'tan okunur. Teslim onayı yalnızca `acknowledged_at` alanını doldurur; cihazın durumu değişmez.
- Zimmet akışı bu kaydın tarihlerinden kurulur, ayrı istek gitmez.

### API

- `GET /assignments/{id}`, `POST /assignments/{id}/acknowledge` (gövdesiz).
- Cihazın geçmişi: `GET /assets/{id}/assignments`; yalnızca `ADMIN` ve `IT_STAFF`.

## 4. Kısıtlar

- "Teslim aldım" yalnızca cihazı alan kişide görünür; `ADMIN` başkasının yerine onaylayamaz.
- Onay sorusundan önce istek gitmez.
- Bakımdaki ve arızalı cihazda "Devret" gösterilmez, nedeni yazılır.

### Roller ve yetkiler

| Öğe | `ADMIN`, `IT_STAFF` | `EMPLOYEE` |
|---|---|---|
| Kayıt | Bütün zimmetler | Kendi; başkasınınki 403 |
| "Teslim aldım" | Yalnızca kendilerine zimmetliyse | Kendi bekleyen zimmetinde |
| "İade al", "Devret" | Aktif zimmette | Yok |
| Cihazın zimmet geçmişi | Var | Yok, istek gitmez |
| "Cihaz detayını aç" | Her zaman | Yalnızca aktif zimmette |

### Güvenlik

- Onay yetkisi `employeeId` ile denetlenir; `userId` farklı bir numaradır.
- İade edilen cihazın bağlantısı çalışana gösterilmez, çünkü cihaz artık ona 403 döner.

## 5. Adımlar ve onay noktaları

1. Başlık ve bölümler (`assignment_sections.dart`): cihaz, kişi, teslim, iade.
2. Zimmet akışı (`AppTimeline`).
3. Cihazın zimmet geçmişi: kendi yükleme ve hata durumuyla; bakılan kayıt işaretli.
4. İşlem çubuğu (`AssignmentActionBar`) ve teslim onayı diyaloğu.
5. 409'da (bu sırada iade alınmışsa) diyalog ve yenileme.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "9. Zimmet detayı" bölümündedir. Giriş alanı yoktur.
- Onay isteği sürerken düğme kilitlidir; hata olursa kayıt değişmez ve mesaj çıkar.
- Tablette solda bilgiler, sağda akış ve geçmiş. Erişilebilirlik: akış satırı olay, kişi ve zamanı birlikte okur.

**Kodda geçen diğer metinler** ({…}: değişken): "Zimmet #{…}" · "Seri no" · "İşlemi yapan" · "Henüz zimmet yok" · "devredilecek aktif zimmeti yok"

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `AssignmentDetailScreen` | Ekran 9: Zimmet detayı, işlemleri ve cihazın zimmet geçmişi (FR-23, FR-25 - FR-27). Üyeler: `AssignmentDetailScreen({assignmentId, state})`, `assignmentId`. <br>`state`: Listeden gelen durum: ikon kutusu detay yüklenmeden yerine uçar. |
| `AssignmentSections` | Zimmet detayının bölümleri. Telefonda alt alta, 600 dp ve üstünde iki sütun (docs/05). Üyeler: `AssignmentSections({assignment, role})`, `assignment`, `role`. |
| `AssignmentHistorySection` | Cihazı bugüne kadar kullananlar, en yeni üstte (FR-23). Üyeler: `AssignmentHistorySection({currentId})`. <br>`currentId`: Detayı gösterilen kayıt; çizelgede işaretlenir. |
| `AssignmentActionBar` | Zimmet detayının sabit çubuğu: teslim onayı, iade ve devir (FR-25, FR-26, FR-27). Üyeler: `AssignmentActionBar({assignment, user})`, `assignment`, `user`. <br>`isShownFor(user, assignment)`: Yönetim rolünde çubuk her zaman vardır: işlem yoksa nedeni yazar. |
| `damageRequired` | Yardımcı fonksiyon |
| `assetNotAssignable` | Yardımcı fonksiyon |
| `maybeSaved` | Cevabı gelmeyen istek kaydedilmiş olabilir. |
| `assignmentConflictOf(error, {isAssign})` | Backend'in 409 mesajını ekrandaki karşılığına çevirir. Ham durum adı ("AVAILABLE") içeren mesajın yerine mobilin cümlesi geçer; tanınmayan mesaj olduğu gibi gösterilir, form açık kalır. |

**Ayrıntı adları.** `AssignmentConflict` 409 cevabının ekrandaki karşılığıdır: `message`, `isAssetUnavailable` (cihazın durumu değişmiş), `closesForm`. Backend'in ham metni (`raw`) "AVAILABLE" içeriyorsa mobilin cümlesi gösterilir. İade formu `AssignmentFormScreen.giveBack` ile açılır. Her işlemin adı `label`, ikonu `icon` alanındadır.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/assignments/assignment_detail_screen_test.dart` | 15 | …: bölümler; cihaz geçmişi yalnızca yetkiliye · …: iade edilmiş zimmet; cihaz bağlantısı çalışanda yok (FR-26) · kart işleminin altındaki boşluk diğer kartlarla aynı, dokunma alanı 48 dp; %… yazı (NFR-05) · onaylanmadan devredilen zimmette onay adımı yok (FR-27) · cihazın geçmişi: en yeni üstte, açık kayıt işaretli; hatası yalnızca kendi bölümünde (NFR-01) · yükleniyor, ağ hatası ve "Tekrar dene" (NFR-01) · …: mesaj ve "Geri dön" (NFR-04) · … yalnızca kendi bekleyen zimmetinde görür · işlem çubuğu tablosu (FR-26, FR-27, K8, K9) · "Vazgeç" istek göndermez, "Teslim aldım" bir istek gönderir ve cevabı gösterir · istek sürerken düğme kilitli · 409: bu sırada iade alınmış; mesajdan sonra detay yenilenir · ağ hatası: mesaj, düğme yeniden açılır · T15 onaydan sonra liste ve ana sayfa kendiliğinden yenilenir, uyarı kalkar (FR-12) · T17 detay …×…, %130 yazı: taşma yok (NFR-05) |
| `test/core/assignment_rules_test.dart` | 5 | T03 teslimi yalnızca cihazı alan kişi, bir kez onaylar (FR-25) · T03 aktif zimmet, cihazın durumu ne olursa olsun iade alınır (FR-26) · T03 devir yalnızca cihaz "Zimmetli" iken olur (FR-27) · T03 yalnızca müsait ve kişisel cihaz zimmetlenir (FR-24) · T03 alt adreslerin gerektirdiği işlem (FR-23 - FR-27, R13) |

- Golden: `zimmet-detayi-*.png`. Backend: `AssignmentIntegrationTest.employeeAcknowledgesOnlyOwnAndSeesOnlyOwn`.
- Emülatör: E2, E3, E4, E7.

## 8. Öz denetim listesi

- [ ] "Vazgeç" istek gönderiyor mu? (Beklenen: hayır)
- [ ] `ADMIN` başkasının zimmetinde "Teslim aldım" görüyor mu? (Beklenen: hayır)
- [ ] Geçmiş yüklenemezse detay okunabiliyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Onay düğmesi yanlış kişide görünür | `canAcknowledge` testinde iki numara bilerek farklı seçilir |
| Devir yeni kayıt döner | Eski detayın yerine yenisi açılır |

## 10. Sonuç ve sapmalar

- Emülatörde teslim onayı çalışan ve yönetici hesabıyla verildi; "Vazgeç" sonrası sunucuda onay olmadığı görüldü (E2, E4).
- Arızalı cihazın devir mesajı sonradan eklendi; dokümanda yalnızca bakım vardı.
- **Denenmeyen:** bakımdaki ve arızalı cihazın zimmeti yalnızca testlidir.
