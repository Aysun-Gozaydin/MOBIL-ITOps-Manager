# Prompt: Sürekli Entegrasyon (GitHub Actions)

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Her push'ta mobil ve backend testlerinin GitHub'da çalışması |
| Gereksinimler | R23, R24 · ölçütler C1 - C7 |
| Dokümanlar | [`docs/03`](../../03-technical-architecture.md) "Sürekli entegrasyon" |
| Dosyalar | `.github/workflows/ci.yml`, `README.md`, `dart_test.yaml` |
| Commit'ler | `136bcf4` (doküman, prompt), `10c975c` (iş akışı), `d1cf497`, `2a16dc6` |
| Günlük | [Kayıt 13](../PROMPT_JOURNAL.md) öncesi; [`PROMPT_LOG.md`](../PROMPT_LOG.md) satır 22 |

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

Kıdemli bir DevOps ve Flutter geliştiricisi olarak çalışıyorsun. Adım 8.5 bitti. Mobilde 498 test var, 24'ü yalnızca macOS'ta
denetlenen golden testidir. Backend'de 228 test var ve gerçek PostgreSQL ister. Repo herkese açıktır, CI henüz yoktur; testler yalnızca
geliştiricinin Mac'inde çalışıyor.

### Akış

- **Önce hazır olmalı:** yerelde geçen mobil ve backend testleri, `database/01` - `05`.
- **Bu prompt üretir:** her push'ta iki işin sonucu ve README rozeti.
- **Sonraki adım:** talepler (Adım 9); bundan sonra her parça CI yeşil görülünce biter.
- **İlişki:** Render yalnızca CI yeşilse ve `backend/` değişmişse yayına alır.

## 2. Amaç

Her push ve pull request'te kodun temiz bir makinede otomatik denetlenmesi ve sonucun README'de görünmesi.

- **FR:** yok (kullanıcıya görünen bir özellik değil)
- **AC:** yok; ölçütler bölüm 7'deki C1 - C7
- **R:** R23, R24

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/03-technical-architecture.md` | "Sürekli entegrasyon" |
| `docs/modules/design-system.md` | Golden testlerinin GitHub'da neden atlandığı |
| `dart_test.yaml`, `pubspec.yaml`, `pubspec.lock` | `golden` etiketi, Dart sürümü, kilitli paketler |
| `backend/pom.xml`, `application.properties`, `application-test.properties` | Java sürümü, `DB_PASSWORD`, `JWT_SECRET`, test veritabanının adresi |
| `README.md` "Backend kurulumu" | Şema dosyalarının sırası |
| Kullanılan action'ların GitHub sayfası | Güncel sürüm ve commit kimliği |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

Backend işi, o çalışma boyunca yaşayan boş bir PostgreSQL 18 konteyneri kullanır: `itops_mobile_test`. Şema `database/01_schema.sql` - `05_triggers.sql` sırasıyla yüklenir; örnek veri yüklenmez, her test kendi kaydını kurar. Buluttaki veriye ulaşmaz.

### API

Canlı sunucuya istek atılmaz. Mobil testler sahte HTTP cevabı, backend testleri aynı süreçteki uygulamayı kullanır. Sonuç `gh run watch` ile izlenir; paket deposu 429 verirse `gh run rerun <no> --failed`.

## 4. Kısıtlar

- `backend/`, `database/` ve `lib/` değişmez. Test silinmez, atlanmaz, beklentisi gevşetilmez; tek istisna golden etiketidir.
- GitHub secret'ı tanımlanmaz. Neon, Render, demo hesabı bilgisi ve gerçek parola dosyada geçmez.
- Klasöre göre süzme (`paths`) kullanılmaz; her push'ta iki iş de çalışır.
- APK üretimi, yayınlama ve emülatör testi bu işte yapılmaz (Adım 14b).
- Yerelde geçip CI'da kalan test, atlanarak değil nedeni bulunarak düzeltilir. Düzeltme `backend/` veya `lib/` değişikliği
  gerektirirse **DUR** ve sor.

### Roller ve yetkiler

- İş akışının yetkisi en azdır: `permissions: contents: read`.
- Uygulamanın rol tablosu burada da denetlenir: mobilde `permissions_test.dart`, backend'de `PermissionMatrixIntegrationTest` her push'ta çalışır.

### Güvenlik

- GitHub secret'ı yoktur. Veritabanı parolası yalnızca geçici konteynere özgü, gizli olmayan bir metindir.
- `JWT_SECRET` her çalışmada `openssl rand` ile üretilir ve günlükte `::add-mask::` ile gizlenir.
- Hazır action'lar commit kimliğiyle sabitlenir; `persist-credentials: false`.

## 5. Adımlar ve onay noktaları

1. **DUR 1:** `docs/03` bölümünü ve bu prompt'u göster, onay bekle.
2. **Parça 1: İş akışı (R23):** `.github/workflows/ci.yml`; mobil ve backend işi, paralel. Dosyayı push'tan önce yerelde denetle.
3. **Parça 2: İlk çalışma:** push'la, `gh run watch` ile izle. Kırmızıysa günlüğü oku, nedenini yaz, düzelt.
4. **Parça 3: Rozet ve kanıt (R24):** README rozeti, `docs/07` R23 kanıtı, bu dosyanın 10. bölümü, `PROMPT_LOG.md`.
5. **DUR 2:** Özeti göster. Adım 9'un talepler bölümüne geçme.

### Ekran ve davranış

Uygulamada ekranı yoktur. README'deki rozet `main` dalının sonucunu gösterir. Aynı dala yeni push gelince süren çalışma iptal edilir; bu yüzden CI bitmeden yeni push yapılmaz. Bir adım kalırsa iş kırmızı olur ve sonraki adımlar çalışmaz.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `.github/workflows/ci.yml` |
| 3 | `README.md`, `docs/03-technical-architecture.md`, `docs/07-requirements-checklist.md`, `docs/prompts/base/ci.md`, `docs/prompts/PROMPT_LOG.md` |

Sohbette gösterilecekler: iki işin sonucu ve süresi, çalışan test sayıları, çalışmanın bağlantısı, varsa düzeltilen hatalar.

### Kod

| İş | Adımlar |
|---|---|
| `mobile` (Ubuntu 24.04, Flutter 3.47.5) | `flutter pub get --enforce-lockfile` → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test --exclude-tags golden` |
| `backend` (Ubuntu 24.04, Java 25, PostgreSQL 18) | `psql` ile beş şema dosyası → `mvn -B -ntp test` |

