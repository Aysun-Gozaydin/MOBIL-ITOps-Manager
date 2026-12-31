# Kimlik Doğrulama ve Yetkilendirme

> Giriş, kayıt, oturum, roller ve işlem bazında yetkiler.

**Durum:** Onaylandı · **Tarih:** 2026-12-16 · **Karşıladığı isterler:** R10-R17 (bkz. `07-requirements-checklist.md`)

- **Kimlik doğrulama (authentication):** "Sen kimsin?" Giriş yapan kullanıcı doğrulanır.
- **Yetkilendirme (authorization):** "Bunu yapabilir misin?" Kullanıcının rolü ve kaydın sahibi kontrol edilir.

Adım 4a'da backend'e eklenenler: 8 saatlik oturum, yorum silme, bildirim silme. Tablonun tamamı `PermissionMatrixIntegrationTest` ile üç rolle denendi (2026-12-18).

Yetki tablosu backend'in kaynak kodundan (`SecurityConfig` ve Service sınıfları) çıkarıldı. Adım 4a'da
`backend/src/test/.../PermissionMatrixIntegrationTest.java` her satırı ADMIN, IT_STAFF ve EMPLOYEE token'ıyla çağırdı:
✖ olan rol 403 aldı, ✔ olan rol rol katmanından geçti. **Kendi** kurallarının ayrıntısı (kendi kaydı açılır, başkasınınki
403/404) modül testlerinde (`TicketIntegrationTest`, `AssignmentIntegrationTest`, `NotificationAuditIntegrationTest` ...) denenir.

## Giriş / kayıt / çıkış akışı

```mermaid
flowchart TD
    A[Uygulama açılır] --> B{Geçerli oturum var mı?}
    B -- Hayır --> C[Giriş ekranı]
    B -- Evet --> D{Parola değişimi zorunlu mu?}
    C -- E-posta ve parola doğru --> D
    C -- Hesabım yok --> E[Kayıt ekranı]
    E --> F[Başvuru Admin onayını bekler]
    F -- Onaylandı --> C
    D -- Evet --> G[Parola değiştirme ekranı]
    D -- Hayır --> H[Role göre ana sayfa]
    G --> H
```

| İşlem | API | Kurallar |
|---|---|---|
| Giriş | `POST /api/v1/auth/login` | E-posta ve parola. Hata mesajı hangisinin yanlış olduğunu söylemez. 5 hatalı denemede hesap 15 dakika kilitlenir |
| Kayıt | `POST /api/v1/auth/register` | E-posta kayıtlı ve aktif bir çalışana ait olmalı. Hesap `EMPLOYEE` rolünde ve `PENDING` açılır. Cevap her durumda aynıdır |
| Oturumdaki kullanıcı | `GET /api/v1/auth/me` | Ad, rol ve hesap durumu buradan alınır |
| Parola değiştirme | `POST /api/v1/auth/change-password` | Mevcut parola istenir. Yeni parola en az 8 karakter ve eskisinden farklı olmalı. Önceki bütün token'lar geçersiz olur; cevapta yeni token döner |
| Çıkış | `POST /api/v1/auth/logout` | Telefondaki token silinir |

**Kayıt neden her zaman aynı cevabı verir?** Farklı cevap verseydi, biri deneme yaparak kurumda hangi e-postaların kayıtlı
olduğunu öğrenebilirdi.

**Hesap durumları:** `PENDING` (onay bekliyor) → `ACTIVE` (giriş yapabilir) → `DISABLED` (kapalı). Reddedilen başvuru da `DISABLED` olur.

**Oturum gerektirmeyen uçlar:** giriş ve kayıt dışında yalnızca sağlık kontrolleri tokensız çağrılabilir (bir de Spring'in
hata cevaplarını yazan iç `/error` yolu). Sağlık uçları kullanıcı verisi döndürmez.

| Uç | Ne döner | Kim kullanır |
|---|---|---|
| `GET /api/health/live` | Yalnızca `{"status":"UP"}`. Veritabanına gitmez | Render'ın sağlık kontrolü: **GET** ile, yaklaşık **5 saniyede bir**, istemci adı `Render/1.0`. Cevap 200, ~2 ms (erişim log'unda görüldü, 2026-12-18) |
| `GET /api/health` | Veritabanı adı, sürümü ve üç tablo sayısı | Mobil uygulamanın açılıştaki uyanma kontrolü (`03`) |

