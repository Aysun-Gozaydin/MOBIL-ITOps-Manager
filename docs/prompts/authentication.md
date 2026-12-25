# Prompt: Kimlik Doğrulama

> Yapay zekâya verilecek prompt. Dayandığı dokümanlar başta belirtilir.

**Durum:** Onaylandı · **Tarih:** 2026-12-25 · **Adım:** 6 (Auth modülü) · **Gereksinimler:** FR-01 - FR-08 ·
**İlgili isterler:** R11, R12, R13

## Dayandığı dokümanlar

| Doküman | Bu prompt için kullanılan kısım |
|---|---|
| `modules/auth.md` | Tamamı: modeller, ekranlar, 12 iş kuralı, uçlar, `redirect` tablosu, mesajlar, T01-T14 |
| `02-functional-requirements.md` | FR-01 - FR-08, NFR-01, NFR-03 - NFR-06, AC-01 - AC-04 |
| `03-technical-architecture.md` | Katmanlar, "Durum yönetimi", "Hataların ele alınması", "Oturum ve token saklama", 120 sn istisnası |
| `05-ui-ux-guidelines.md` | Rotalar, "Bileşenler" (form, düğme, SnackBar), responsive kurallar |
| `06-authentication-authorization.md` | Giriş / kayıt / çıkış akışı, oturum yönetimi |
| `api-client.md` | Hazır olan `ApiClient`, `TokenStorage`, `AppException`, `StartupProvider` |

## Prompt metni

> CLAUDE.md, docs/modules/auth.md ve yukarıdaki dokümanları oku. Yalnızca Auth modülünü yaz. Alan adlarını ve mesajları
> backend/ kodundan doğrula. Uygulamada sahte veri olmasın; sahte sınıflar yalnızca `test/` altında dursun.
> Sırayı bozma: her parça kendi testleriyle biter, `flutter analyze` ve `flutter test` temizse commit'lenir.
>
> **Parça 1: Model, repository ve API istemcisi (FR-01, FR-02, FR-05, FR-06, FR-08)**
>
> 1. `models/enums.dart`: `AccountStatus` (`PENDING`, `ACTIVE`, `DISABLED`; Türkçe `label`; bilinmeyen değer hata).
> 2. `models/user.dart`: auth.md'deki alanlarla `User`, elle yazılmış `fromJson`, `fullName`, ve yalnızca
>    `mustChangePassword` değerini değiştiren bir kopyalama metodu.
> 3. `repositories/auth_repository.dart`: `login` (token döner), `register` (backend mesajını döner), `fetchMe`,
>    `changePassword`, `logout`. E-postayı kırpar, parolaya dokunmaz. Token saklamayı bilmez. Beklenmeyen cevap biçimi
>    `AppException.server` olur.
> 4. `services/api_client.dart` değişiklikleri:
>    - `post` metoduna isteğe bağlı `receiveTimeout`. `login` ve `register` 120 sn kullanır, diğerleri 20 sn'de kalır.
>    - `/v1/auth/logout` isteğine gelen 401 oturum sonu sayılmaz.
>    - 401'de token yalnızca isteği gönderen token'la aynıysa silinir ve `onSessionExpired` çağrılır.
>    - 403 "parola değiştirmelisiniz" cevabında yeni `onPasswordChangeRequired` çağrılır; token silinmez.
>
> **Parça 2: Oturum durumu (FR-01, FR-04 - FR-08)**
>
> 5. `providers/auth_provider.dart`: `AuthStatus { unknown, signedOut, signedIn }`, `user`, `sessionMessage`.
>    - `restoreSession()`: token yoksa veya okunamıyorsa `signedOut`; `/me` 200 ise `signedIn`; 401 ise süre doldu mesajıyla
>      `signedOut`; ağ ve sunucu hatasını fırlatır, token'ı silmez.
>    - `login()`: token'ı yazar, `/me`'yi alır. `/me` başarısızsa token'ı siler ve hatayı fırlatır. Hatalı girişte süre doldu
>      mesajı görünmez.
>    - `logout()`: token'ı hemen siler, `/logout` cevabını beklemez, hatasını yutar.
>    - `changePassword()`: başarılıysa `mustChangePassword` değeri `false` olur.
>    - `ApiClient`'ın iki geri çağrısına bağlanır.
> 6. `providers/form_submit_provider.dart`: üç formun ortak gönderim durumu: `isSubmitting`, `isWaking` (5 sn geçince),
>    `error`. Gönderim sürerken ikinci gönderimi yok sayar. Ekran kapandıktan sonra gelen cevapta hata vermez. Parola tutmaz.
> 7. `StartupProvider`: sağlık kontrolü başarılı olunca `restoreSession()` çalışır; hatası aynı "Tekrar dene" ekranında
>    gösterilir. "Sunucu hazır" kartı kaldırılır.
>
> **Parça 3: Router ve ekranlar (FR-01 - FR-08, R13)**
>
> 8. `flutter pub add go_router`. `core/app_router.dart`: `/`, `/login`, `/register`, `/change-password`, `/home`. Yönlendirme
>    kararı test edilebilen saf bir fonksiyonda, auth.md'deki tabloyla birebir. Router `AuthProvider`'ı dinler. Rol kontrolü ve
>    menü ekleme (Adım 7).
> 9. `core/validators.dart`: auth.md'deki kurallar ve mesajlar. 72 sınırı karakter değil UTF-8 bayt sayar.
> 10. `screens/auth/` altında üç ekran:
>     - Alan hatası alanın altında, backend `fieldErrors` da aynı yerde. Kullanıcı alanı değiştirince backend hatası kalkar.
>     - Girişteki 401 formun içinde görünür, parola alanı temizlenir. Diğer mesajlar SnackBar'da.
>     - Gönderirken düğme kilitli ve göstergeli; 5 sn'yi geçerse uyanma mesajı.
>     - Parolada göster/gizle; doğru klavye türü ve otomatik doldurma ipuçları; klavyeden gönderme.
>     - Parola ekranının zorunlu ve isteğe bağlı kipleri; zorunlu kipte geri kapalı, "Çıkış yap" açık.
>     - Ekranlar girişten ve çıkıştan sonra elle yönlendirme yapmaz.
> 11. `screens/home/home_screen.dart`: geçici ana sayfa (ad, e-posta, rol, "Parolamı değiştir", "Çıkış yap").
>
> **Testler:** auth.md'deki T01-T14'ün hepsi. Test adında FR numarası geçer. Gerçek sunucuya istek atılmaz, ek test paketi
> eklenmez.
>
> **Kurallar:** Kod İngilizce, yorum ve ekran metni Türkçe. Boşluk ve genişlikler `AppSizes`'tan. Token, parola ve
> `Authorization` başlığı log'a, hata metnine veya ekrana yazılmaz. Doküman ile kod çelişirse dur ve sor.