Golden ve piksel kontrastı testleri atlanır: yazılar Linux'ta farklı çizilir. Prompt dosyalarının ortak bölümlerini denetleyen adım (`tool/sync_prompts.py --check`) 1 Ocak 2027'de mobil işe eklendi.

## 7. Kabul kriterleri ve test planı

| No | Kriter | Nasıl denenir? |
|---|---|---|
| C1 | İki iş de yeşil ve aynı anda başlıyor | GitHub'daki çalışma |
| C2 | Mobil işinde 474, backend işinde 228 test çalışıyor; atlanan başka test yok | İş günlüğündeki sayılar |
| C3 | Biçimi bozuk dosya veya kalan test işi kırmızı yapıyor | Aynı komutlar yerelde bozuk bir dosyayla çalıştırılır, hata kodu görülür |
| C4 | Yalnızca doküman değişen push'ta da iki iş çalışıyor | Parça 3'ün commit'i |
| C5 | Dosyada gerçek parola, adres veya `secrets.` yok | Arama |
| C6 | Rozet `main` dalını gösteriyor ve yeşil | README'nin GitHub'daki hali |
| C7 | İkinci çalışma önbellekten yararlanıyor | İki çalışmanın süresi |

Emülatör denemesi yoktur: uygulama kodu değişmez.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt yazılır.

- [ ] İki iş de yeşil mi?
- [ ] Rozet README'de doğru dalı gösteriyor mu?
- [ ] Workflow dosyasında gerçek bir parola veya adres var mı? (Olmamalı)
- [ ] Çalışan test sayıları yereldekilerle aynı mı?
- [ ] `git diff` içinde `backend/`, `database/`, `lib/` veya `test/` var mı? (Olmamalı)
- [ ] Doküman ile workflow aynı mı?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| GitHub makinesi UTC'dedir, bu Mac +03'tedir | Saat ve tarih testleri yalnızca CI'da kalır | Mobil testler yerelde UTC ile denendi (474 geçti); backend'de çıkarsa nedeni bulunur |
| Linux'ta Türkçe sıralama Mac'ten farklı olabilir | Sıralama sınayan backend testi kalır | Konteynerin dil ayarı incelenir; test gevşetilmez |
| Konteyner hazır olmadan şema yüklenir | İş rastgele kırmızı olur | Sağlık kontrolü (`pg_isready`) |
| Üçüncü taraf action'ın kodu değişir | Güvenlik açığı | Commit kimliğiyle sabitleme, yalnızca okuma yetkisi |
| CI kırmızıyken Render deploy eder | Bozuk backend canlıya çıkar | Testler push'tan önce yerelde de çalıştırılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-26. `10c975c` (iş akışı) ve sonraki commit (rozet, kanıtlar).
- **Test sonucu:** iki iş de yeşil; mobil 474, backend 228 test, atlanan başka test yok.
  [İlk çalışma](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/runs/51957589554) ·
  [ikinci çalışma](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/runs/51958516111)
- **Kriterler:** C1 - C7 sağlandı. C3 yerelde bozuk bir dosya ve kalan bir testle denendi, ikisi de hata kodu verdi. C4 yalnızca doküman
  değişen push'ta görüldü. C7: mobil iş 3 dk 35 sn'den 2 dk 7 sn'ye, backend işi 2 dk 14 sn'den 2 dk 4 sn'ye indi.
- **Sapmalar:** Render'ın CI'ı bekleyen deploy ayarı kullanıcının isteğiyle araştırıldı ve README'ye eklendi.
- **Bulunan sorun:** ilk denemede backend işi testlere başlamadan kaldı; Maven Central, GitHub makinesinin isteklerini sınırladı
  (HTTP 429). Aynı kod yeniden çalıştırılınca geçti. Beklenen saat ve Türkçe sıralama sorunları çıkmadı.
- **Öz denetim cevapları:**
  - İki iş de yeşil mi? Evet.
  - Rozet doğru dalı gösteriyor mu? Evet, `main`; görüntüsünde "passing" yazıyor.
  - Workflow'da gerçek parola veya adres var mı? Hayır; `secrets.`, Neon ve Render araması 0 sonuç verdi.
  - Test sayıları yereldekilerle aynı mı? Evet (498 eksi 24 golden; 228).
  - `backend/`, `database/`, `lib/` veya `test/` değişti mi? Hayır.
  - Doküman ile workflow aynı mı? Evet.
- **Denenmeyenler:** pull request ile tetikleme (yalnızca push denendi); Render'da deploy'un CI'ı beklemesi (ayarı kullanıcı açacak).
- **Güncellenen dokümanlar:** `README.md`, `03`, `07`, `CLAUDE.md`, `PROMPT_LOG.md`.
