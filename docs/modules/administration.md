# Modül: Kategori, Departman ve Denetim Kaydı

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 13 · **Gereksinimler:** FR-55 - FR-61, FR-69 · **İsterler:** R02, R03, R05, R07, R08, R09, R13, R14, R15, R17, R27

Aynı adımın diğer kısımları, ister tablosu, backend yetki testi ve kalıcı değişiklik listesi: `user-role-management.md`.

Alanlar ve kurallar `backend/` kodundan okundu (`AssetCategoryController`, `CatalogService`, `CatalogDtos`, `CatalogQueryRepository`, `DepartmentController`, `DepartmentService`,
`DepartmentRequest`, `NotificationController`, `NotificationQueryRepository`, `AuditLogService` ve onu çağıran servisler, `SqlPaging`, `DatabaseErrorMapper`,
`database/01_schema.sql`). Sayılar 2026-12-28'de canlı sunucudan yalnızca okunarak alındı.

## Amaç ve kapsam

BT ekibi cihaz kategorilerini, yönetici departmanları düzenler; yönetici sistemde kimin neyi değiştirdiğini görür.

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-55, FR-56 | Kategori listesi ve formu | Z |
| FR-57, FR-58, FR-59 | Departman listesi, formu, pasife alma ve açma | Z |
| FR-60, FR-61 | Denetim kaydı: sayfalı liste, süzgeçler, eski ve yeni değerler | Z |
| FR-69 | Yardım soruları | F |

**Bu adımda yapılmayacaklar:** kategori ve departman silme (ucu yok), kategoriyi pasife alma (alanı yok), departman yöneticisi veya çalışan taşıma, tedarikçi ve satın alma ekranları,
denetim kaydını dışa aktarma ve kayıttan ilgili sayfaya gitme.

## Veri modelleri

(`?` = boş olabilir)

| Model | Alanlar |
|---|---|
| `AssetCategory` (genişler) | `categoryId`, `name`, `specType` + `maintenanceIntervalDays`?, `assetCount` |
| `Department` (genişler) | `departmentId`, `name`, `active` + `description`? |
| `AuditEntry` (yeni) | `auditId`, `actorUserId`?, `actorName`?, `action`, `entityType`, `entityId`?, `oldValues`?, `newValues`?, `createdAt` |

- `AuditAction` 11 değerlidir (`ck_audit_action`). Bilinmeyen işlem veya kayıt türü hata değildir: ham adıyla gösterilir, çünkü burası salt okunur bir günlüktür.
- `oldValues` ve `newValues` anahtarları kayıt türüne göre değişir; `Map` olarak tutulur, ekranda ortak etiket tablosundan geçer.

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `asset_categories` | Okuma, ekleme, güncelleme |
| `departments` | Okuma, ekleme, güncelleme, pasife alma |
| `assets` | Kategorideki cihaz sayısı (emekliler dahil) |
| `employees` | Departmandaki aktif çalışan sayısı |
| `audit_logs` | Yalnızca okuma; trigger değiştirmeyi ve silmeyi engeller |

## Ekranlar ve davranışları

### 23. Kategoriler (`/categories`)

`GET /asset-categories`; sayfasız, ada göre (canlıda 7). Satır: `ModuleBadge` (türün ikonu), ad, "60 cihaz · 365 günde bir bakım" (aralık yoksa "Periyodik bakım yok").
Dokununca form açılır. `ModuleFab` "Kategori ekle". Üst yazı "{n} kategori". Boşsa "Henüz kategori yok". Az kayıt olduğu için arama yoktur.

Cihaz sayısının altında "Emekli cihazlar dahildir" yazar; Raporlar'daki kategori grafiği emeklileri saymaz.

### 24. Kategori formu (`/categories/new`, `/categories/:id/edit`)

| Alan | Kural |
|---|---|
| Ad | Zorunlu, en fazla 100 karakter; başka kategorinin adıyla büyük-küçük harf farkı olmadan aynı olamaz (iş kuralı 2) |
| Teknik özellik türü | Zorunlu: Bilgisayar, Yazıcı, Ağ cihazı, Monitör, Yok. İçinde cihaz varsa kilitlidir: "{n} cihaz olduğu için değiştirilemez" |
| Bakım aralığı (gün) | İsteğe bağlı, pozitif tam sayı. Boş = periyodik bakım yok |

