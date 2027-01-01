# Prompt: Ekran 31 · Tanıtım

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/intro`, `IntroScreen`; üç sayfa |
| Roller | Girişsiz; Yardım ve Ayarlar'dan üç rol |
| Gereksinimler | FR-68 · AC-26 · NFR-10 - NFR-12 |
| Dokümanlar | [`docs/modules/design-system.md`](../../modules/design-system.md) |
| Dosyalar | `lib/screens/intro/intro_screen.dart`, `lib/screens/intro/intro_pages.dart`, `lib/widgets/app_illustration.dart`, `lib/widgets/illustration_painter.dart` |
| Commit'ler | `fac64f3`, `63c7b47` |
| Günlük | Kayıt 12 |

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

<!-- ortak: docs/modules/design-system.md#31. Tanıtım -->
### 31. Tanıtım (`/intro`)

Oturum yoksa ve `intro_seen` yazılmamışsa girişten önce açılır. Yana kaydırılan üç sayfa, sayfa noktaları, "Atla" ve "İleri";
son sayfada "Başla".

| Sayfa | Başlık | Metin |
|---|---|---|
| 1 | Cihazlarınız elinizin altında | Üzerinize kayıtlı cihazları görün, etiketini okutup ayrıntısına ulaşın. |
| 2 | Sorun mu var? Talep açın | Destek talebi oluşturun, durumunu ve yanıtları buradan izleyin. |
| 3 | Rolünüze göre çalışır | Çalışan, BT personeli ve yönetici yalnızca kendi işine ait bölümleri görür. |

- "Atla" ve "Başla" `intro_seen` değerini yazar ve giriş ekranını açar. Bir daha kendiliğinden gösterilmez.
- Yardım'daki "Tanıtımı yeniden göster" ile oturum açıkken de açılır; o zaman bitince Yardım'a döner.
- Android geri tuşu ikinci ve üçüncü sayfada önceki sayfaya döner.
<!-- /ortak -->

## 1. Rol ve bağlam

Uygulamanın ne işe yaradığını girişten önce anlatır. Çizimler kodla yapılır, resim dosyası yoktur.

### Akış

- **Önce:** açılış, `SettingsProvider`.
- **Üretir:** `/intro`.
- **Sonra:** giriş ekranı; Yardım veya Ayarlar'dan açıldıysa oraya dönüş.

## 2. Amaç

İlk kez açan kişi üç cümlede uygulamayı anlasın ve istemezse hemen geçsin.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/design-system.md` | "31. Tanıtım" |

### Veri

- Yalnızca telefondaki `intro_seen` yazılır.

### API

- İstek atmaz.

## 4. Kısıtlar

- Bir kez gösterilir; yazılamazsa kullanıcıyı engellemez.
- Yapılmayan özellik anlatılmaz.

### Roller ve yetkiler

- Rol gerekmez. Üçüncü sayfa rollerin farkını anlatır.

### Güvenlik

- Kişisel bilgi istenmez ve gösterilmez.

## 5. Adımlar ve onay noktaları

1. Üç sayfa ve sayfa noktaları.
2. "Atla", "İleri", "Başla".
3. Android geri tuşu.
4. Yeniden gösterme yolu.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "31. Tanıtım" bölümündedir. Yükleme, hata ve boş durumu yoktur.
- İçerik en fazla 560 dp genişliktedir; sayfa değişince konumu ekran okuyucuya duyurulur.

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `IntroScreen` | Üç sayfalık tanıtım (FR-68). İlk açılışta girişten önce bir kez, sonra Yardım'dan açılır. |
| `IntroPage` | Tanıtımın bir sayfası. Metinler arayüz metnidir; örnek kayıt veya sayı içermez (R09). Üyeler: `IntroPage({title, body, illustration, module})`, `title`, `body`, `illustration`, `module`. |
| `introPages` | Yardımcı fonksiyon |
| `AppIllustration` | İnce çizgili çizimler; hepsi kodla çizilir, dışarıdan görsel kullanılmaz (K21). Bilgi taşımaz, ekran okuyucu atlar. Üyeler: `AppIllustration({kind, icon, module, isError, size})`, `kind`, `module`, `isError`, `size`. <br>`icon`: Yalnızca `IllustrationKind.empty` çiziminde kullanılır. <br>`fillOf(colors)`: Şekillerin içi: nötr, düşük doygunluklu yüzey tonu. |
| `IllustrationKind` (enum) | Boş, hata ve tanıtım görünümlerinin çizimleri. Üyeler: `noResults`, `offline`, `error`, `waking`, `introAssets`, `introTickets`, `introRoles`. <br>`empty`: Ortasında ekranın kendi ikonu olan boş kart. |
| `IllustrationPainter` | Şekiller 144 birimlik alanda tanımlıdır ve verilen alana ölçeklenir. Üyeler: `IllustrationPainter({kind, line, accent, fill})`, `kind`, `line`, `accent`, `fill`. |

**Ayrıntı adları.** Çizimler `CustomPainter` iledir (`paint`, `shouldRepaint`). Alttaki noktalar geçerli sayfayı (`current`) uzun ve yuvarlak köşeli (`radius`) gösterir.

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/intro/intro_screen_test.dart` | 8 | ilk açılışta üç sayfa, sonunda giriş; ikinci açılışta yok · açık temada durum çubuğu simgeleri koyu (emülatörde bulundu) · "Atla" girişi açar ve bir daha gösterilmez · yana kaydırılır; geri tuşu önceki sayfaya döner · okunamazsa giriş açılır; yazılamazsa da akış sürer · Yardım'dan açılınca Yardım'a döner (…) · animasyonlar kapalıyken sayfa anında değişir (AC-27) · T16 … dp, %130 yazı: taşma yok |

- Golden: `tanitim-*.png`. Emülatör: ilk kurulumda görüldü.

## 8. Öz denetim listesi

- [ ] İkinci açılışta yeniden çıkıyor mu? (Beklenen: hayır)
- [ ] Ayarlar'dan açılınca oraya dönüyor mu?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Tercih okunamaz | Görülmüş sayılır, giriş engellenmez |

## 10. Sonuç ve sapmalar

- Emülatörde bulutla üç rolle denendi (Adım 8.5).
- Adım 11'de Ayarlar'dan da açılır oldu.
