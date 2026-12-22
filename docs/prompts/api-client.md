# Prompt: API İstemcisi

> Yapay zekâya verilecek prompt. Dayandığı dokümanlar başta belirtilir.

**Durum:** Onaylandı · **Tarih:** 2026-12-22 · **Adım:** 5 (Flutter temeli) · **İlgili isterler:** R07, R09, R10, R12

## Dayandığı dokümanlar

| Doküman | Bu prompt için kullanılan kısım |
|---|---|
| `03-technical-architecture.md` | "API istemcisi" (adres, zaman aşımları, token, sayfalama), "Backend'in hata biçimi", "Sunucunun uyanması" (5 sn / 120 sn), "İki sağlık ucu", "Hataların ele alınması" (tür tablosu, 401 ve 403 ayrımı), "Oturum ve token saklama" |
| `06-authentication-authorization.md` | Tokensız uçlar (`/auth/login`, `/auth/register`, `/api/health`) |
| `02-functional-requirements.md` | FR-07, NFR-01, NFR-04, NFR-06, AC-04, AC-14 |
| `project-setup.md` | Tema, `AsyncView`, `main.dart` bu prompt'tan önce hazır |
| Backend kaynak kodu | `ErrorResponse` alanları, `HealthResponse` alanları, `SecurityConfig` 401/403 mesajları |

## Prompt metni

