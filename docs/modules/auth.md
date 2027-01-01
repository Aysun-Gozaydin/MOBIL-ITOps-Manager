# Modül: Giriş, Kayıt ve Oturum

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-25 · **Adım:** 6 · **Gereksinimler:** FR-01 - FR-08 · **İsterler:** R11, R12, R13

API alanları, kurallar ve mesajlar `backend/` kaynak kodundan okundu (`AuthController`, `AuthService`, `PasswordPolicy`,
`SecurityConfig`, `GlobalExceptionHandler`, `dto/`).

**Görünüm notu (2026-12-26):** bu dosyadaki iş kuralları geçerlidir; renk, yükleme göstergesi ve bileşen görünümü
Adım 8.5'te `design-system.md`'ye göre değişir.

## Amaç ve kapsam

Kullanıcının kim olduğunu doğrulamak, oturumunu telefonda güvenli tutmak ve oturumu olmayanı korumalı ekranlardan uzak tutmak.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı |
|---|---|
| FR-01 | Giriş ekranı |
| FR-02, FR-03 | Kayıt ekranı ve başvuru sonrası bilgi mesajı |
| FR-04, FR-05 | Parola değiştirme ekranı: zorunlu ve isteğe bağlı kip |
| FR-06 | Açılışta saklı token'ın `/auth/me` ile doğrulanması |
| FR-07 | Oturum bitince mesajla girişe dönüş |
| FR-08 | Çıkış |

**Bu adımda yapılmayacaklar**

- Rol bazlı menü ve gerçek ana sayfa: Adım 7. O zamana kadar `/home`'da **geçici bir ana sayfa** durur: ad, e-posta, rol,
  "Parolamı değiştir" ve "Çıkış yap". 21 ekrandan sayılmaz.
- Profil (telefon güncelleme) ve Ayarlar: Adım 11. Çıkış düğmesi o zaman Ayarlar'a taşınır.
- Başvuru onaylama: Adım 13, `user-role-management.md`.
- "Parolamı unuttum": gereksinimlerde yok, backend'de ucu yok.

## Veri modelleri

**`User`** (`models/user.dart`), `GET /auth/me` cevabından (`UserResponse`):

| Dart alanı | JSON alanı | Tip | Not |
|---|---|---|---|
| `id` | `userId` | `int` | |
| `employeeId` | `employeeId` | `int` | "Kendi kaydı" kontrollerinde kullanılacak |
| `email` | `email` | `String` | |
| `firstName`, `lastName` | aynı | `String` | `fullName` bunlardan üretilir |
| `phone`, `jobTitle` | aynı | `String?` | Veritabanında boş olabilir |
| `role` | `role` | `UserRole` | `enums.dart` içinde hazır; bilinmeyen değer hatadır |
| `accountStatus` | `accountStatus` | `AccountStatus` | Yeni enum: `PENDING`, `ACTIVE`, `DISABLED` |
| `mustChangePassword` | `mustChangePassword` | `bool` | FR-04 |
| `lastLoginAt` | `lastLoginAt` | `DateTime?` | |

Cevaptaki `approvedById`, `approvedAt` ve `createdAt` bu modülde kullanılmaz; kullanıcı ekranları okur (Adım 13, `user-role-management.md`).

**Giriş cevabı** (`LoginResponse`): `accessToken`, `tokenType`, `expiresInSeconds`, `role`, `mustChangePassword`. Yalnızca
`accessToken` kullanılır. Rol ve parola zorunluluğu tek kaynaktan, `/auth/me`'den okunur.

**`AuthStatus`** (oturumun durumu, `AuthProvider` içinde): `unknown` (açılış kontrolü bitmedi), `signedOut`, `signedIn`.

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `users` | Parola özeti, rol, hesap durumu, hatalı deneme sayısı, kilit bitişi, son giriş |
| `employees` | Giriş adı olan e-posta, ad, telefon, unvan, çalışanın aktifliği |
| `audit_logs` | Backend başarılı ve başarısız girişleri yazar. Mobil bu tabloyu okumaz |

Alanlar: `04-database-design.md`. Mobil veritabanına doğrudan bağlanmaz.

## Ekranlar ve davranışları

### Açılış kontrolü (`/`)

Adım 8.5'te kendi tasarımıyla 30 numaralı ekran oldu (`design-system.md`); kontrolün sırası değişmedi.

1. `GET /api/health` ile sunucu beklenir. 5 sn'de cevap yoksa "Sunucu uyanıyor..." görünür, sınır 120 sn (Adım 5'te yazıldı).
2. Token yoksa giriş ekranı açılır.
3. Token varsa `GET /auth/me` çağrılır:
   - 200 → ana sayfa, parola değişimi zorunluysa parola ekranı
   - 401 → token silinir, süre doldu mesajıyla giriş ekranı
   - Ağ veya sunucu hatası → hata ekranı ve "Tekrar dene"; **token silinmez**