- Düzenlemede aralığın altında: "Bu kategorideki bütün cihazların bakım ihtiyacı yeniden hesaplanır."
- Yeni kayıtta: "Kategori sonradan silinemez."
- Kayıttan sonra listeye dönülür: "Kategori eklendi", "Kaydedildi". Kaydedilmemiş değişiklikte çıkış onayı sorulur.

### 25. Departmanlar (`/departments`)

`GET /departments` ve `GET /employees?active=true` birlikte istenir (canlıda 10 departman, 55 aktif çalışan). Süzgeç: Aktif, Pasif. Satır: ad, "7 aktif çalışan",
Pasif ise "Pasif" etiketi. Pasifler en altta. Çalışan listesi gelmezse sayı yazılmaz, liste yine açılır. `ModuleFab` "Departman ekle".

### 26. Departman formu (`/departments/new`, `/departments/:id/edit`)

| Alan | Kural |
|---|---|
| Ad | Zorunlu, en fazla 100 karakter; benzer ad kuralı kategoriyle aynı |
| Açıklama | İsteğe bağlı, en fazla 255 karakter |

Düzenlemede altta "Durum" bölümü (FR-59):

| Durum | Görünüm |
|---|---|
| Aktif, çalışanı yok | "Pasife al" → "Departman pasife alınsın mı?" "Yeni cihaz ve çalışan seçimlerinde çıkmaz. Sonra yeniden açabilirsiniz." |
| Aktif, çalışanı var | Düğme kapalı: "{n} aktif çalışanı var; pasife alınamaz" (AC-18) |
| Çalışan sayısı alınamadı | Düğme açık; son kararı backend verir |
| Pasif | "Yeniden aç", onay istemez |

İşlemden sonra sayfa kapanmaz, yeni durum aynı bölümde görünür. "Kaydet" ise listeye döner.

Ekranda "Departman değişiklikleri denetim kaydına yazılmaz." notu vardır.

### 27. Denetim kaydı (`/audit-logs`)

| Konu | Davranış |
|---|---|
| Kaynak | `GET /audit-logs`, 20'şer; `PagedListProvider`, `PagedListView`; en yeni üstte (canlıda 177) |
| Süzgeç | İşlem (11 değer), kayıt türü (`GET /audit-logs/entity-types`), tarih aralığı (iki `DateField`, başlangıç ve bitiş günü dahil) |
| Bölümler | Güne göre başlık (bildirimlerdeki gibi) |
| Üst yazı | "{n} kayıt" ve bilgi satırı: "Departman, çalışan ve parola değişiklikleri burada görünmez." |
| Ekleme, silme | Yoktur |

**Satır:** işlemin ikonu; "Rol değiştirildi · Kullanıcı #110"; altında "Ahmet Yılmaz · 14:32".

| `action` | Metin | | `action` | Metin |
|---|---|---|---|---|
| `CREATE` | Eklendi | | `LOGIN_SUCCESS` | Giriş yapıldı |
| `UPDATE` | Güncellendi | | `LOGIN_FAILED` | Giriş başarısız |
| `STATUS_CHANGE` | Durum değiştirildi | | `ROLE_CHANGE` | Rol değiştirildi |
| `ASSIGN` | Zimmetlendi | | `PASSWORD_RESET` | Parola sıfırlandı |
| `RETURN` | İade alındı | | `DEACTIVATE` | Pasife alındı |
| `DELETE` | Silindi | | | |