> CLAUDE.md, docs/03, docs/06, project-setup.md ve bu dosyayı oku. Backend'in `ErrorResponse`, `HealthResponse` ve
> `SecurityConfig` sınıflarındaki alan adlarını ve mesajları kaynak koddan doğrula; tahmin etme.
>
> 1. **Ayar (`core/app_config.dart`):** API adresi `String.fromEnvironment('API_BASE_URL')` ile okunur, kodda sabit adres
>    yazılmaz. Adresler repodaki `config/cloud.json` (`https://mobil-itops-manager.onrender.com`) ve `config/local.json`
>    (`http://10.0.2.2:8080`) dosyalarında durur; çalıştırma `flutter run --dart-define-from-file=config/cloud.json`. Adres
>    boşsa veya release sürümünde `https://` değilse `isConfigured = false` (NFR-06). Bu dosyalarda gizli bilgi olmaz.
> 2. **Hata sınıfı (`core/app_exception.dart`):** `enum AppErrorType { network, validation, unauthorized, sessionExpired,
>    mustChangePassword, forbidden, notFound, conflict, server }`; `AppException(type, message, {fieldErrors, statusCode})`.
>    Bütün Türkçe hata metinleri bu dosyada, tek yerde. Çeviri kuralı docs/03'teki tabloyla birebir:
>    - bağlantı hatası ve zaman aşımı → `network`, sabit mesaj
>    - 400 → `validation`, backend `message` ve `fieldErrors`
>    - 401 ve istek `/auth/login` → `unauthorized`, backend `message`; diğer 401 → `sessionExpired`, sabit mesaj
>    - 403 ve mesaj "Devam etmeden önce parolanızı değiştirmelisiniz" → `mustChangePassword`; diğer 403 → `forbidden`,
>      sabit mesaj
>    - 404 → `notFound`, sabit mesaj; 409 → `conflict`, backend `message`
>    - 5xx, gövdesi okunamayan cevap ve diğer her şey → `server`, sabit mesaj (teknik ayrıntı yok, NFR-04)
> 3. **Token deposu (`services/token_storage.dart`):** soyut `TokenStorage` (`read`, `write`, `delete`) ve
>    `flutter_secure_storage` kullanan `SecureTokenStorage` (anahtar `access_token`). Testte kullanılacak bellek içi sürüm
>    `test/` altında. Parola hiçbir yerde saklanmaz.
> 4. **API istemcisi (`services/api_client.dart`):** tek `Dio`; `baseUrl` = adres + `/api`; bağlanma 10 sn, cevap 20 sn.
>    - Interceptor her isteğe `Authorization: Bearer <token>` ekler; `/v1/auth/login`, `/v1/auth/register` ve `/health`
>      isteklerine eklemez.
>    - Login dışındaki bir istekte 401 gelirse token silinir ve kurucuya verilen `onSessionExpired` çağrılır
>      (`AuthProvider` Adım 6'da bağlanacak).
>    - `get`, `post`, `put`, `patch`, `delete` metotları çözülmüş JSON döner, her hatayı `AppException`'a çevirip fırlatır;
>      çağıran hiçbir zaman `DioException` görmez. İstek başına cevap süresi verilebilir (`receiveTimeout`).
>    - Token, parola ve `Authorization` başlığı log'a yazılmaz; log interceptor'ı ekleme.
> 5. **Sağlık kontrolü:** `models/health_info.dart` (`fromJson`, backend `HealthResponse` alanları);
>    `repositories/health_repository.dart`: `GET /health`, cevap süresi **120 sn**.
> 6. **Geçici açılış ekranı:** `providers/startup_provider.dart` + `screens/startup/startup_screen.dart`.
>    - Durumlar: `notConfigured`, `checking`, `waking`, `ready`, `error`.
>    - Açılışta sağlık kontrolü başlar. **5 sn** içinde cevap gelmezse `waking`: "Sunucu uyanıyor, bu bir dakika kadar
>      sürebilir" + ilerleme göstergesi + geçen saniye. 120 sn'de cevap yoksa `network` hatası ve "Tekrar dene".
>    - `ready`: "Sunucu hazır", veritabanı adı, sürümü ve üç sayı; "Giriş ekranı Adım 6'da eklenecek" notu.
>    - `notConfigured`: adresin nasıl verileceğini anlatan kısa Türkçe mesaj.
>    - 5 sn ve 120 sn kurucudan değiştirilebilir (test için); varsayılanlar docs/03'teki değerler.
>    - Ekran `AsyncView` ile aynı görünümü kullanır, 360 ve 800 dp'de taşmaz.
> 7. **Testler:** Dio'ya sahte `HttpClientAdapter` verilerek (ek paket yok):
>    - `app_exception_test.dart`: tablodaki her durum için doğru tür ve mesaj
>    - `api_client_test.dart`: token ekleniyor; login/register/health'e eklenmiyor; login dışı 401'de token siliniyor ve
>      `onSessionExpired` çağrılıyor; login 401'inde ikisi de olmuyor
>    - `health_info_test.dart`: gerçek backend cevabı örneğiyle `fromJson`
>    - `startup_provider_test.dart`: kısa sürelerle `checking → waking → ready`, zaman aşımında `error`, adres yoksa
>      `notConfigured`
>    - `startup_screen_test.dart`: `waking` durumunda uyanma mesajı görünüyor
> 8. Kurallar project-setup.md ile aynı. Küçük commit'ler: hata sınıfı + ayar, token deposu + API istemcisi, sağlık kontrolü
>    + açılış ekranı ayrı ayrı. Gerçek sunucuya istek atan otomatik test yazma.

## Beklenen çıktı

| Dosya | İçerik |
|---|---|
| `config/cloud.json`, `config/local.json` | API adresleri (gizli değil) |
| `lib/core/app_config.dart` | Adres okuma ve doğrulama |
| `lib/core/app_exception.dart` | Hata türleri ve Türkçe mesajlar |
| `lib/services/token_storage.dart` | Güvenli token deposu |
| `lib/services/api_client.dart` | Dio, interceptor, hata çevirme |
| `lib/models/health_info.dart`, `lib/repositories/health_repository.dart` | Sağlık kontrolü |
| `lib/providers/startup_provider.dart`, `lib/screens/startup/startup_screen.dart` | Geçici açılış ekranı (5 sn / 120 sn kuralı) |
| `test/...` | Yukarıdaki beş test dosyası ve bellek içi token deposu |

Başarı ölçütü: `flutter analyze` 0 sorun, `flutter test` tamamı geçer. Uygulamanın emülatörde gerçek sunucuya bağlandığı,
emülatör kurulunca ayrıca denenir; o zamana kadar "çalışıyor" denmez.

## Sonuç ve notlar

_Kod yazıldıktan sonra doldurulacak._