`/api/health/live` için `HEAD` de tokensız açıktır. Render GET kullandığı için şart değil; zararsız olduğu için duruyor.

## Oturum yönetimi

| Konu | Karar |
|---|---|
| Yöntem | JWT. Girişte alınan token her istekte `Authorization: Bearer <token>` başlığıyla gönderilir |
| Süre | **8 saat** (`JWT_EXPIRATION=8h`, eskiden 30 dakika); yaklaşık bir iş günü |
| Süre dolunca | Backend 401 döner; uygulama token'ı siler ve açıklamayla giriş ekranına yönlendirir |
| Saklama | Telefonun güvenli deposunda (Android Keystore / iOS Keychain). Parola hiçbir zaman saklanmaz |
| Uygulama yeniden açılınca | Token varsa `GET /auth/me` ile doğrulanır; geçerliyse ana sayfa açılır |
| Parola değişince | Değişimden önce verilmiş **bütün** token'lar 401 alır (2026-12-31). Parolayı değiştiren telefon cevapla gelen yeni token'ı saklar ve oturumu sürer; diğer telefonlar giriş ekranına döner |
| İnternet yoksa | Token silinmez; hata ekranı ve "Tekrar dene" gösterilir |

**Neden yenileme anahtarı (refresh token) yok?** Yeni bir tablo, yeni uçlar ve iptal kuralları gerektirir. Bu projede 8 saatlik
oturum yeterli.

**Parola değişimi eski token'ı nasıl geçersiz kılar?** (bağımsız denetim, Bulgu 5) Token, giriş anındaki parola özetinin parmak izini taşır (`pwf`). Parmak izi, veritabanındaki
BCrypt özetinin JWT anahtarıyla alınmış HMAC-SHA256 değeridir; özetin kendisi token'a yazılmaz. Backend her istekte kullanıcıyı veritabanından okurken parmak izini de karşılaştırır.

- Veritabanına yeni kolon gerekmez. Parola SQL ile değiştirilirse de (demo parolalarının değişimi) eski token'lar geçersiz olur.
- Parmak izi olmayan token kabul edilmez: bu kural canlıya alındığında açık olan oturumlar bir kez kapanır.
- Cevap yolda kaybolursa parola değişmiş ama telefon eski token'da kalmış olur; sonraki istek 401 alır ve kullanıcı yeni parolasıyla girer.

**Bilinen sınır:** Çıkışta sunucu token'ı iptal etmez, yalnızca telefondan silinir. Riski azaltan önlem: backend kullanıcıyı
**her istekte** veritabanından okur. Admin bir hesabı kapatırsa eski token hemen geçersiz olur; rol değişikliği de hemen uygulanır.
Token'ının çalındığından şüphelenen kullanıcı parolasını değiştirerek bütün eski oturumları kapatır.

## Roller

| Rol | Kısa tanım |
|---|---|
| `ADMIN` | Sistemin yöneticisi. Hesapları ve rolleri yönetir |
| `IT_STAFF` | Cihaz, zimmet, talep ve bakım işlerini yürütür |
| `EMPLOYEE` | Yalnızca kendi cihaz, zimmet, talep ve bildirimlerini görür |

- Her kullanıcının tek rolü vardır ve rol `users.role` alanında tutulur. Rolü yalnızca `ADMIN` değiştirir.
- Son aktif `ADMIN` kapatılamaz ve rolü düşürülemez; yoksa sistemi yönetecek kimse kalmaz.

## Ekran ve işlem bazında yetki tablosu (CRUD)

✔ izinli · ✖ yasak (403) · **Kendi** = yalnızca kendisine ait kayıt

