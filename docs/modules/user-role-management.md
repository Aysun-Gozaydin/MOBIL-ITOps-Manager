# Modül: Kullanıcı ve Rol Yönetimi

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 13 · **Gereksinimler:** FR-48 - FR-52, FR-02 (onay kısmı), FR-69 · **İsterler:** R03, R05, R06, R07, R08, R09, R13, R14, R15, R16, R17, R28

Aynı adımın diğer iki kısmı: `administration.md` (kategori, departman, denetim kaydı) ve `search.md` (genel arama).

Alanlar ve kurallar `backend/` kodundan okundu (`UserController`, `UserService`, `LastAdminGuard`, `UserResponse`, `EmployeeController`, `EmployeeService`, `AuthService`,
`PasswordPolicy`, `SecurityConfig`, `GlobalExceptionHandler`, `database/05_triggers.sql`). Sayılar 2026-12-28'de canlı sunucudan yalnızca okunarak alındı.

## Amaç ve kapsam

Yönetici başvuruları onaylar, rolleri verir, hesap açar ve kapatır. BT personeli kullanıcıları yalnızca görür.

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-48 | Kullanıcı listesi: arama, durum ve rol süzgeci; BT personeline salt okunur | Z |
| FR-49 | Başvuruyu onaylama ve reddetme | Z |
| FR-50 | Rol değiştirme | Z |
| FR-51 | Hesabı kapatma ve yeniden açma; son yöneticinin korunması | Z |
| FR-52 | Kayıtlı çalışana geçici parolayla hesap açma | Z |
| FR-69 | Yardım soruları | F |

**İlerleyen isterler** (adımın tamamı, üç doküman birlikte)

| İster | Bu adımın katkısı | Adımdan sonra |
|---|---|---|
| R03 | Kullanıcı, kategori ve departmanda oluşturma, okuma, güncelleme; silme talep yorumu ve bildirimde vardı | ✅ |
| R05, R28 | 8 yeni ekran (18, 19, 23 - 27, 34): toplam 32; duyurudaki "kullanıcı yönetimi" türü | ✅ |
| R06 | "Diğer" ve genel arama bütün modülleri bağlar; `ComingSoonScreen` kalkar | ✅ |
| R07 | Kalan ekranların dört durumu | ✅ |
| R14, R17 | Kalan modüllerin işlemleri ve rol atama ekranı | ✅ |
| R20 | Bütün modül dokümanları 11 başlıkla dolar | ✅ |
| R15 | Yetki testi 46 satırdan 59 satıra çıkar | 🔶 Mobilden denenmesi Adım 14 |
| R02, R08, R09, R13, R27 | Kalan tablolar, ekranlar, rotalar ve bütünlük kuralları | 🔶 Son kontrol Adım 14 |

R16 zaten ✅'dir. ✅ yalnızca emülatör denemesi geçince yazılır. R01, R10, R12, R18, R19, R21 - R24 ve R29 - R33 Adım 14'te kapanır.

**Bu adımda yapılmayacaklar**

- **Ad, unvan, birim düzenleme ve çalışan ekleme.** Backend'de uçları vardır (`PUT /users/{id}`, `/employees`) ama FR karşılığı yoktur (karar 2026-12-28).
- Kullanıcı silme: ucu yoktur, veritabanı da reddeder. Hesap kapatılır.
- Parola sıfırlama ve kilit açma: ucu yoktur (kısıt 3).

## Veri modelleri

Zorunlu alan eksikse hata olur, varsayılan uydurulmaz. (`?` = boş olabilir)

| Model | Alanlar |
|---|---|
| `User` (`models/user.dart`, genişler) | Var olanlar + `approvedAt`?, `approvedById`? |
| `EmployeeOption` (`models/employee.dart`, genişler) | Var olanlar + `active`, `departmentId` |
| `AccountState` (yeni, `core/user_rules.dart`) | Backend'in üç durumundan ekranın dört durumu |

| Ekrandaki durum | Koşul | Ton | İkon |
|---|---|---|---|
| Onay bekliyor | `PENDING` | Turuncu | `hourglass_top` |
| Aktif | `ACTIVE` | Yeşil | `check_circle` |
| Kapalı | `DISABLED` ve `approvedAt` dolu | Gri | `lock` |
| Reddedildi | `DISABLED` ve `approvedAt` boş | Kırmızı | `do_not_disturb_on` |