Adım 5'teki "Sunucu hazır" bilgi kartı kaldırılır; kontrol bitince doğrudan yönlendirilir.

### 1. Giriş (`/login`)

- Alanlar: e-posta, parola (göster/gizle). Düğme: "Giriş yap". Bağlantı: "Hesabım yok, kayıt ol".
- Oturum süresi dolduğu için gelindiyse üstte bilgi kutusu: "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın."
- Hatalı girişte backend'in mesajı formun içinde görünür: "E-posta veya parola hatalı ya da hesap kullanıma açık değil".
  E-posta alanı korunur, parola alanı temizlenir.

### 2. Kayıt (`/register`)

- Alanlar: e-posta, parola, parola tekrarı. Düğme: "Başvuru yap".
- Üstte kısa açıklama: başvuru için kurumda kayıtlı e-posta gerekir, hesap yönetici onayından sonra açılır.
- Başarılıysa form yerine backend'in cümlesi gösterilir: "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş
  yapabilirsiniz." ve "Giriş ekranına dön" düğmesi.

### 3. Parola değiştirme (`/change-password`)

- Alanlar: mevcut parola, yeni parola, yeni parola tekrarı. Düğme: "Parolayı değiştir".

| | Zorunlu kip (FR-04) | İsteğe bağlı kip (FR-05) |
|---|---|---|
| Ne zaman? | `mustChangePassword = true` | Kullanıcı kendisi açar |
| Geri | Yok, başka ekrana geçilemez | Önceki ekrana döner |
| Çıkış | "Çıkış yap" düğmesi var (kullanıcı ekranda sıkışmasın) | Yok |
| Başarıdan sonra | Ana sayfa | Önceki ekran ve "Parolanız değiştirildi" SnackBar'ı |

### Ekran durumları

| Durum | Bu modüldeki karşılığı |
|---|---|
| Loading | Açılışta gösterge; formda düğme kilitli ve içinde küçük gösterge |
| Error | Açılışta hata ekranı ve "Tekrar dene"; formda alan altı veya form mesajı |
| Empty | **Bu modülde yok:** liste ekranı bulunmuyor. İlk kez Adım 8'deki cihaz listesinde görülecek |

Bütün ekranlar 360 ve 800 dp'de taşmadan çalışır, form genişliği en fazla 560 dp'dir (NFR-05).

## İş kuralları

**Backend'in uyguladıkları**

1. E-posta kırpılıp küçük harfe çevrilerek aranır; `AHMET@...` ile de giriş yapılır.
2. 5 hatalı denemede hesap 15 dakika kilitlenir. Kilitliyken doğru parola da reddedilir ve **açık oturumlar da 401 alır**.
3. Bilinmeyen e-posta, yanlış parola, kilitli, onay bekleyen ve kapalı hesap aynı 401 mesajını alır; neden belli edilmez.
4. Kayıt yalnızca aktif, henüz hesabı olmayan bir çalışan için hesap açar (`EMPLOYEE`, `PENDING`). Diğer durumlarda hiçbir şey
   yazılmaz ama aynı 202 cevabı döner.
5. Parola en az 8 karakter, en fazla 72 bayttır (Türkçe harfler 2 bayt sayılır) ve yalnızca boşluk olamaz.
6. Yeni parola mevcut paroladan farklı olmalıdır.
7. Parola değişince önceki bütün token'lar geçersiz olur (2026-12-31, denetim Bulgu 5). Cevap yeni bir token taşır; mobil onu saklar, yeniden giriş
   gerekmez. Bu sırada çıkış yapıldıysa gelen token saklanmaz; saklanamazsa giriş ekranına dönülür. Ayrıntı: `06` "Oturum yönetimi".

**Mobilin uyguladıkları**

8. Giriş iki istektir: `/auth/login` → token saklanır → `/auth/me`. İkincisi başarısızsa token silinir ve giriş ekranında hata
   gösterilir; yarım oturum kalmaz.
9. Çıkış internet yokken de çalışır: token hemen silinir, `/auth/logout` cevabı beklenmez. Bu isteğe gelen 401 "süre doldu"
   mesajı üretmez.
10. Eski bir istekten geç gelen 401 yeni oturumu kapatmaz: token yalnızca isteği gönderen token'la aynıysa silinir.
11. Güvenli depodaki token okunamıyorsa (örnek: bozulmuş anahtar) silinir ve giriş ekranı açılır; uygulama çökmez.
12. Parola saklanmaz ve log'a yazılmaz. Form kapanınca alanlar bellekten atılır.