### Cihazlar

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Tüm cihazları listele | `GET /api/v1/assets` | ✔ | ✔ | ✖ | FR-13, FR-15 |
| R: Kendi cihazlarını listele | `GET /api/v1/assets/my` | ✔ | ✔ | ✔ | FR-14 |
| R: Cihaz detayı | `GET /api/v1/assets/{id}` | ✔ | ✔ | Kendi, fiyatsız | FR-16 |
| C: Cihaz ekle | `POST /api/v1/assets` | ✔ | ✔ | ✖ | FR-17 |
| U: Cihaz güncelle | `PUT /api/v1/assets/{id}` | ✔ | ✔ | ✖ | FR-18 |
| U: Durum değiştir | `PATCH /api/v1/assets/{id}/status` | ✔ | ✔ | ✖ | FR-19 |
| U: Konum değiştir | `POST /api/v1/assets/{id}/locations` | ✔ | ✖ | ✖ | FR-20 |
| R: Yaşam döngüsü | `GET /api/v1/assets/{id}/timeline` | ✔ | ✔ | ✖ | FR-21 |
| R: Kategori listesi (seçim listesi) | `GET /api/v1/asset-categories` | ✔ | ✔ | ✔ | FR-15, FR-17 |
| R: Departman listesi (seçim listesi) | `GET /api/v1/departments` | ✔ | ✔ | ✔ | FR-17, FR-18 |

### Zimmet

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Tüm zimmetler | `GET /api/v1/assignments` | ✔ | ✔ | ✖ | FR-22 |
| R: Kendi zimmetleri | `GET /api/v1/assignments/my` | ✔ | ✔ | ✔ | FR-23 |
| R: Zimmet detayı | `GET /api/v1/assignments/{id}` | ✔ | ✔ | Kendi | FR-23 |
| R: Cihazın zimmet geçmişi | `GET /api/v1/assets/{id}/assignments` | ✔ | ✔ | ✖ | FR-23 |
| R: Çalışan listesi (seçim listesi) | `GET /api/v1/employees` | ✔ | ✔ | ✖ | FR-24, FR-27 |
| C: Zimmetle | `POST /api/v1/assignments` | ✔ | ✔ | ✖ | FR-24 |
| U: Teslimi onayla | `POST /api/v1/assignments/{id}/acknowledge` | Kendi | Kendi | Kendi | FR-25 |
| U: İade al | `POST /api/v1/assignments/{id}/return` | ✔ | ✔ | ✖ | FR-26 |
| U: Devret | `POST /api/v1/assignments/{id}/transfer` | ✔ | ✔ | ✖ | FR-27 |

### Destek talepleri

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Talepleri listele | `GET /api/v1/tickets` | ✔ | ✔ | Kendi | FR-28, FR-29 |
| R: Talep detayı | `GET /api/v1/tickets/{id}` | ✔ | ✔ | Kendi | FR-31 |
| C: Talep aç | `POST /api/v1/tickets` | ✔ | ✔ | ✔ (öncelik seçemez) | FR-30 |
| C: Yorum yaz | `POST /api/v1/tickets/{id}/comments` | ✔ | ✔ | Kendi talebine | FR-32 |
| D: Yorum sil | `DELETE /api/v1/tickets/{id}/comments/{commentId}` | ✔ | Kendi yorumu | Kendi yorumu | FR-33 |
| U: Öncelik / kategori / tür | `PATCH /api/v1/tickets/{id}` | ✔ | ✔ | ✖ | FR-34 |
| U: Ata | `PATCH /api/v1/tickets/{id}/assign` | ✔ | ✔ | ✖ | FR-35 |
| U: Durum değiştir | `PATCH /api/v1/tickets/{id}/status` | ✔ | ✔ | ✖ | FR-36 |

Talep yalnızca `IT_STAFF` rolündeki aktif birine atanabilir; `ADMIN` atayabilir ama kendisine talep atanamaz. Bu yüzden atanmamış talebi
işleme almadan önce birini ataması gerekir ve "bana atanan" filtresi onda gösterilmez. Atama listesi `GET /api/v1/tickets/workload` ile alınır.

### Bakım

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Liste ve detay | `GET /api/v1/maintenance`, `/{id}` | ✔ | ✔ | ✖ | FR-37 |
| C: Bakım planla | `POST /api/v1/maintenance` | ✔ | ✔ | ✖ | FR-38 |
| U: Durum değiştir | `PATCH /api/v1/maintenance/{id}/status` | ✔ | ✔ | ✖ | FR-39 |
| U: Ayrıntı gir | `PUT /api/v1/maintenance/{id}` | ✔ | ✔ | ✖ | FR-40 |