Backend'de "reddedildi" durumu yoktur. Hiç onaylanmamış kapalı hesap, reddedilmiş başvurudur (`UserService.changeStatus` açıklaması).

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `users` | Okuma, ekleme; rol ve durum güncelleme |
| `employees`, `departments` | Ad, e-posta, birim, çalışanın aktifliği; yalnızca okunur |
| `audit_logs` | Backend hesap açma, rol ve durum değişikliğini yazar |

## Ekranlar ve davranışları

### 18. Kullanıcılar (`/users`)

| Konu | Davranış |
|---|---|
| Kaynak | `GET /users`: sayfasız, tek seferde hepsi (canlıda 60), soyadı sırasıyla |
| Arama | "Ad, e-posta veya unvan"; telefonda, `foldForSearch` ile (Türkçe harf farkı yok) |
| Süzgeç | Durum (dört durum) ve rol; telefonda uygulanır |
| Adres | `?filter=pending` onay bekleyenlerle açar |
| Üst yazı | "{n} kullanıcı" |
| Sıra | Onay bekleyenler en üstte, sonra backend sırası |
| Ekleme | `ModuleFab` "Hesap aç", yalnızca `userCreate` |

**Satır** (`AppListRow`): `InitialsAvatar`; ad soyad; "Muhasebe Asistanı · Çalışan" (unvan yoksa yalnızca rol); durum etiketi (`StatusChip.account`). Kendi satırında
adın yanında "(siz)".

| Durum | Görünüm |
|---|---|
| Loading | `SkeletonList` |
| Error | Çizim, mesaj, "Tekrar dene" |
| Empty | Onay bekleyen: "Onay bekleyen başvuru yok". Diğer: "Bu ölçütlere uyan kullanıcı yok" ve "Filtreleri temizle" |

### 19. Kullanıcı detayı (`/users/:id`)

`GradientHeader` (ad, unvan, durum etiketi) ve bölümler. Önce `GET /users/{id}`, sonra `GET /employees/{employeeId}` istenir (çalışan numarası ilk
cevaptadır). İkincisi gelmezse birim "Alınamadı" yazar, sayfa açılır.

| Bölüm | İçerik |
|---|---|
| Hesap | Rol, durum, kayıt tarihi, onay tarihi, son giriş ("Henüz giriş yapmadı"); `mustChangePassword` ise "Geçici parolasını henüz değiştirmedi" |
| Kişi | E-posta, telefon, birim; çalışan kaydı pasifse "Çalışan kaydı pasif" |

**İşlem çubuğu** (yalnızca `ADMIN`; `IT_STAFF` çubuğu hiç görmez)

| Durum | Birincil | İkincil |
|---|---|---|
| Onay bekliyor | Onayla | Reddet |
| Aktif | Rolü değiştir | Hesabı kapat |
| Kapalı, Reddedildi | Hesabı aç | yok |
| Kendi hesabı | Çubuk yok | "Kendi rolünüzü ve hesabınızı değiştiremezsiniz" yazar |
| Çalışan kaydı pasif, hesap kapalı | Çubuk yok | "Çalışan kaydı pasif olduğu için hesap açılamaz" yazar |
| Çalışan kaydı pasif, hesap aktif | Rolü değiştir | Hesabı kapat (veritabanı hesabı kendisi kapattığı için normalde oluşmaz) |

**Onaylar** (`showConfirmDialog`)

| İşlem | Metin |
|---|---|
| Onayla | "Başvuru onaylansın mı?" "{ad}, {e-posta} adresiyle Çalışan olarak giriş yapabilecek. Hesap yeniden "Onay bekliyor" durumuna dönmez." |
| Reddet | "Başvuru reddedilsin mi?" "{ad} giriş yapamaz ve yeniden başvuramaz. Hesabı sonra buradan açabilirsiniz." |
| Rolü değiştir | Panelden rol seçilir (`showAppSheet`, her rolün kısa tanımı). Sonra "{ad}, {eski rol} yerine {yeni rol} olsun mu?" "Yeni yetkiler hemen geçerli olur." Yeni rol Yönetici ise: "Yönetici bütün hesapları ve kayıtları değiştirebilir." |
| Hesabı kapat | "Hesap kapatılsın mı?" "{ad} hemen çıkarılır ve giriş yapamaz. Zimmetindeki cihazlar üzerinde kalır." |
| Hesabı aç | "Hesap açılsın mı?" "{ad} yeniden giriş yapabilecek." |