**Uyuyan sunucu:** Kullanıcı giriş ekranında uzun süre beklerse Render uyuyabilir ve 20 sn'lik sınır yetmez. Bu yüzden giriş ve
kayıt isteklerinde sınır **120 sn**'dir; 5 sn'yi geçerse düğmenin altında "Sunucu uyanıyor, bu bir dakika kadar sürebilir" yazar.

## API uç noktaları

| Uç | Token | İstek gövdesi | Başarılı cevap | Hatalar |
|---|---|---|---|---|
| `POST /api/v1/auth/login` | Hayır | `email`, `password` | 200 `LoginResponse` | 400, 401 |
| `POST /api/v1/auth/register` | Hayır | `email`, `password` | 202 `{ "message": "..." }` | 400 |
| `GET /api/v1/auth/me` | Evet | yok | 200 `UserResponse` | 401 |
| `POST /api/v1/auth/change-password` | Evet | `currentPassword`, `newPassword` | 200 `LoginResponse` (yeni token) | 400, 401 |
| `POST /api/v1/auth/logout` | Evet | yok | 204, gövde yok | 401 |
| `GET /api/health` | Hayır | yok | 200 `HealthResponse` | ağ hatası |

Parola tekrarı yalnızca mobilde kontrol edilir, backend'e gönderilmez. `PUT /api/v1/auth/me` (telefon) Adım 11'de kullanılacak.

## Yetkilendirme

Giriş ve kayıt herkese açıktır, diğerleri oturum ister. Bu modülde rol farkı yoktur; üç rol de aynı ekranları kullanır.
Parola değişimi zorunluyken backend yalnızca `/me`, `/change-password` ve `/logout` uçlarına izin verir, diğerleri 403 döner.

`go_router` bu adımda eklenir. Tek `redirect` fonksiyonu sırayla bakar (R13):

| Oturum | İstenen adres | Sonuç |
|---|---|---|
| `unknown` | `/` dışındaki her yer | `/` |
| `signedOut` | `/login` ve `/register` dışında | `/login` |
| `signedIn`, parola zorunlu | `/change-password` dışında | `/change-password` |
| `signedIn` | `/`, `/login`, `/register` | `/home` |

`can()` ile rol kontrolü bu fonksiyona Adım 7'de eklenir.

## Hata yönetimi ve validasyon

**Göndermeden önce mobilde kontrol edilenler** (hata alanın altında, NFR-03)

| Alan | Kural | Mesaj |
|---|---|---|
| E-posta | Boş olamaz | "E-posta zorunludur" |
| E-posta (kayıt) | Biçim | "Geçerli bir e-posta girin" |
| Parola (giriş), mevcut parola | Boş olamaz | "Parola zorunludur" / "Mevcut parola zorunludur" |
| Yeni parola (kayıt ve değiştirme) | En az 8 karakter | "Parola en az 8 karakter olmalıdır" |
| | En fazla 72 bayt | "Parola çok uzun" |
| | Yalnızca boşluk olamaz | "Parola yalnızca boşluktan oluşamaz" |
| Yeni parola (değiştirme) | Eskisinden farklı | "Yeni parola mevcut parolayla aynı olamaz" |
| Parola tekrarı | Aynı olmalı | "Parolalar eşleşmiyor" |

Giriş ekranında uzunluk kontrolü yapılmaz; doğru olup olmadığına backend karar verir. E-postanın başındaki ve sonundaki boşluk
atılır, parolaya dokunulmaz.

**Backend'den gelenler**

| Durum | Gösterim |
|---|---|
| 400, `fieldErrors` dolu | İlgili alanın altında |
| 400, yalnızca `message` (örnek: "Mevcut parola hatalı") | SnackBar |
| 401, giriş | Formun içinde backend mesajı |
| 401, diğer | Oturum kapanır, giriş ekranında süre doldu mesajı |
| Ağ hatası, 5xx | Formda SnackBar, girilenler korunur; açılışta "Tekrar dene" |

## Diğer modüllerle ilişkiler

- **Bütün modüller** `AuthProvider.user` üzerinden rolü ve kullanıcıyı okur; token'ı `ApiClient` kendisi ekler.
- **Dashboard ve menü (Adım 7):** geçici ana sayfanın yerini alır, `redirect`'e rol kontrolü ekler.
- **Profil ve Ayarlar (Adım 11):** parola değiştirme ekranını Profil açar, çıkış düğmesi Ayarlar'dadır (`profile-settings.md`).
- **Kullanıcı yönetimi (Adım 13):** başvuruyu onaylar; geçici parolayla açılan hesap FR-04'ü tetikler.

## Test senaryoları

**Otomatik testler** (sahte repository veya sahte HTTP adaptörü; yalnızca `test/` altında)