Bakım da yalnızca `IT_STAFF` rolündeki aktif birine atanabilir; `ADMIN` atar ama kendisine atanamaz, bu yüzden "Bana atanan" süzgeci onda gösterilmez.
Bakım kaydındaki maliyeti iki rol de görür ve girer; kurumun maliyet raporu yalnızca `ADMIN`'dedir (FR-47).

### Bildirimler

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Listele, okunmamış sayısı | `GET /api/v1/notifications`, `/unread-count` | Kendi | Kendi | Kendi | FR-41, FR-42 |
| U: Okundu yap | `PATCH /api/v1/notifications/{id}/read`, `POST /read-all` | Kendi | Kendi | Kendi | FR-43 |
| D: Bildirim sil | `DELETE /api/v1/notifications/{id}` | Kendi | Kendi | Kendi | FR-44 |

### Raporlar

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Kendi özeti | `GET /api/v1/reports/me` | ✔ | ✔ | ✔ | FR-10 |
| R: Kurum özeti ve istatistikler | `GET /api/v1/reports/overview`, `/inventory`, `/tickets`, `/maintenance` | ✔ | ✔ | ✖ | FR-11, FR-46 |
| R: Maliyet | `GET /api/v1/reports/costs` | ✔ | ✖ | ✖ | FR-47 |

### Kategori, departman, denetim kaydı ve arıza

2026-12-25'te `SecurityConfig`'ten okunarak eklendi. Kategori, departman ve denetim kaydı satırları
`PermissionMatrixIntegrationTest`'e Adım 13'te eklendi; `GET /employees` ve `GET /assets/{id}/assignments` ile birlikte test 59 satırdır (2026-12-28).
Son sütun, kuralı deneyen diğer backend testlerini gösterir. Mobildeki karşılıkları: `categoryManage`, `departmentManage`, `auditView`.

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim | Backend testi |
|---|---|---|---|---|---|---|
| C / U: Kategori ekle, güncelle | `POST /api/v1/asset-categories`, `PUT /{id}` | ✔ | ✔ | ✖ | FR-56 | `InventoryIntegrationTest`, `AssetWebMvcTest` |
| C / U: Departman ekle, güncelle | `POST /api/v1/departments`, `PUT /{id}` | ✔ | ✖ | ✖ | FR-58 | `EmployeeDepartmentWebMvcTest` |
| U: Departmanı pasife al, aç | `PATCH /api/v1/departments/{id}/status` | ✔ | ✖ | ✖ | FR-59 | `EmployeeDepartmentWebMvcTest` |
| R: Denetim kaydı | `GET /api/v1/audit-logs`, `/entity-types` | ✔ | ✖ | ✖ | FR-60, FR-61 | `NotificationAuditIntegrationTest` (`/entity-types` hariç) |
| C / R / U: Arıza kaydı (yalnızca backend, mobil ekranı kapsam dışı) | `GET`, `POST /api/v1/faults`, `GET`, `PUT /{id}` | ✔ | ✔ | ✖ | FR-65, FR-66 | `MaintenanceIntegrationTest` (`EMPLOYEE` için yalnızca liste) |

Okuma uçları (`GET /asset-categories`, `GET /departments`) üç role de açıktır, çünkü seçim listesi olarak kullanılır. Yönetim
ekranlarını görme yetkisi ise yazma yetkisiyle aynıdır. Bu tablolarda silme ucu yoktur.

**Bilinen eksik:** Backend, departman, çalışan kaydı, kayıt başvurusu, parola ve kullanıcının kendi telefon değişikliğini `audit_logs`
tablosuna yazmaz (`DepartmentService`, `EmployeeService`, `AuthService`). Bu işlemler denetim kaydı ekranında görünmez.

### Kullanıcı, rol ve profil