`IT_STAFF` rolünden çıkarmada ve `IT_STAFF` hesabını kapatmada ek satır: "Üzerindeki açık talepler ve bakımlar kendiliğinden devredilmez; başka birine atayın."

Sonuç mesajları: "Başvuru onaylandı", "Başvuru reddedildi", "Rol değiştirildi", "Hesap kapatıldı", "Hesap açıldı".

### 19. Hesap aç (`/users/new`)

| Alan | Kural |
|---|---|
| Çalışan | Zorunlu; panelden aranır. Aktif olup hesabı olmayanlar: `GET /employees?active=true` listesinden `GET /users` içindekiler çıkarılır |
| Rol | Zorunlu; başlangıçta seçili değildir |
| Geçici parola | Zorunlu; en az 8 karakter, en fazla 72 bayt; göster / gizle düğmesi |

Altında: "Bu parolayı kişiye siz iletin. İlk girişte değiştirmesi istenir." Kayıttan sonra yeni kullanıcının detayı açılır. Aday yoksa panelde "Hesabı olmayan aktif
çalışan yok" yazar. Canlıda 2026-12-31'den beri hesabı olmayan iki çalışan vardır (`elcin.tuna` ve `ceren.aktas@itops.local`; kayıt akışı için, README). `/users/new`, `/users/:id` ile birlikte 19 numaralı ekrandır; ayrı ekran sayılmaz.

### Diğer ekranlardaki bağlantılar

| Yer | Değişiklik |
|---|---|
| "Diğer" | "Kullanıcılar" listeyi açar; `ADMIN`'de yanında onay bekleyen sayısı. Sayı alınamazsa gösterilmez, sayfa bozulmaz |
| Yardım | Bölüm "Diğer modüllerle ilişkiler" |

### Yerleşim

360 dp'de tek sütun; 800 dp'de detayın bölümleri iki sütun, liste ve form en fazla 720 dp. Yatayda ve %130 yazıda taşma olmaz.

## İş kuralları

1. **Durum geçişleri:** Onay bekliyor → Aktif veya Reddedildi · Aktif → Kapalı · Kapalı, Reddedildi → Aktif. "Onay bekliyor"a dönülmez.
2. **Onay geri alınamaz.** Onaylanan hesap kapatılabilir ama yeniden "Onay bekliyor" olmaz.
3. **Kendi hesabı kilitlidir.** Backend, başka aktif yönetici varsa kişinin kendi rolünü düşürmesine ve hesabını kapatmasına izin verir. Mobil bunu hiç sunmaz: yanlış bir
   dokunuş kişiyi uygulamadan çıkarır ve geri dönüşü başkasına bağlıdır (karar 2026-12-28).
4. **Son aktif yönetici korunur** (backend, 409). Canlıda tek yönetici vardır. Kural 3 ile bu hata mobilde yalnızca iki yönetici aynı anda işlem yaparsa görülür.
5. **Çalışan kaydı pasifse hesap açılamaz** (409). Canlıdaki beş kapalı hesabın hepsi böyledir; düğme yerine nedeni yazar.
6. **Hesabı kapatmak çalışanı pasife almaz.** Zimmetler, talepler ve bakımlar olduğu gibi kalır.
7. **Rol yalnızca aktif hesapta değiştirilir.** Backend diğer durumlarda da kabul eder; mobil önce onay ister, böylece kime yetki verildiği bellidir.
8. Değişiklik hemen geçerlidir: backend kullanıcıyı her istekte veritabanından okur. Kapatılan hesabın sonraki isteği 401 alır.
9. Reddedilen kişi yeniden başvuramaz; hesabı zaten vardır ve `register` sessizce geçer. Yönetici "Hesabı aç" ile kabul eder.
10. Geçici parola yalnızca formda durur; kaydedilince silinir, taslağa ve günlüğe yazılmaz.
11. `UserRepository.changes` listeyi, açık detayı ve "Diğer"deki sayıyı yeniler.