| No | Senaryo | Beklenen | Gereksinim |
|---|---|---|---|
| T01 | `User.fromJson`: tam, boş alanlı, bilinmeyen rollü | Doğru model / hata | FR-06 |
| T02 | Repository istekleri | Doğru yol, metot ve gövde | FR-01, 02, 05, 08 |
| T03 | Başarılı giriş | Token saklanır, `signedIn` | FR-01 |
| T04 | Hatalı giriş | Token saklanmaz, backend mesajı, oturum bitti mesajı yok | FR-01 |
| T05 | Giriş başarılı, `/me` hatalı | Token silinir, `signedOut` | FR-01 |
| T06 | Açılış: token yok / 200 / 401 / ağ hatası / okunamayan depo | Açılış kontrolündeki davranış | FR-06, FR-07 |
| T07 | Oturum varken 401 | Token silinir, giriş ekranında mesaj | FR-07 |
| T08 | Eski token'dan geç gelen 401 | Yeni oturum açık kalır | FR-07 |
| T09 | Çıkış: normal ve internetsiz | Token silinir, `signedOut`, süre doldu mesajı yok | FR-08 |
| T10 | `redirect` tablosunun her satırı | Doğru adres | FR-04, R13 |
| T11 | Üç formun kuralları, kilitli düğme, çift dokunma | Mesaj alan altında, tek istek | FR-01, 02, 05 |
| T12 | Kayıt sonrası | FR-03 cümlesi görünür | FR-03 |
| T13 | Parola ekranının iki kipi | Yukarıdaki tablo | FR-04, FR-05 |
| T14 | Üç ekran 360 ve 800 dp'de | Taşma yok | NFR-05 |

**Emülatörde, bulut backend'iyle** (parolaları kullanıcı girer)

| No | Senaryo | Kabul kriteri |
|---|---|---|
| E1 | Üç demo rolüyle giriş; ad ve rol doğru görünür | AC-05'in giriş kısmı |
| E2 | Hatalı parola, hesap başına en fazla 1-2 kez (5'te kilitlenir) | AC-01 |
| E3 | Kayıt, sonra onaysız giriş denemesi | AC-02'nin ilk yarısı |
| E4 | Uygulamayı kapatıp açma | AC-03 |
| E5 | Çıkış yapıp uygulamayı yeniden açma | FR-08 |

**Bu adımda gerçek ortamda denenemeyebilecekler**

- **Token süresinin dolması (AC-04):** 8 saat beklemek gerekir; otomatik testle (T07) denenir.
- **Onaydan sonra giriş (AC-02'nin ikinci yarısı):** Adım 13'te emülatörde bulutla denendi (2026-12-28, `user-role-management.md`, E2).
- **Zorunlu parola değişimi:** geçici parolalı hesap gerekir; hesap yoksa yalnızca otomatik testle denenir.

E3 bulut veritabanında kalıcı bir `PENDING` hesap açar; hesaplar silinemez. Örnek veride hesabı olmayan tek çalışan
`fatma.sahin@itops.local` bu deneme için uygundur.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/user.dart`, `models/enums.dart` | `User`, `AccountStatus` |
| `repositories/auth_repository.dart` | Beş auth ucu. Token saklamayı bilmez |
| `providers/auth_provider.dart` | Oturumun tek sahibi: kullanıcı, `AuthStatus`, token yazma ve silme |
| `providers/form_submit_provider.dart` | Üç formun ortak gönderim durumu: kilitli düğme, uyanma mesajı, hata |
| `providers/register_provider.dart` | Kayıt gönderimi ve sonrasında gösterilecek backend cümlesi |
| `core/app_router.dart` | Rotalar ve `redirect` |
| `widgets/form_widgets.dart` | Ortak form gövdesi, mesaj kutusu, gönder düğmesi (sonraki modüller de kullanacak) |
| `core/validators.dart` | Form kuralları (saf fonksiyonlar) |
| `screens/auth/` | `login_screen.dart`, `register_screen.dart`, `change_password_screen.dart` |
| `screens/home/home_screen.dart` | Geçici ana sayfa (Adım 7'de gerçek ana sayfayla değiştirildi; parola ve çıkış "Diğer" sayfasına taşındı, `dashboard.md`) |

- Token'ı `AuthProvider` yazar; silme `AuthProvider` ve 401 durumunda `ApiClient` tarafından yapılır. Ekranlar token'a dokunmaz.
- Ekranlar giriş veya çıkıştan sonra elle yönlendirme yapmaz; oturum durumu değişince `redirect` çalışır.
- Parola yalnızca `TextEditingController` içinde durur; provider alanında tutulmaz, hata metnine eklenmez.