| İşlem | API | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Kullanıcıları görüntüle | `GET /api/v1/users`, `/{id}` | ✔ | ✔ | ✖ | FR-48 |
| C: Hesap aç | `POST /api/v1/users` | ✔ | ✖ | ✖ | FR-52 |
| U: Onayla, reddet, kapat, aç | `PATCH /api/v1/users/{id}/status` | ✔ | ✖ | ✖ | FR-49, FR-51 |
| U: Rol değiştir | `PATCH /api/v1/users/{id}/role` | ✔ | ✖ | ✖ | FR-50 |
| R: Kendi profili | `GET /api/v1/auth/me` | ✔ | ✔ | ✔ | FR-53 |
| U: Kendi telefonu | `PUT /api/v1/auth/me` | ✔ | ✔ | ✔ | FR-53 |

### Genel arama, yardım ve tanıtım

| İşlem | Uç | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|---|
| R: Genel arama | `GET /assets`, `/tickets`, `/assignments`, `/maintenance` (`q` ile; önek `/api/v1`) | ✔ | ✔ | ✖ | FR-71 |
| Yardım, Hakkında | Yok (sabit metin) | ✔ | ✔ | ✔ | FR-69, FR-70 |
| Açılış, Tanıtım | Oturum gerekmez | ✔ | ✔ | ✔ | FR-67, FR-68 |

`EMPLOYEE` bu dört uçtan yalnızca `/tickets`'i (kendi talepleriyle) kullanabilir, diğerleri 403 döner; bu yüzden genel arama ona açılmaz.
Yeni `AppAction` eklenmez: arama `assetListAll` yetkisine bağlıdır.

## Mobil taraftaki kontroller

Backend'e ek olarak, kullanıcı yapamayacağı bir işlemi hiç görmez:

1. **Tek yetki dosyası:** Hangi rolün neyi yapabildiği yalnızca bir yerde tanımlanır. Ekranlarda dağınık `role == 'ADMIN'` kontrolü yazılmaz.
2. **Rota koruması:** Oturumu olmayan giriş ekranına, yetkisi olmayan ana sayfaya yönlendirilir.
3. **Menü:** Role göre oluşturulur.
4. **Düğmeler:** Yetki veya kaydın durumu uygun değilse gösterilmez.
5. **403 gelirse:** "Bu işlem için yetkiniz yok" mesajı gösterilir, uygulama kapanmaz.

## Backend tarafındaki kontroller

Asıl güvenlik buradadır. Mobil uygulama atlanıp istek elle gönderilse bile bu kontroller çalışır.

| Katman | Ne kontrol eder? | Örnek |
|---|---|---|
| 1. JWT filtresi | Token geçerli mi, parola o günden beri aynı mı, hesap açık mı? | Süresi dolmuş veya parola değişiminden önceki token → 401 |
| 2. `SecurityConfig` | Rol bu API'yi çağırabilir mi? | `EMPLOYEE`, `GET /users` → 403 |
| 3. Service | Kayıt bu kullanıcıya ait mi? | `EMPLOYEE` başkasının talebini ister → 403 |
| 4. Veritabanı | İş kuralı bozuluyor mu? | Zimmetli cihazı tekrar zimmetleme → reddedilir |

### Silme uçlarının kuralları

| Uç | Başarılı | Reddedilen durumlar |
|---|---|---|
| Yorum silme | 204 | Yorum yok → 404 · Başkasının yorumu (`ADMIN` hariç) → 403 · Talep kapalı → 409 |
| Bildirim silme | 204 | Bildirim yok veya başkasının → 404 (varlığı gizlenir) |

`ADMIN` uygunsuz bir yorumu kaldırabilsin diye herkesin yorumunu silebilir. Yazışmanın izi kaybolmasın diye yorum silme işlemi
`audit_logs` tablosuna kaydedilir. Kapalı talepte `ADMIN` de yorum silemez.

## Güvenlik kuralları

- Yayın sürümünde bütün istekler HTTPS üzerinden gider.
- Parolalar veritabanında BCrypt ile özetlenmiş olarak saklanır; düz metin parola hiçbir yerde tutulmaz.
- JWT anahtarı ve veritabanı parolası ortam değişkenindedir, repoya yazılmaz.
- Token ve parola ekrana, log'a veya URL'ye yazılmaz.