**Bilinen kısıtlar**

| No | Kısıt | Mobildeki karşılığı |
|---|---|---|
| 1 | Liste sayfasız ve aramasız gelir | Arama ve süzgeç telefonda yapılır |
| 2 | Cevapta birim ve çalışanın aktifliği yok | Detayda çalışan kaydı ayrıca okunur |
| 3 | Parola sıfırlama ve kilit açma ucu yok | Kilit 15 dakikada kalkar; parolasını unutan için çözüm yoktur, Yardım'da yazar |
| 4 | Rolü düşen veya hesabı kapanan BT personelinin açık işleri üzerinde kalır | Onayda uyarı |
| 5 | Başvurunun kendisi denetim kaydına yazılmaz | `administration.md`, bilinen eksik |
| 6 | Başka aktif yönetici varsa kişi kendi rolünü düşürebilir ve hesabını kapatabilir | Kendi hesabında düğme yok (iş kuralı 3) |
| 7 | Onay geri alınamaz; "reddedildi" durumu yoktur | Onay metninde yazar; hiç onaylanmamış kapalı hesap "Reddedildi" görünür |
| 8 | Reddedilen kişi yeniden başvuramaz, `register` bunu ona söylemez | Yönetici "Hesabı aç" ile kabul eder (iş kuralı 9) |
| 9 | Ad, unvan ve birim uygulamadan düzenlenemez (kapsam dışı) | Yalnızca görünür |

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/users` | yok | 200, liste | 401, 403 |
| `GET /api/v1/users/{id}` | yok | 200 | 401, 403, 404 |
| `POST /api/v1/users` | `employeeId`, `role`, `temporaryPassword` | 201 | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/users/{id}/role` | `role` | 200 | 400, 401, 403, 404, 409 |
| `PATCH /api/v1/users/{id}/status` | `status`: `ACTIVE` veya `DISABLED` | 200 | 400, 401, 403, 404, 409 |
| `GET /api/v1/employees?active=true`, `/employees/{id}` | yok | 200 | 401, 403, 404 |

Aynı role veya duruma geçme isteği 200 döner ve kayıt yazmaz. Kullanılmayan: `PUT /users/{id}`, `/employees` yazma uçları.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Liste, detay | `userView` | ✔ | ✔ | ✖ 403 |
| **C** Hesap aç | `userCreate` | ✔ | ✖ 403 | ✖ 403 |
| **U** Onayla, reddet, kapat, aç | `userChangeStatus` | ✔ | ✖ 403 | ✖ 403 |
| **U** Rol değiştir | `userChangeRole` | ✔ | ✖ 403 | ✖ 403 |
| **D** Silme | yok | ✖ | ✖ | ✖ |

Dört işlem `permissions.dart`'ta hazırdır; `actionForPath`'e `/users/new` ve `/users/:id` eklenir. Beş kullanıcı ucu `PermissionMatrixIntegrationTest`'te zaten deneniyor.

**Adımın backend testi (R15).** Aşağıdaki 13 satır aynı teste eklenir; başka backend dosyası değişmez. Y = izinli, N = 403, K = rol katmanından geçer.