**İşlemi yapan:** ad varsa ad. Ad yoksa: `LOGIN_FAILED` → "Bilinmeyen kullanıcı" (e-posta `newValues.email`'dedir), diğerleri → "Sistem".

**Ayrıntı paneli** (`showAppSheet`; istek atmaz, değerler listeyle gelmiştir): işlem, kayıt, kişi, tam zaman, sonra alan alan "eski → yeni".

- Yalnızca bir tarafta olan alan tek değerle yazılır. `UPDATE`'te değişmeyen alanlar "Değişmeyen {n} alanı göster" altında toplanır.
- Alan adı ve değer Türkçeye çevrilir (`role: IT_STAFF` → "Rol: BT Personeli"). Tablosunda olmayan alan ham adıyla görünür, gizlenmez.
- `null` ve `"null"` metni "Boş" yazılır (backend iade ve teslim onayında metin olarak "null" kaydeder). İç içe değer (`specs`) alt satırlara açılır.
- Değer yoksa (giriş kayıtları) "Bu işlemde değer kaydedilmez."

| Durum | Görünüm |
|---|---|
| Loading, Error | `SkeletonList`; çizim, mesaj, "Tekrar dene" |
| Empty | "Bu ölçütlere uyan kayıt yok" ve "Filtreleri temizle" |

### Diğer ekranlardaki bağlantılar

"Diğer"e üç satır eklenir: Kategoriler (`ADMIN`, `IT_STAFF`), Departmanlar ve Denetim kaydı (`ADMIN`). Hepsi yönetim renginde; ikonlar `category`, `apartment`, `history`.

### Yerleşim

Liste ve form en fazla 720 dp. 360 dp, yatay ve %130 yazıda taşma olmaz.

## İş kuralları

1. **İçinde cihaz olan kategorinin türü değişmez** (409). Emekli cihaz da sayılır. Formda alan kilitlidir.
2. **Benzer ad engellenir.** Backend yalnızca birebir aynı adı reddeder; "yazıcı" ile "Yazıcı" ayrı kayıt olabilir ve silinemez. Mobil, eldeki listeyle harf farkını yok sayarak karşılaştırır.
3. **Aktif çalışanı olan departman pasife alınamaz** (409).
4. Pasif departman çalışan ve cihaz seçiminde çıkmaz (`?active=true`); var olan kayıtlarda adı görünmeye devam eder.
5. Kategori `PUT`'u üç alanı da ister; gönderilmeyen aralık silinir. Form üçünü de gönderir. Departmanda `description` için de aynıdır.
6. Bakım aralığı "Periyodik bakım ihtiyacı" raporunu değiştirir (`reporting.md`, Ç7).
7. Yeni kategori, cihazı olmasa da Raporlar'daki iki kategori grafiğinde 0 ile çıkar.
8. **Denetim kaydı salt okunurdur.** Mobil hiçbir yazma isteği göndermez; değiştirme ve silmeyi veritabanı da engeller.
9. **Tarih süzgeci sunucunun gününe göredir (UTC).** Kural koddan ve sunucunun saat ayarından çıkarıldı; canlıda bu saatlerde kayıt olmadığı için ölçülemedi (2026-12-28).
    Türkiye'de 00.00 - 03.00 arasındaki işlem bir önceki günün süzgecinde çıkar. Satırdaki saat telefonun saatidir.
10. `CategoryRepository.changes` ve `DepartmentRepository.changes` kendi listelerini yeniler. Cihaz formu ve raporlar açılışta zaten yeniden okur.

**Bilinen eksik.** Backend şunları `audit_logs`'a yazmaz: departman ekleme, güncelleme ve pasife alma; çalışan kaydı; kayıt başvurusu; parola değişikliği; kişinin kendi
telefonu (`DepartmentService`, `EmployeeService` ve `AuthService` okundu). Ekran bunu bilgi satırında söyler ve kaydın eksiksiz olduğunu iddia etmez.

**Bilinen kısıtlar**

| No | Kısıt | Mobildeki karşılığı |
|---|---|---|
| 1 | Tek kategori ucu yok (`GET /{id}` yok) | Form, listeyi yeniden okuyup kaydı bulur; yoksa "Kategori bulunamadı" |
| 2 | Kategori silinemez ve pasife alınamaz | Yeni kayıtta uyarı |
| 3 | Departman cevabında çalışan sayısı yok | Aktif çalışanlar telefonda sayılır |
| 4 | Denetimde tek işlem süzülür, "girişler hariç" denemez (177 kaydın 132'si giriş) | Tür ve tarih süzgeci birlikte kullanılır |
| 5 | Geçersiz `action` hata vermez, boş liste döner | Değer yalnızca enum'dan gönderilir |
| 6 | Kategori adı büyük-küçük harfe duyarlı karşılaştırılır; "yazıcı" ile "Yazıcı" ayrı kayıt olabilir | Telefonda harf farkını yok sayan kontrol (iş kuralı 2) |
| 7 | Departman, çalışan kaydı, kayıt başvurusu, parola ve kendi telefon değişikliği denetim kaydına yazılmaz | Ekranda bilgi satırı ("Bilinen eksik") |
| 8 | Tarih süzgeci UTC gününe göredir | İş kuralı 9 |

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/asset-categories` | yok | 200, liste | 401 |
| `POST /api/v1/asset-categories` | `name`, `specType`, `maintenanceIntervalDays` | 201 | 400, 401, 403, 409 |
| `PUT /api/v1/asset-categories/{id}` | aynı | 200 | 400, 401, 403, 404, 409 |
| `GET /api/v1/departments`, `/{id}` | `active` | 200 | 401, 404 |
| `POST /api/v1/departments` | `name`, `description` | 201 | 400, 401, 403, 409 |
| `PUT /api/v1/departments/{id}` | aynı | 200 | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/departments/{id}/status` | `active` | 200 | 400, 401, 403, 404, 409 |
| `GET /api/v1/audit-logs` | `page`, `size`, `action`, `entityType`, `from`, `to` | 200, `PageResponse` | 400, 401, 403 |
| `GET /api/v1/audit-logs/entity-types` | yok | 200, yalnızca kaydı olan türler (canlıda 7) | 401, 403 |

`size` en fazla 100. Kullanılmayan parametreler: `actorUserId`, `entityId`.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R, C, U** Kategori yönetimi | `categoryManage` (yeni) | ✔ | ✔ | ✖ |
| **R, C, U** Departman yönetimi, durum | `departmentManage` (yeni) | ✔ | ✖ | ✖ |
| **R** Denetim kaydı | `auditView` (yeni) | ✔ | ✖ | ✖ |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Kategori ve departman **okuma** uçları üç role açıktır, çünkü seçim listesidir; yönetim ekranı ise yazma yetkisi ister. Canlıda `IT_STAFF` ve `EMPLOYEE` denetim kaydında 403 aldı
(2026-12-28). `AppSection`'a üç bölüm, `actionForPath`'e form adresleri eklenir.

## Hata yönetimi ve validasyon

| Alan | Mesaj |
|---|---|
| Kategori adı | "Kategori adı zorunludur" · "Ad en fazla 100 karakter" · "Bu isimde bir kategori zaten var" |
| Tür, aralık | "Teknik özellik türü zorunludur" · "Bakım aralığı pozitif olmalı" · "Geçerli bir sayı girin" |
| Departman | "Departman adı zorunludur" · "Departman adı en fazla 100 karakter" · "Açıklama en fazla 255 karakter" · "Bu isimde bir departman zaten var" |
| Tarih aralığı | "Bitiş tarihi başlangıçtan önce olamaz" |

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 409, ad | Başkası aynı adı eklemiş | Mesaj ad alanının altında; girilenler kalır (AC-17) |
| 409, tür | Bu sırada cihaz eklenmiş | "Kategoride cihaz varken teknik özellik türü değiştirilemez"; girilenler kalır |
| 409, departman | Bu sırada çalışan eklenmiş | Backend mesajı; sayı yenilenir |
| 404 | Kayıt yok | Mesaj ve "Geri dön" |
| 401 / 403 | | Giriş ekranı / "Bu işlem için yetkiniz yok" |
| Ağ, 5xx | | Listede hata görünümü; formda yazılanlar kalır, yeni kayıtta "Kayıt oluşmuş olabilir; yeniden göndermeden önce listeyi kontrol edin." eklenir |

## Diğer modüllerle ilişkiler

- **Cihazlar (Adım 8):** kategori ve aktif departman seçimi; türe göre teknik alanlar. `AssetCategory` ve `Department` modelleri ortaktır.
- **Raporlar (Adım 12):** iş kuralı 6 ve 7.
- **Kullanıcılar:** rol ve durum değişikliği denetim kaydında görünür.
- **Yardım (FR-69):** "Kategorinin türünü neden değiştiremiyorum?" (`ADMIN`, `IT_STAFF`), "Departmanı neden pasife alamıyorum?" ve "Denetim kaydında hangi işlemler görünmez?" (`ADMIN`).

## Test senaryoları

**Kabul kriterleri**

| No | Kriter | Gereksinim |
|---|---|---|
| K7 | Kategoriler cihaz sayısı ve bakım aralığıyla listelenir | FR-55 |
| K8 | Kategori eklenir ve güncellenir; benzer ad reddedilir, cihazı olanın türü kilitlidir (AC-17) | FR-56, R27 |
| K9 | Departman listesi; aktif ve pasif renk olmadan da ayırt edilir; ekleme ve güncelleme | FR-57, FR-58 |
| K10 | Çalışanı olan departman pasife alınamaz, nedeni yazar; olmayan alınır ve açılır (AC-18) | FR-59 |
| K11 | Denetim kaydı sayfalı gelir; üç süzgeç backend parametresi olarak gider; eksik işlemler ekranda yazar | FR-60, NFR-09 |
| K12 | Kişi, zaman, eski ve yeni değer Türkçe görünür; bilinmeyen alan gizlenmez; yazma isteği yoktur (AC-19) | FR-61 |

**Otomatik testler**

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T10 | Birim | Üç model: boş aralık, boş açıklama, boş kişi, bilinmeyen işlem | K7, K9, K12 |
| T11 | Birim | Repository'ler: yol, metot, gövde; boş aralık `null` gider; denetim süzgeçlerinin parametreleri | K8 - K11 |
| T12 | Ekran | Kategori listesi ve formu: benzer ad, kilitli tür, 409'lar, "Kategori bulunamadı" | K7, K8 |
| T13 | Ekran | Departman listesi ve formu: çalışan sayısı, kapalı düğme, sayı alınamayınca 409, yeniden açma | K9, K10 |
| T14 | Birim | Denetim metinleri: 11 işlem, kayıt türleri, alan ve değer çevirisi, `"null"`, iç içe değer, bilinmeyen kullanıcı ve sistem | K12 |
| T15 | Ekran | Denetim listesi: dört durum, süzgeçler, gün başlıkları, sonraki sayfa, ayrıntı paneli, değişmeyen alanlar | K11, K12 |
| G18 | Golden | Kategori listesi ve formu, departman formu, denetim listesi ve ayrıntısı; telefon açık ve koyu, denetim listesi ayrıca tablet | K7 - K12 |

**Emülatörde** (E0 - E4, E9 ve kalıcı değişiklikler `user-role-management.md`'de)

| No | Senaryo | Kriter |
|---|---|---|
| E5 | `IT_STAFF`: "MOB-TEST Kategori" eklenir (tür Yok, aralık boş), aralığı 365 yapılır; aynı adı küçük harfle ekleme reddedilir; "Yazıcı" kategorisinin türü kilitli görünür (kaydedilmez) | K7, K8 |
| E6 | `ADMIN`: "MOB-TEST Departman" eklenir, açıklaması değişir, pasife alınır; "Muhasebe"de düğme kapalı ve nedeni yazılıdır | K9, K10 |
| E7 | `ADMIN`: Fatma'nın rol değişikliği ve kategori kaydı ayrıntısıyla görünür; işlem ve tarih süzgecinin toplamı API ile aynı; `IT_STAFF` token'ı 403 alır (API) | K11, K12 |

**Sonuç (2026-12-28):** denendi; senaryo sonuçları ve sapmalar `prompts/modules/administration/README.md` bölüm 10'da. Benzer ad denemesinde kayıt düğmesine internet kapalıyken basıldı.

**Gerçek ortamda denenemeyecekler** (yalnızca testli): eş zamanlı 409'lar, bilinmeyen işlem veya kayıt türü, "Sistem" satırı (bulutta zamanlanmış üretim kaydı yok).

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/asset_category.dart`, `department.dart`, `audit_entry.dart` | Modeller |
| `core/audit_text.dart` | İşlem, kayıt türü, alan ve değer metinleri; saf fonksiyon |
| `repositories/category_repository.dart`, `department_repository.dart`, `audit_repository.dart` | Uçlar |
| `providers/category_list_provider.dart`, `department_list_provider.dart`, `audit_list_provider.dart` | Listeler |
| `screens/categories/`, `screens/departments/`, `screens/audit/` | Ekranlar |

- Kategori okuma `AssetRepository`'den `CategoryRepository`'ye taşınır; iki kopya kalmaz.
- Form gönderimi `FormSubmitProvider` ile yapılır. Yeni ikon ve paket eklenmez.
