# Prompt: Ekran 32 · Yardım

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | `/help`, `HelpScreen`; role göre sık sorulan sorular |
| Roller | Üç rol; sorular role göre |
| Gereksinimler | FR-69 · NFR-05, NFR-10 · R14 |
| Dokümanlar | [`docs/modules/design-system.md`](../../modules/design-system.md) |
| Dosyalar | `lib/screens/help/help_screen.dart`, `lib/screens/help/help_topics.dart` |
| Commit'ler | `fac64f3`, `34338bc`, `426cc3b`, `a9d1a46`, `239598c`, `2d7dc26`, `d2bb99c`, `49a9145`, `852d694` |
| Günlük | Kayıt 12; sonraki sorular Kayıt 13 - 17 |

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

<!-- ortak: docs/modules/design-system.md#32. Yardım -->
### 32. Yardım (`/help`)

"Diğer" menüsünden açılır. Üstte arama kutusu (yalnızca bu listede arar), altında açılıp kapanan sorular. Kullanıcı yalnızca rolüne
ait soruları görür. Sonuç yoksa: "Bu konuda bir soru yok" ve "Aramayı temizle".

**Adım 8.5'te yazılacak sorular** (yalnızca çalışan özellikler):

| Soru | Yanıtın dayanağı | Roller |
|---|---|---|
| Hesabım neden kilitlendi? | 5 hatalı denemeden sonra hesap 15 dakika kilitlenir (`auth.md`) | Hepsi |
| Neden yeniden giriş yapmam istendi? | Oturum 8 saat sürer | Hepsi |
| Parolamı nasıl değiştiririm? | "Diğer" → Profil → "Parolamı değiştir" (Adım 11'de taşındı) | Hepsi |
| Uygulama neden geç açılıyor? | Sunucu bir süre kullanılmayınca uyur, ilk açılış bir dakikayı bulabilir | Hepsi |
| Etiket okunmuyor, ne yapmalıyım? | Kodu elle yazma seçeneği (FR-62) | Hepsi |
| Bir cihaz listemde neden yok? | Yalnızca üzerinize zimmetli cihazlar görünür (FR-14) | Ç |
| Cihazın durumunu neden değiştiremiyorum? | Zimmetli, bakımda ve emekli cihazda kapalıdır (FR-19) | A, B |
| Cihazın konumunu kim değiştirir? | Yalnızca yönetici (FR-20) | A, B |

**Adım 9'da eklenenler:** Talebimin durumunu nereden izlerim? (hepsi) · Çözülen veya kapatılan talep yeniden açılır mı? (hepsi) · Talep açarken
önceliği neden seçemiyorum? (Ç) · Talebi neden kendime atayamıyorum? (A).

**Adım 11'de eklenenler:** Koyu temayı nasıl açarım? (hepsi) · Adım, unvanım veya birimim yanlış, nasıl düzeltilir? (hepsi) · Bildirimdeki cihaz
neden açılmıyor? (Ç) · Sildiğim hatırlatma neden yeniden geldi? (A, B).

**Adım 13'te eklenenler:** Başvuruyu yanlışlıkla reddettim, ne yapmalıyım? · Kapalı hesabı neden açamıyorum? · Kendi rolümü neden
değiştiremiyorum? · Parolasını unutan birine nasıl yardım ederim? · Departmanı neden pasife alamıyorum? · Denetim kaydında hangi işlemler görünmez?
(A) · Kategorinin türünü neden değiştiremiyorum? (A, B).

Sonraki her modül kendi sorularını, özelliği çalışır hale geldiğinde ekler (en az iki soru). Yapılmamış özellik için soru yazılmaz.
<!-- /ortak -->

## 1. Rol ve bağlam

Sorular çalışan özelliklerden yazılır. Her modül bitince kendi sorularını ekler.

### Akış

- **Önce:** modüllerin iş kuralları, `permissions.dart`.
- **Üretir:** `/help`.
- **Sonra:** "Tanıtımı yeniden göster" `/intro`'yu açar.

## 2. Amaç

Kullanıcı "neden yapamıyorum?" sorusunun cevabını uygulamadan çıkmadan bulsun.

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/modules/design-system.md` | "32. Yardım" |

### Veri

- Metinler kodda sabittir; arayüz metnidir, örnek veri değildir.

### API

- İstek atmaz; internetsiz açılır.

## 4. Kısıtlar

- Yapılmamış özellik için soru yazılmaz.
- Cevap backend kuralıyla aynı olmalıdır (5 deneme, 15 dakika, 8 saat).

### Roller ve yetkiler

- Herkes açar; `EMPLOYEE` yönetim sorularını görmez, `IT_STAFF` yalnızca yöneticiye ait olanları görmez.

### Güvenlik

- Parola sıfırlama yolu anlatılırken hesap bilgisi verilmez; yöneticiye yönlendirilir.

## 5. Adımlar ve onay noktaları

1. Soru listesi (`help_topics.dart`), rolü ve metni.
2. Açılıp kapanan satırlar.
3. Türkçe harf farkı gözetmeyen arama.
4. Sonuçsuz arama görünümü.

Doküman ile backend kaynağı çelişirse veya davranış dokümanda yoksa **DUR** ve sor.

### Ekran ve davranış

- Ekranın tamamı yukarıdaki "32. Yardım" bölümündedir. Yükleme ve hata durumu yoktur; boş durumu sonuçsuz aramadır.
- Erişilebilirlik: satır açık veya kapalı olduğunu söyler.

**Kodda geçen diğer metinler** ({…}: değişken): "Sorularda ara…" · "Başka bir sözcükle arayın." · "Parola 5 kez hatalı girilince hesap 15 dakika kilitlenir. Bu sürede doğru parola da kabul edilmez. 15 dakika sonra yeniden deneyin." · "Güvenlik için oturum 8 saat sürer. Süre dolunca giriş ekranı açılır." · ""Diğer" sayfasından Profil'i açın ve "Parolamı değiştir" düğmesine dokunun." · ""Diğer" sayfasından Ayarlar'ı açın ve "Koyu"yu seçin. "Sistem" seçiliyken uygulama telefonunuzun ayarını izler." · "Bu bilgileri yalnızca yönetici değiştirir; yöneticinize bildirin. Telefon numaranızı Profil ekranından kendiniz güncelleyebilirsiniz." · "Sunucu bir süre kullanılmayınca uyku durumuna geçer. İlk açılışta uyanması bir dakikayı bulabilir; sonraki işlemler hızlıdır." · "Okutma ekranında demirbaş numarasını elle yazabilirsiniz. Numara cihazın etiketinde yazar." · "Listenizde yalnızca size zimmetli cihazlar görünür. Kullandığınız bir cihaz eksikse BT ekibine bildirin." · "Zimmetli, bakımda ve emekli cihazların durumu elle değiştirilemez. Zimmetli cihazda iade alınınca, bakımdaki cihazda bakım kaydı kapatılınca durum kendiliğinden değişir." · "Konumu yalnızca yönetici değiştirebilir." · "Teslim onayı ne işe yarar?" · "Cihazı gerçekten aldığınızı kayda geçirir. Zimmetin detayında "Teslim aldım" düğmesine dokunun. Onayı yalnızca cihazı alan kişi verir ve onay geri alınamaz." · "Bana ait olmayan bir cihaz üzerimde görünüyor, ne yapmalıyım?" · "Teslim onayı vermeyin ve bir talep açın. BT ekibi zimmeti düzeltir." · "Bir cihazı neden zimmetleyemiyorum?" · "Yalnızca "Müsait" cihaz zimmetlenir. Bir departmanın ortak kullandığı cihaz kişiye zimmetlenemez; listede pasif görünür." · "Bakımdaki cihazı neden devredemiyorum?" · "Devir yalnızca "Zimmetli" cihazda yapılır. Bakım bitince cihaz yeniden "Zimmetli" olur ve devredilebilir. İade her zaman alınabilir." · "Bakımı neden tamamlayamıyorum?" · "Planlanmış bakım doğrudan tamamlanamaz, önce başlatın. Tamamlanan veya iptal edilen bakım ise bir daha değişmez." · "Tamamlanan bakımın maliyetini nasıl düzeltirim?" · "Tamamlanan veya iptal edilen bakım değiştirilemez. Maliyeti ve diğer bilgileri tamamlamadan önce girin." · "Bakımı iptal edince cihaz neden Müsait oldu?" · "Süren bakım iptal edilince cihaz bakımdan çıkar: zimmetliyse "Zimmetli", değilse "Müsait" olur. Cihaz hâlâ bozuksa durumunu "Arızalı" yapın." · "Geciken bakım ile süresi geçen bakım neden farklı?" · ""Geciken", planlanmış ama tarihi geçmiş bakımdır. "Süresi geçti", kategorisinin bakım aralığı dolmuş cihazdır; henüz planı olmayabilir." · "Maliyet raporuna hangi tutarlar girer?" · "Tamamlanmış ve garanti kapsamında olmayan bakımlar ile ücretli servis kayıtları. Emekli cihazlar da sayılır." · "Talepler sekmesinde talebe dokunun. Durum geçmişi, yorumlar ve çözüm açıklaması orada görünür." · "Hayır. Çözülen talebe yorum yazabilirsiniz; kapatılan talebe yorum da yazılamaz. Sorun sürüyorsa yeni bir talep açın." · "Önceliği, bütün talepleri birlikte gören BT ekibi belirler. Sorunun işinizi nasıl etkilediğini açıklamaya yazın." · "Cihaz artık size zimmetli değildir. Cihazı iade ettiğinizde eski bildirimi listenizde kalır, ama ayrıntısını göremezsiniz." · "Bakım yapılmadıysa veya garanti hâlâ bitmek üzereyse hatırlatma yeniden oluşturulur." · "Talepler yalnızca BT personeline atanır. Yönetici talebi atar, önceliğini ve durumunu değiştirir." · "Kullanıcılar listesinde "Reddedildi" durumundaki hesabı bulun ve "Hesabı aç" düğmesine dokunun. Kişi yeniden başvurmadan giriş yapabilir." · "Çalışan kaydı pasif olan kişinin hesabı açılamaz. Hesabın detayında nedeni yazar." · "Kendi rolünüzü değiştiremez ve kendi hesabınızı kapatamazsınız. Bunu başka bir yönetici yapabilir." · "Uygulamada parola sıfırlama yoktur. Kişi parolasını hatırlıyor ama hesabı kilitlendiyse 15 dakika sonra yeniden deneyebilir." · "Cihazı olan kategorinin teknik özellik türü değişmez; emekli cihazlar da sayılır. Farklı bir tür için yeni kategori ekleyin." · "Aktif çalışanı olan departman pasife alınamaz. Kaç çalışanı olduğu departmanın sayfasında yazar." · "Departman, çalışan ve parola değişiklikleri ile kayıt başvuruları denetim kaydına yazılmaz."

## 6. Beklenen çıktı biçimi

Özet kutusundaki dosyalar ve bölüm 7'deki testler. 300 satırı geçen ekran `widgets/` altında bölünür.

### Kod

| Ad | Görevi ve açık üyeleri |
|---|---|
| `HelpScreen` | Role göre sık sorulan sorular (FR-69). İstek göndermez, internetsiz açılır. |
| `HelpTopic` | Yardım'daki bir soru. Yalnızca çalışan özellikler anlatılır; her modül kendi sorusunu ekler. Üyeler: `HelpTopic({question, answer, roles})`, `question`, `answer`, `roles`. |
| `helpTopics` | Yardımcı fonksiyon |
| `searchHelp(role, query)` | Rolün sorularından aranan metni içerenler. |

## 7. Kabul kriterleri ve test planı

| Test dosyası | Sayı | Denenenler |
|---|---|---|
| `test/screens/help/help_screen_test.dart` | 4 | … yalnızca kendi sorularını görür · arama, sonuç yok ve temizleme · arama Türkçe harf ve büyük-küçük harf farkına bakmaz · T16 … dp, %130 yazı: taşma yok |

- Emülatör: üç rolün listesi görüldü.

## 8. Öz denetim listesi

- [ ] Her rol yalnızca kendi sorularını mı görüyor?
- [ ] Her cevap çalışan bir davranışı mı anlatıyor?

## 9. Bilinen riskler

| Risk | Önlemi |
|---|---|
| Kural değişince cevap eskir | Modül bitiş kontrolünde Yardım da gözden geçirilir |

## 10. Sonuç ve sapmalar

- Adım 8.5'te 8 soruyla başladı; 9, 10, 11, 12 ve 13'te her modül kendi sorularını ekledi.