| Uç | `ADMIN` | `IT_STAFF` | `EMPLOYEE` | Gereksinim |
|---|---|---|---|---|
| `GET /asset-categories` | Y | Y | Y | FR-55 |
| `POST /asset-categories` | Y | Y | N | FR-56 |
| `PUT /asset-categories/{x}` | Y | Y | N | FR-56 |
| `GET /departments` | Y | Y | Y | FR-57 |
| `GET /departments/{x}` | Y | Y | Y | FR-57 |
| `POST /departments` | Y | N | N | FR-58 |
| `PUT /departments/{x}` | Y | N | N | FR-58 |
| `PATCH /departments/{x}/status` | Y | N | N | FR-59 |
| `GET /audit-logs` | Y | N | N | FR-60 |
| `GET /audit-logs/entity-types` | Y | N | N | FR-60 |
| `GET /assets/{x}/assignments` | Y | Y | N | FR-23 (`assignments.md`'de söz verildi) |
| `GET /employees` | Y | Y | N | FR-24, FR-52 |
| `GET /employees/{x}` | Y | Y | K | FR-48, FR-53 |

## Hata yönetimi ve validasyon

| Alan | Mesaj |
|---|---|
| Çalışan, rol | "Çalışan zorunludur" · "Rol zorunludur" |
| Geçici parola | `Validators.newPassword` mesajları |

| Kod | Ne zaman? | Davranış |
|---|---|---|
| 400, parola | Kurala uymuyor | Backend mesajı formun üstünde |
| 403 | Yöneticinin rolü bu sırada düşürülmüş | "Bu işlem için yetkiniz yok"; oturum bilgisi yenilenir |
| 404 | Kullanıcı yok | Mesaj ve "Geri dön" |
| 409, son yönetici | İş kuralı 4 | "Sistemde en az bir aktif yönetici kalmalı" (backend mesajında ham "ADMIN" geçer) |
| 409, hesap var | Aynı anda başkası açmış | "Bu çalışanın zaten bir kullanıcı hesabı var"; aday listesi yenilenir |
| 409, çalışan pasif | Aynı anda pasife alınmış | Backend mesajı; detay yenilenir |
| 401 | Oturum bitti | Giriş ekranı |
| Ağ, 5xx | | Listede hata görünümü; işlemde SnackBar, kayıt yeniden okunur; formda yazılanlar kalır |

## Diğer modüllerle ilişkiler

- **Auth (Adım 6):** onaylanan kişi giriş yapabilir (AC-02'nin ikinci yarısı); geçici parola FR-04'ü tetikler.
- **Zimmet, talep, bakım:** iş kuralı 6 ve kısıt 4. `assignments.md`'deki "aktif zimmeti olan çalışan pasife alınamaz" cümlesi çalışan kaydı içindir, hesap için değil.
- **Denetim kaydı:** rol ve durum değişikliği orada görünür (AC-19).
- **Yardım (FR-69), `ADMIN`:** "Başvuruyu yanlışlıkla reddettim, ne yapmalıyım?", "Kapalı hesabı neden açamıyorum?", "Kendi rolümü neden değiştiremiyorum?",
  "Parolasını unutan birine nasıl yardım ederim?"

## Test senaryoları

Numaralar üç dokümanda ortaktır: K1 - K6 burada, K7 - K12 `administration.md`'de, K13 - K16 `search.md`'de.

**Kabul kriterleri**

| No | Kriter | Gereksinim |
|---|---|---|
| K1 | Liste, arama ve süzgeç; onay bekleyenler üstte; durumlar renk olmadan da ayırt edilir; `IT_STAFF` hiçbir işlem düğmesi görmez | FR-48, NFR-10 |
| K2 | Onay `ACTIVE`, ret `DISABLED` gönderir; onaylanan kişi giriş yapar (AC-02) | FR-49 |
| K3 | Rol değişir ve denetim kaydında eski ve yeni rol görünür (AC-19) | FR-50, FR-61 |
| K4 | Hesap kapanır ve açılır; kendi hesabında, son yöneticide ve pasif çalışanda işlem yapılamaz, nedeni yazar | FR-51 |
| K5 | Yalnızca hesabı olmayan aktif çalışana hesap açılır; parola kuralları uygulanır | FR-52, NFR-03 |
| K6 | "Diğer"de sayı yalnızca `ADMIN`'de; yetkisiz adres ana sayfaya yönlenir; dört ekran durumu; 360, 800 dp, yatay ve %130 yazıda taşma yok (üç doküman) | R13, R14, NFR-01, NFR-05, NFR-10 |

**Otomatik testler**

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| B01 | Backend | Yetki testinin 13 yeni satırı | R15 |
| T01 | Birim | Model: boş ve dolu onay alanları; dört ekran durumu | K1 |
| T02 | Birim | Repository: altı isteğin yolu, metodu, gövdesi | K2 - K5 |
| T03 | Birim | Durum × rol × kendi hesabı × pasif çalışan → izin verilen işlem tablosu; beklenenler elle yazılır | K4 |
| T04 | Birim | Adımın bütün rotaları ve menüsü üç rolle | K6 |
| T05 | Ekran | Liste: dört durum, arama ("sahin" → Şahin), süzgeçler, sıra, "(siz)" | K1 |
| T06 | Ekran | Detay: bölümler, çalışan isteği hatası, `IT_STAFF`'ta çubuk yok | K1, K4 |
| T07 | Ekran | İşlemler: metinler, "Vazgeç" istek göndermez, BT personeli uyarısı, üç 409, ağ hatası | K2 - K4 |
| T08 | Ekran | Hesap aç: aday süzme, boş aday listesi, parola kuralları, sunucu hatası, parolanın silinmesi | K5 |
| T09 | Ekran | "Diğer": sayı, sayının hatası, değişince yenilenmesi | K6 |
| T19 | Ekran | Adımın bütün ekranları 360, 640 × 360, 800 dp ve %130 yazıda | K6 |
| G17 | Golden | Kullanıcı listesi ve detayı; telefon ve tablet, açık ve koyu | K1, K6 |

**Emülatörde, bulut backend'iyle** (E0 - E9 üç dokümanın tamamıdır)

| No | Senaryo | Kriter |
|---|---|---|
| E0 | Başlangıç (API, yalnızca okuma): kullanıcıların rol ve durum listesi, kategori, departman ve denetim sayısı | |
| E1 | `IT_STAFF`: kullanıcı listesi ve detayı salt okunur; menüde Kategoriler var, Departmanlar ve Denetim kaydı yok | K1, K6 |
| E2 | `ADMIN`: "Diğer"de 2 bekleyen; Fatma Şahin onaylanır, sayı 1 olur; Fatma giriş yapar | K2, K6 |
| E3 | Fatma: Çalışan → BT Personeli → Çalışan | K3 |
| E4 | Fatma: hesap kapatılır, girişi reddedilir, hesap yeniden açılır; yöneticinin kendi detayında işlem yok; pasif çalışanın hesabında neden yazar | K4 |
| E5, E6, E7 | Kategori, departman, denetim kaydı: `administration.md` | K7 - K12 |
| E8 | Genel arama: `search.md` | K13 - K16 |
| E9 | `EMPLOYEE`: yönetim ve arama yok; internetsiz liste; koyu tema, 800 dp, yatay; **bitiş kontrolü** | K6 |

**Kalıcı değişiklikler (adımın tamamı).** Kullanıcı, kategori ve departman silinemez.

| Kayıt | Son durum | Denetim satırı |
|---|---|---|
| Fatma Şahin (#110) | **Aktif, Çalışan.** Onay geri alınamaz | 5 (onay, iki rol, kapatma, açma) |
| 1 kategori (#21), "MOB-TEST Kategori" (şimdi "Tablet") | Kalıcı. Pasife alma da yoktur | 2 (ekleme, güncelleme) |
| 1 departman (#26), "MOB-TEST Departman" (şimdi "Kalite Güvence") | Pasif; seçim listelerinde çıkmaz | 0 (backend yazmaz) |

- Girişler de denetim kaydına satır ekler (başarılı ve reddedilen).
- **Başka kullanıcıya dokunulmaz.** Diğer 59 hesabın rolü ve durumu E0 ile birebir aynı kalır. Burak Arslan (#9) "Onay bekliyor" kalır. Demo hesaplarının rolü değiştirilmez.
- İkinci bir kategori veya departman ya da başka hesapta değişiklik görülürse deneme durur ve sorulur.

**Sonuç (2026-12-28):** denendi; senaryo sonuçları ve sapmalar `prompts/modules/administration/README.md` bölüm 10'da.

**Gerçek ortamda denenemeyecekler** (yalnızca testli): reddetme (denemeye açık tek başvuru onaylanacak), hesap açma (kalan iki hesapsız çalışan kayıt akışı için ayrıldı), son yönetici hatası,
gerçek telefon.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `core/user_rules.dart` | Dört ekran durumu ve izin verilen işlemler; saf fonksiyon |
| `repositories/user_repository.dart` | Beş uç, `changes` |
| `providers/user_list_provider.dart`, `user_detail_provider.dart` | Liste ve süzgeç; detay ve işlemler |
| `screens/users/` | Liste, detay, hesap açma ve `widgets/` |
| `widgets/status_chip.dart` | `StatusChip.account` |

- Form gönderimi `FormSubmitProvider` ile yapılır. Yeni ikon ve paket eklenmez.
- Oturumdaki kullanıcı `AuthProvider`'dan okunur; ekranda `role == ...` yazılmaz.