## Beklenen çıktı

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/user.dart`, `lib/models/enums.dart`, `lib/repositories/auth_repository.dart`, `lib/services/api_client.dart` |
| 2 | `lib/providers/auth_provider.dart`, `lib/providers/form_submit_provider.dart`, `lib/providers/startup_provider.dart` |
| 3 | `lib/core/app_router.dart`, `lib/core/validators.dart`, `lib/screens/auth/*` (3 ekran), `lib/screens/home/home_screen.dart`, `lib/screens/startup/startup_screen.dart`, `lib/main.dart`, `pubspec.yaml` |
| Test | `test/` altında aynı klasör yapısıyla karşılıkları ve `test/fakes/` içinde sahte auth deposu |

Başarı ölçütü: `flutter analyze` 0 sorun, `flutter test` tamamı geçer. Ardından auth.md'deki E1-E5 emülatörde bulut
backend'iyle denenir; parolaları kullanıcı girer. Denenene kadar "çalışıyor" denmez.

## Sonuç ve notlar

**Tarih:** 2026-12-25 · **Commit'ler:** `e7814a9` (Parça 1), `4658365` (Parça 2), `41b53e1` (Parça 3)

- Beklenen dosyaların hepsi yazıldı. `flutter analyze`: 0 sorun. `flutter test`: tüm proje 146 test, hepsi geçti (önceden 85).
- T01-T14'ün hepsinin testi var. Ekran testleri uygulamanın tamamını sahte sunucuyla açar; açılış ve router gerçek kodla çalışır.
- **Testin yakaladığı hata:** İsteğe bağlı parola değişiminden sonra ekran kapanmıyordu. `AuthProvider`, oturumda bir şey
  değişmediği halde bildirim gönderiyordu; router da yığını yeniden kurup kapanan ekranı geri getiriyordu. Artık yalnızca
  parola zorunluluğu kalktığında bildirim gidiyor.
- Prompt'ta olmayan iki dosya eklendi: `register_provider.dart` (backend cümlesini tutar) ve `form_widgets.dart` (ortak form
  parçaları). `modules/auth.md`'ye yazıldı.

**Emülatörde, bulut backend'iyle (2026-12-25, Pixel 8, API 36).** Parolaları kullanıcı girdi.

| Senaryo | Sonuç | Deneyen |
|---|---|---|
| E1 Üç rolle giriş (Yönetici, BT Personeli, Çalışan) | Rol doğru göründü | Kullanıcı |
| E2 Hatalı parola | Mesaj formda, parola alanı boşaldı | Kullanıcı; kayıtsız e-postayla Claude |
| E3 Kayıt, sonra onaysız giriş | FR-03 cümlesi göründü; giriş aynı genel mesajla reddedildi | Kullanıcı |
| E4 Uygulama durdurulup yeniden açıldı | Oturum devam etti | Claude |
| E5 Çıkış, sonra yeniden açılış | Giriş ekranı açıldı | Kullanıcı ve Claude |
| İnternetsiz açılış (uçak modu) | Hata ve "Tekrar dene"; bağlantı gelince oturum devam etti | Claude |
| Yanlış mevcut parola | "Mevcut parola hatalı" SnackBar'ı, ekran açık kaldı | Claude |

Ekran görüntüleri: `docs/screenshots/adim6-*.png`.

**Gerçek sunucuyla denenmeyenler** (ilk altısının yalnızca otomatik testi var)

- 8 saatlik oturumun dolması (AC-04).
- Zorunlu parola değişimi (FR-04); geçici parolalı hesap yoktu.
- Parolanın başarıyla değiştirilmesi (FR-05); demo parolası bozulmasın diye yapılmadı.
- Giriş ekranında "Sunucu uyanıyor" mesajı.
- İnternetsizken çıkış.
- 800 dp genişlik.
- Onaydan sonra giriş (AC-02'nin ikinci yarısı); onay ekranı Adım 13'te. Otomatik testi de yok.

**Bilinen eksik:** Geri düğmesinin ekran okuyucu metni İngilizce ("Back"). Flutter'ın Türkçe dil desteği eklenince düzelir. **Adım 7'de
düzeltildi** (`navigation-and-roles.md`).
