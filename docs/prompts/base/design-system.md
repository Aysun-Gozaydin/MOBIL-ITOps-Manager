# Prompt: Tasarım Sistemi ve Ek Ekranlar

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Tema değişkenleri, yazı tipi, ikonlar, ortak bileşenler, açılış, tanıtım, yardım, hakkında |
| Gereksinimler | FR-67 - FR-70, FR-72 - FR-76 · NFR-01, NFR-02, NFR-05, NFR-08, NFR-10 - NFR-13 · AC-24 - AC-27, AC-29 - AC-31 · R05 - R08, R32 |
| Dokümanlar | [`docs/modules/design-system.md`](../../modules/design-system.md), [`docs/05`](../../05-ui-ux-guidelines.md) |
| Commit'ler | Adım 8.5: `cd525d6`, `df5df4e`, `ddae149`, `5ec8561`, `cfa7d53`, `fac64f3`, `9c3bd35`, `f4b3e83`, `8438760`, `02101ac`, `63c7b47` |
| Günlük | [Kayıt 12](../PROMPT_JOURNAL.md) |
| Ekranlar | [`intro-screen.md`](../screens/intro-screen.md), [`help-screen.md`](../screens/help-screen.md), [`about-screen.md`](../screens/about-screen.md), [`startup-screen.md`](../screens/startup-screen.md) |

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

<!-- ortak: docs/modules/design-system.md#Bileşenler -->
### Bileşenler

| Bileşen | Dosya | Davranış |
|---|---|---|
| `GradientHeader` | `widgets/gradient_header.dart` | Modül gradyanı üzerinde başlık, alt satır, isteğe bağlı avatar ve etiket. Yazı uzarsa kart uzar |
| `ModuleBadge` | `widgets/module_badge.dart` | Modülün `container` renginde kare zemin, `onContainer` renginde ikon. Listede ve detay başlığında aynı parça; Hero bunun üzerindedir |
| `InitialsAvatar` | `widgets/initials_avatar.dart` | Ad ve soyadın baş harfleri (Türkçe büyütme: `i` → `İ`). Ad boşsa kişi ikonu. Ekran okuyucuya ad okunur. Kullanıcı listesinde renk role göredir (`moduleOf`): yönetici indigo, BT personeli yeşil, çalışan gri; rol ayrıca yazıyla durur |
| `StatusChip` | mevcut, genişler | Renk + **ikon** + yazı. İkon her durum tonunda farklıdır |
| `AppSkeleton`, `SkeletonList`, `SkeletonDetail` | `widgets/skeleton.dart` | Gelecek içeriğin biçiminde gri kutular, üzerinden geçen ışık. Ekranda **tek** `AnimationController`. Ekran okuyucuya yalnızca "Yükleniyor" okunur |
| `AppIllustration` | `widgets/app_illustration.dart` | Kodla çizilen şekiller (`CustomPainter`) ve Material ikonundan kompozisyon. Türleri: boş, arama sonucu yok, çevrimdışı, hata, sunucu uyanıyor, tanıtım 1-3 |
| `StatusMessage` | mevcut, genişler | İkon yerine `AppIllustration`, altında başlık, **ne yapılacağını söyleyen** açıklama ve varsa düğme |
| `AnimatedCount` | `widgets/animated_count.dart` | 0'dan hedefe sayar; rakamlar sabit genişlikli (`tnum`), kart titremez. Yenilemede eski sayıdan yenisine gider. Ekran okuyucuya yalnızca son değer okunur |
| `OfflineBanner` | `widgets/offline_banner.dart` | "Çevrimdışı · Son güncelleme ..." şeridi ve "Yenile"; `PagedListView` gösterir (FR-63) |
| `OfflineFilterNote` | `widgets/offline_filter_note.dart` | Çevrimdışıyken kapalı arama ve filtrelerin nedeni; gerekirse "Arama ve filtreyi sıfırla" (FR-63) |
| `ModuleFab` | `widgets/module_fab.dart` | Modül renginde FAB; `onPressed` null ise gri ve basılmaz. `heroTag` modül adından gelir (gerekçe: iş kuralı 6) |
| `AlignedAppBar` | `widgets/aligned_app_bar.dart` | Sekme sayfasının başlık çubuğu: geniş ekranda içerik ortalanınca başlık da içeriğin sol kenarından başlar. Geri oku olan sayfada kullanılmaz |
| `DisabledFade` | `widgets/module_badge.dart` | Seçilemeyen satırın renkli ikonunu pasif yazı kadar (%38) soluklaştırır |
| Uygulama ikonu | `tool/build_app_icon.py` | `AppMark` çiziminden uyarlanabilir ikon, tek renkli hal, eski sürüm PNG'leri ve açılış işareti. Elle değiştirilmez |
| `PagedListView` | `widgets/paged_list_view.dart` | Dört sayfalı listenin ortak gövdesi. Ekranda `ModuleFab` varsa (`hasFab`) listenin sonuna düğme yüksekliği + boşluk (`AppSizes.fabClearance`, 88 dp) eklenir. Pay telefonun gezinme çubuğu boşluğunun **üstüne** eklenir, yerine geçmez; sona kaydırınca son satır düğmenin üstünde kalır (2026-12-28, `list_fab_clearance_test`). Tablette (kısa kenar 600 dp ve üstü) liste alanı düğmenin üstünde biter: satırın sağındaki etiket kaydırırken de örtülmez (2026-12-31, denetim Bulgu 11, `user_list_screen_test`). Yatayda çentik payı süzgece, toplama ve satırlara birlikte verilir (2026-12-28, `paged_list_view_test`) |
| `showAppSheet` | `widgets/app_sheet.dart` | Alttan açılan panel: tutamaç, başlık, kaydırılabilir içerik. Tablette en fazla 560 dp. Filtre ve işlem seçiminde kullanılır |
| `showUndoMessage` | `widgets/form_widgets.dart` | "Geri al" düğmeli snackbar (iş kuralı 4) |
| `AppHaptics` | `core/app_haptics.dart` | Seçim, başarı ve uyarı için üç ayrı titreşim; başka yerde `HapticFeedback` çağrılmaz |
| `AppRefresh` | `widgets/app_refresh.dart` | Aşağı çekip yenileme göstergesi, modül renginde |
| `AppTimeline` | `widgets/app_timeline.dart` | Dikey çizgi üzerinde ikonlu olaylar, `TimelineEntry` listesi alır. Cihaz yaşam döngüsü (FR-21) bununla yeniden yazılır; talep geçmişi (FR-31) ve bakım geçmişi (Adım 12) aynısını kullanır |
| `SectionCard` | `widgets/section_card.dart` | `screens/assets/widgets/` altından taşınır, davranışı değişmez. `footer` verilirse kartın en altında durur |
| `SearchPicker` | `widgets/search_picker.dart` | Panelden kayıt seçme: arama çubuğu, iskelet, hata ve "Tekrar dene", boş mesaj, satırlar. Cihaz ve çalışan panelleri kullanır (2026-12-27) |
| `CardAction` | `widgets/card_action.dart` | Kartın son satırındaki yazı düğmesi ("Cihaz detayını aç", bölümün "Tekrar dene"si). 48 dp'lik dokunma alanı kartın alt boşluğuna yayılır, yazının altı diğer kartlarla aynı kalır (2026-12-27) |

**Durum etiketleri** (`StatusChip`; güncellendi 2026-12-26). Renk ve ikon birlikte ayırt eder: aynı renkteki iki etiketin ikonu farklıdır.
Üçgen uyarı işareti yalnızca gerçek bir sorun bildiren durumda kullanılır.

| Renk | Cihaz | Talep |
|---|---|---|
| Yeşil | Müsait `check_circle` | Çözüldü `check_circle` |
| Indigo | Zimmetli `timelapse` | Açık `inbox` · İşlemde `autorenew` |
| Turuncu | Bakımda `warning` | Beklemede `hourglass_top` |
| Kırmızı | Arızalı `error` | Yok |
| Gri | Emekli `do_not_disturb_on` | Kapalı `do_not_disturb_on` |

**Zimmet (Adım 10):** Teslim bekliyor turuncu `assignment_late` · Teslim alındı yeşil `check_circle` · İade edildi gri `assignment_return` ·
Devredildi gri `swap_horiz`.

Müsait ile Çözüldü ve Emekli ile Kapalı aynı anlamda (tamam, bitti) olduğu için ikonu paylaşır. Bakım ve hesap durumlarının ikonları Adım 12 ve
13'te aynı kurala göre seçilir.

**Arama çubuğu** (`AppSearchBar`): ana sayfa, liste ekranları ve Yardım aynı bileşeni kullanır. `link` hali dokununca arama ekranını açar,
`field` haline yazılır. Yüzey, gölge ve yükseklik `05` "Yüzey ve gölge" tablosundadır; yazarken ana renkte ince çerçeve belirir.
<!-- /ortak -->

<!-- ortak: docs/modules/design-system.md#Bileşenler (Parça 2 düzeltmesi) -->
### Bileşenler (Parça 2 düzeltmesi)

| No | Bileşen | Davranış |
|---|---|---|
| P3 | Kart yüzeyi | `AppCard`: çerçeve yok; katmanlı gölge ve yüzey tonu. Flutter'ın `Card`'ı kendi gölgesini çizdiği için yerine geçer |
| P3 | `StatCard` | Modül renginde ikon kutusu, sayı, başlık. Altta seri varsa `Sparkline`, yoksa kısa açıklama; sağ altta küçük ok. İkisi de tabana oturur, yan yana kartlar dengelenir. Kart bütünüyle düğmedir: basınca %97, dokununca o filtreyle liste açılır ("Arızalı" → durumu Arızalı olan cihazlar). `SummaryCard`'ın yerini alır |
| P3 | `Sparkline` | Verilen sayıların çizgisi; eksen ve sayı yok, altında ne olduğu yazar. İkiden az nokta varsa çizilmez. Ekran okuyucuya ilk ve son değer okunur |
| P6 | `AppListRow` | Solda tür renginde ikon kutusu, başlık, gri ayrıntı satırı, sağda durum etiketi. Uzun ad iki satıra iner. İsteğe bağlı sola kaydırma işlemi. Yazı büyüyünce etiket alta geçer |
| P8 | `Pressable` | Basınca %97. Kart, satır ve hızlı işlemde kullanılır |
| P8 | `showSuccessMessage` | Onay işareti çizilen mesaj ve hafif titreşim. Ekranı kapatmaz, beklenmez |
| P9 | `AppIllustration` | İnce çizgili çizimler, sekiz tür. Hepsi `CustomPainter`; boş durumda ortada ekranın kendi ikonu |
| Avatar | `InitialsAvatar` | Türkçe baş harf ("Işıl İnce" → "Iİ"); gradyan üzerinde beyaz zemin |
| P10 | `AppIcons` | Kullanılan bütün ikonların sabitleri. `lib/` içinde `Icons.` yazılmaz |
| P1, P4, P5, P7 | `AppSearchBar`, `QuickActions`, `SectionHeader`, `ActionBar` | Ekran parçaları; Parça 4 ve 5'te ilk kullanıldıkları yerde yazılır |

**Mini grafiğin verisi.** Backend'de tek gerçek zaman serisi `ticketTrend`'dir: son 6 ay, ay başına açılan ve çözülen talep
(`ReportQueryRepository.ticketTrend`). Ana sayfanın zaten yaptığı `GET /reports/overview` cevabında gelir, yeni istek gerekmez.

| Kart | Mini grafik |
|---|---|
| Açık talep (`ADMIN`, `IT_STAFF`) | `opened`, altında "Son 6 ayda açılan". Son nokta içinde bulunulan aydır, henüz tamamlanmamıştır |
| Diğer bütün kartlar | Yok. Cihaz, bakım ve zimmet için geçmiş sayılar tutulmaz; uydurulmaz |
| `EMPLOYEE` kartları | Yok. `GET /reports/me` zaman serisi dönmez |

**İkon fontu.** Resmî font 15,2 MB'tır. Kullandığımız ikonlar resmî araçla (`fonttools`) ayrılınca 65 ikon 18 KB tutuyor (2026-12-26'da
denendi). Bu küçük dosya `assets/fonts/` altına konur, paket eklenmez. `tool/build_icon_font.sh` dosyayı yeniden üretir; yeni ikon
gerekince liste genişletilip betik çalıştırılır. Apache 2.0 değiştirmeye izin verir; değiştirildiği lisans kaydında yazılır.
**Sınır:** Flutter'ın kendi parçalarının içindeki birkaç ikon (tarih seçici, açılır liste oku) Material Icons'tan gelir.
<!-- /ortak -->

<!-- ortak: docs/modules/design-system.md#İş kuralları -->
### İş kuralları

1. Ekranda ve ortak bileşende sabit renk, boşluk, köşe, yazı boyutu veya animasyon süresi yazılmaz; hepsi `core/` altındaki
   değişkenlerden gelir.
2. Modül rengi `AppSection`'dan seçilir. Ekran hangi renkte olduğunu kendisi yazmaz.
3. Telefonda animasyonlar kapalıysa (`MediaQuery.disableAnimations`) geçişler ve sayaç anında biter, iskeletin ışığı durur.
4. **"Geri al" yalnızca backend'in gerçekten geri alabildiği işlemde çıkar:** cihazın "Müsait" ↔ "Arızalı" geçişi ve filtre
   temizleme. Cihazda "Geri al" ikinci bir istektir; denetim kaydında iki satır oluşur ve bu gizlenmez. "Emekli" ve yorum silme geri
   alınamaz; onlarda onay diyaloğu sürer (NFR-08). **İstisna, bildirim silme (2026-12-27):** backend silineni geri getiremez, bu yüzden istek
   "Geri al" süresi dolana kadar gönderilmez; uygulama arka plana geçer veya kapanırsa hemen gider (`notifications.md`).
5. Renk tek başına bilgi taşımaz: durum etiketinde ikon ve yazı, sorun kartında ikon kutusu ve başlık vardır.
6. Hero ve FAB etiketleri modül adını içerir (`assets-12`). Sekmeler aynı anda bellekte durduğu için iki sekmede aynı etiket olursa
   Flutter detay açılırken hata verir.
7. Hero yalnızca `ModuleBadge` üzerindedir. Detay yüklenmeden hedefin hazır olması için cihaz türü listeden
   detaya iletilir; tür bilinmiyorsa (QR'dan gelindiyse) genel cihaz ikonu gösterilir.
8. Animasyon yalnızca veri ilk geldiğinde veya değiştiğinde çalışır. Liste satırları kaydırılırken canlandırılmaz, satırda gölge
   kullanılmaz.
9. Üçüncü taraf çizim veya fotoğraf eklenmez. Kaynaklar: Material Symbols Rounded (Apache 2.0), kodla çizim ve Inter (OFL 1.1).
<!-- /ortak -->

## 1. Rol ve bağlam

Kıdemli bir Flutter ve UI/UX geliştiricisi olarak çalışıyorsun. Adım 8 bitti: giriş, kayıt, parola, role göre menü, ana sayfa, cihaz
listesi, detayı, formu ve QR okutma çalışıyor; 341 test geçiyor, analiz temiz. Ekranlar işlevsel ama sade: tek tohum renk, sistem
yazı tipi, dönen yükleme göstergesi. Modül renkleri, iskelet yükleme, tanıtım, yardım ve hakkında ekranları henüz yok. Talepler, zimmet,
bakım, bildirim, rapor ve yönetim bölümleri `ComingSoonScreen` gösteriyor.

### Akış

- **Önce hazır olmalı:** giriş, ana sayfa ve cihaz ekranları (Adım 6 - 8).
- **Bu prompt üretir:** sonraki bütün ekranların kurulduğu `lib/widgets/` bileşenleri ve değişkenler.
- **Sonraki adım:** GitHub Actions ve talepler (Adım 9); var olan ekranlar bu adımda taşınır.

## 2. Amaç

Uygulamanın tek bir tasarım diliyle, tutarlı ve erişilebilir görünmesi; Adım 9'dan itibaren her ekranın hazır bileşenlerden
kurulması; ilk kullanımda uygulamanın kendini anlatması.

- **FR:** FR-67, FR-68, FR-69, FR-70
- **NFR:** NFR-01, NFR-02, NFR-05, NFR-08, NFR-10, NFR-11, NFR-12, NFR-13
- **AC:** AC-24, AC-25, AC-26, AC-27
- **R:** R05, R06, R07, R08, R32

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/05-ui-ux-guidelines.md` | "Görsel tasarım dili": bütün değerler |
| `docs/modules/design-system.md` | Tamamı |
| `docs/02-functional-requirements.md` | FR-67 - FR-70, NFR-11 - NFR-13, AC-24 - AC-27 |
| `docs/03-technical-architecture.md` | Katmanlar, paketler, saklama |
| `docs/modules/auth.md`, `dashboard.md`, `assets.md` | Değişmeyecek davranışlar |
| `lib/core/app_theme.dart`, `app_router.dart`, `app_menu.dart`, `permissions.dart` | Genişletilecek yapı |
| `lib/widgets/`, `lib/screens/` | Taşınacak ekranlar |
| `android/app/src/main/res/` altındaki `launch_background.xml` dosyaları | İlk karenin rengi |
| Inter 4.1, `github.com/rsms/inter` sürüm sayfası | Üç font dosyası ve `LICENSE.txt` |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

### Veri

Veritabanına yazılmaz. Telefonda yalnızca "tanıtım görüldü" bilgisi durur (`shared_preferences`); gizli değildir. Mini grafik ana sayfa cevabındaki `ticketTrend` alanını çizer.

### API

Yeni istek yoktur. Ana sayfa `GET /reports/overview` cevabının zaten gelen alanını kullanır; yardım ve hakkında sabit metindir.

## 4. Kısıtlar

- `backend/` ve `database/` değişmez. Yeni API isteği eklenmez.
- `lib/repositories/`, `lib/models/` ve mevcut provider'lar değişmez. İstisna: yeni `settings_provider.dart`.
- Yeni paket yalnızca `shared_preferences`. İskelet, sayaç, zaman çizelgesi, çizim, font ve sürüm bilgisi için paket eklenmez.
- Inter dosyaları değiştirilmez, kırpılmaz. Başka font, çizim, fotoğraf veya ikon seti eklenmez.
- Hiçbir markanın adı, logosu, rengi veya ekran düzeni kopyalanmaz.
- Genel arama (FR-71), tema seçimi (FR-54) ve talep geçmişi (FR-31) bu adımda yazılmaz.
- Davranış sınayan mevcut test beklentisi değiştirilmez.
- Uygulamada sahte veri olmaz; sahte sınıflar yalnızca `test/` altındadır.
- Parola ve token hiçbir dosyaya, çıktıya veya ekran görüntüsüne yazılmaz.

### Roller ve yetkiler

- Açılış ve tanıtım oturumsuz da açılır; yardım ve hakkında üç role açıktır.
- Yardım soruları, arama çubuğu ve hızlı işlemler `can()` ile süzülür: kullanıcı yapamayacağı işi görmez.
- Satırı kaydırıp durum değiştirme yalnızca `assetChangeStatus` yetkisi olan `ADMIN` ve `IT_STAFF`'ta vardır.

### Güvenlik

- Hazır dış kaynak iki fonttur (Inter, Material Symbols Rounded); lisansları uygulamada gösterilir. Ağdan font indirilmez.
- Görünüm değişikliği yetki denetimini değiştirmez; backend aynı kalır.

## 5. Adımlar ve onay noktaları

Kod yazmadan önce mevcut listenin kaydırma kare süresini profile sürümünde ölç ve not et (E6'nın "önce" değeri).

1. **Parça 1: Değişkenler ve tema (NFR-11, NFR-12)**: renkler, boşluk, köşe, gölge, yazı, süreler, 300 ms sayfa geçişi, Inter ve
   lisans kaydı. Test: T01 (yeni kurallarla), T02, T03, T07'nin geçiş kısmı, T08.
2. **Parça 2: Bileşenler (NFR-01, NFR-08, NFR-10, NFR-13)**: `modules/design-system.md` "Bileşenler" tablosu. `AsyncView` eski
   çağrılarla çalışmaya devam eder. Test: T04, T05, T06, T07, T09'un titreşim kısmı, T10.
3. **DUR 1:** Bileşen panosunun açık ve koyu görüntüsünü göster. Kullanıcı renkleri ve tarzı onaylamadan ekranlara geçme.
4. **Parça 3: Ek ekranlar (FR-67 - FR-70)**: açılış, tanıtım, yardım, hakkında; rotalar ve "Diğer" satırları. Test: T11 - T14, T16.
5. **Parça 4: Adım 6-7 ekranlarının geçişi (NFR-01, NFR-11)**: giriş, kayıt, parola, ana sayfa, "Diğer". Test: T15.
6. **Parça 5: Adım 8 ekranlarının geçişi (NFR-01, NFR-08, NFR-11)**: liste, detay, form, okutma; Hero, "Geri al", `AppTimeline`;
   12'lik `md` silinir. Test: T01, T09, T10, T15, T17.
7. **Parça 6: Golden (NFR-05, NFR-11)**: G1 - G6, `golden` etiketi. 24 görüntünün her birine bak.
8. **DUR 2:** Emülatörde E1 - E6. Sonuçları ve ekran görüntülerini göster.

Her parçada `flutter test -j 4` ve `flutter analyze` geçince o parça commit'lenir. Test sayısı ve değişen beklentiler yazılır.
Doküman ile kod çelişirse veya mevcut bir davranış testi geçmezse **DUR** ve sor.

### Ekran ve davranış

- **Renk:** ana renk indigo `#283593`; her modülün vurgu rengi vardır. Renk tek başına anlam taşımaz, yanında yazı veya ikon bulunur.
- **Yükleme:** dönen gösterge yerine içeriğin biçimindeki iskelet; veri gelince durur.
- **Hareket:** sayfa geçişi 300 ms; telefonda "animasyonları azalt" açıksa anında olur.
- **Genişlik:** 360 dp'den tablete taşma yok; 600 dp'den sonra yan ray.
- **Dokunma:** en az 48 dp, basınca hafif küçülme; geri alınabilen işlemde "Geri al".

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `lib/core/app_theme.dart`, `app_colors.dart`, `app_motion.dart`, `app_info.dart`, `assets/fonts/`, `pubspec.yaml` |
| 2 | `lib/widgets/`: `gradient_header`, `module_badge`, `initials_avatar`, `skeleton`, `app_illustration`, `animated_count`, `module_fab`, `app_sheet`, `app_refresh`, `app_timeline`, `section_card` (`.dart`); `lib/core/app_haptics.dart`; güncellenen `async_view.dart`, `status_chip.dart`, `form_widgets.dart` |
| 3 | `lib/screens/startup/`, `intro/`, `help/`, `about/`; `lib/services/settings_storage.dart`; `lib/providers/settings_provider.dart`; `app_router.dart`, `app_menu.dart`, `permissions.dart`, `main.dart`; `launch_background.xml` |
| 4 | `lib/screens/auth/`, `lib/screens/home/`, `lib/screens/more/`, `coming_soon_screen.dart` |
| 5 | `lib/screens/assets/` |
| 6 | `test/golden/`, `dart_test.yaml` |
| Test | `test/core/`, `test/widgets/`, `test/screens/` altında `lib/` ile aynı yapı |

Sohbette gösterilecekler: her parçada kısa özet, test sayısı ve commit; DUR 1'de pano görüntüsü; DUR 2'de emülatör sonuç tablosu.
Ekran görüntüleri `docs/screenshots/adim85-*.png` adıyla kaydedilir.

### Kod

| Grup | Dosyalar |
|---|---|
| Değişkenler | `lib/core/app_theme.dart` (`AppSizes`), `app_colors.dart`, `app_motion.dart`, `app_icons.dart`, `app_haptics.dart`, `app_info.dart` |
| Yerleşim | `lib/widgets/app_scaffold.dart`, `titleless_page.dart`, `gradient_header.dart`, `section_card.dart`, `section_header.dart`, `centered_content.dart` |
| Satır ve kart | `app_list_row.dart`, `app_card.dart`, `stat_card.dart`, `pressable.dart`, `module_badge.dart`, `initials_avatar.dart`, `status_chip.dart` |
| Durumlar | `async_view.dart`, `skeleton.dart`, `app_illustration.dart`, `app_refresh.dart` |
| İşlem | `module_fab.dart`, `app_sheet.dart`, `action_bar.dart`, `confirm_dialog.dart`, `quick_actions.dart`, `app_search_bar.dart` |
| Çizim | `sparkline.dart`, `animated_count.dart`, `app_timeline.dart`, `app_mark.dart` |

İkon eklemek: adı `tool/icon_names.txt`'e yaz, `tool/build_icon_font.sh` çalıştır. Bileşenlerin üyeleri ve davranışı Ortak modül bağlamındaki tablodadır.

## 7. Kabul kriterleri ve test planı

- **Kabul kriterleri:** K1 - K15; AC-24 - AC-27
- **Otomatik testler:** T01 - T17, G1 - G6
- **FR karşılığı:** FR-67 → T11 · FR-68 → T12 · FR-69 → T13 · FR-70 → T14
- **Emülatör:** E1 - E6, profile sürümü, bulut backend'i. Parola ekrana, çıktıya ve dosyaya yazılmaz; bir hesapta iki giriş denemesi
  başarısız olursa dur ve sor.
- **Komutlar:** `flutter analyze` 0 sorun, `flutter test -j 4` tamamı geçer (golden dahil, bu Mac'te).

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt yazılır.

- [ ] FR-67 - FR-70'in her birinin kodu ve testi var mı?
- [ ] T03'ün yazdığı en düşük kontrast 4,5 veya üstünde mi? Değeri kaç?
- [ ] T01 kaç sabit değer buldu? Sıfır mı?
- [ ] Mevcut testlerden hangilerinin beklentisi değişti? Hepsi yalnızca görünüm müydü?
- [ ] `git diff` içinde `backend/`, `lib/repositories/` veya `lib/models/` var mı? (Olmamalı)
- [ ] `pubspec.yaml`'a `shared_preferences` dışında paket eklendi mi? (Olmamalı)
- [ ] Hero ve FAB etiketleri sekmeler arasında farklı mı? Hangi test deniyor?
- [ ] "Animasyonları azalt" açıkken hareket eden bir şey kaldı mı?
- [ ] Kaydırma kare süresi önce ve sonra kaç ms?
- [ ] Yardım'da henüz çalışmayan bir özelliği anlatan soru var mı? (Olmamalı)
- [ ] Doküman ile kod aynı mı?
- [ ] Gizli bilgi veya sahte veri sızdı mı?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Görünüm değişirken davranış bozulur | Adım 8'de emülatörde bulunan hatalar geri gelir | Modül modül geçiş, ayrı commit, T15; üç düzeltmenin testleri aynen kalır |
| Sekmelerde aynı Hero / FAB etiketi | Detay açılırken uygulama hata verir | Etikette modül adı; T17 |
| İskelet ışığı bitmeyen animasyondur | `pumpAndSettle` kullanan testler zaman aşımına düşer | Yükleme testleri `pump(süre)` kullanır; T10 veri gelince durduğunu sınar |
| `AnimatedCount` testlerde ilk karede 0 gösterir | Sayı arayan mevcut testler kırılır | Test geçişin bitmesini bekler; beklenen sayı değişmez |
| Inter, Roboto'dan geniştir | 360 dp'de ve %130 yazıda taşma | T16 ve golden, gerçek fontla |
| Golden görüntüsü Linux'ta farklı çıkar | GitHub Actions boşuna kırmızı olur | `golden` etiketi, CI'da atlanır, README'de yazılır |
| Fontlar uygulamayı büyütür | Üç dosya toplam 1,25 MB (ölçüldü) | Yalnızca üç kalınlık; APK boyutu önce ve sonra yazılır |
| 8 GB bellekli Mac'te emülatör takılır | Yanlış yavaşlık sonucu | Profile sürümü; yalnızca önce/sonra karşılaştırması |
| Adım bir günden uzun sürer | Adım 9 kayar | Parça 1-3 önce biter; cila niteliğindeki kalanlar Adım 14b'ye bırakılır ve yazılır |

## 10. Sonuç ve sapmalar

**Ek istek (2026-12-26, onaylandı).** DUR 1'de kullanıcı tasarımın daha premium olmasını istedi. 1-9. bölümler değiştirilmedi;
farklar buradadır. Ayrıntı: `docs/modules/design-system.md` "Premium eki".

| Parça | Eklenen | Test |
|---|---|---|
| 2 düzeltmesi | P3 kart ve mini grafik, P6 satır, P8 basma ve onay, P9 çizimler, P10 ikon fontu; yenilenen pano, sonra yeniden **DUR 1** | T18 - T20, T22 - T24 |
| 4 | P1 arama çubuğu, P2 selamlama, P4 hızlı işlemler, P5 bölüm başlıkları | T25 - T28 |
| 5 | P6 kaydırma işlemi, P7 detay başlığı ve alt çubuk | T21, T29 |

- **Kısıt değişiklikleri:** ikon seti eklenmez kuralı Material Symbols Rounded için kalktı (paket yine yok); `models/`,
  `repositories/` ve provider kısıtına üç dosyalık istisna açıldı.
- **Onayla gelen üç madde:** avatar kontrastı, Türkçe baş harf testi, koyu temada düşük doygunluklu çizim (K21, K28, T30).
- **Pano onayıyla gelen iki düzeltme:** uzun cihaz adı iki satıra iner; mini grafiği olmayan istatistik kartında açıklama ve
  "Listeyi gör ›" vardır (K29, T19). DUR 1 böylece onaylandı (2026-12-26).
- **Parça 3 (2026-12-26):** değişen beklentiler yalnızca menü listeleridir: "Diğer"e Yardım ve Hakkında eklendiği için
  `app_menu_test`, `navigation_test` ve `app_theme_test` listelerine bu iki satır yazıldı. Testlerin bulduğu iki hata düzeltildi:
  son tanıtım sayfasında gizlenen "Atla" ekran okuyucuda kalıyordu; açılışın hata durumunda uygulama adı 360 dp ve %130 yazıda
  taşıyordu. Android 12 ve üstü kendi açılış ekranını gösterdiği için `values-v31` ve `values-night-v31` eklendi.
- **Parça 2 beklentileri:** `CircularProgressIndicator` arayan dört test iskeleti arar oldu.
- **Parça 4 (2026-12-26):** değişen beklentiler görünümle ilgilidir: `SummaryCard` → `StatCard`, "Merhaba" → "Günaydın", hizalama testi
  başlık kartına, genişlik testi form kartına bakar. Selamlamanın saati testte sabitlenebilsin diye `ItOpsApp`'e `clock` eklendi.
  Selamlama, arama ve hızlı işlemler yükleme ve hata sırasında da görünür; bunun için `StatusMessage` kaydırılan sayfanın içinde
  kendisi kaymaz oldu.
- **Parça 4 rötuşları (2026-12-26):** onaydan sonra beş değişiklik istendi: başlık çubuğu kalktı, durum kartları etiket rengini aldı,
  ünlem ve "Listeyi gör ›" kalktı, giriş ve kayıtta marka alanı büyüdü (K29 - K32, T31). Testler sayfayı artık başlık çubuğundan
  değil, sayfa adından tanır (`pageTitle`).
- **Parça 5 (2026-12-26):** değişen beklentiler görünümle ilgilidir: "Durum değiştir" → çubuktaki "Durumu değiştir"; kilitli cihazda kapalı düğme
  yerine nedeni yazar; "Düzenle" üst çubuktan alttaki çubuğa geçti; filtre seçenekleri menü yerine panelde; satır `ListTile` yerine
  `AppListRow`. `AssetListProvider`'a durum değiştirmenin yanında filtreleri geri yükleme eklendi (filtre temizlemede "Geri al" için).
  Fatura ikonu eklendi, ikon sayısı 64 oldu. 12'lik `md` boşluğu silindi. Kaydırılan satırda panel açılırken satır hemen yerine döner.
- **Yeni kriterler:** K16 - K32, AC-29 - AC-31, E7. FR-72 → T25 · FR-73 → T26 · FR-74 → T27 · FR-75 → T20, T21 · FR-76 → T19
- **Yeni risk:** Android'in kenardan geri hareketi ile satır kaydırması karışabilir; kenardan başlayan hareket sisteme bırakılır, E7'de
  denenir.

- **Tarih ve commit'ler:** 2026-12-26. `df5df4e` (tema), `ddae149` ve `cfa7d53` (bileşenler), `fac64f3` (ek ekranlar), `9c3bd35` ve `f4b3e83`
  (ana sayfa, giriş, rötuşlar), `8438760` (cihaz ekranları), `02101ac` (golden) ve kapanış commit'i.
- **Test sonucu:** 498 test geçti (24'ü golden), analiz 0 sorun.

**Emülatör sonuçları** (Pixel_8, API 36, profile sürümü, bulut)

| No | Sonuç |
|---|---|
| E1 | Geçti. Açılış videoya alındı ve karelerin renkleri ölçüldü: açık ve koyu temada beyaz veya siyah kare yok. İkinci açılışta tanıtım çıkmadı |
| E2 | Geçti; üç rolde özet, kartlar ve sorular doğru. Lisans listesinde Inter ve Material Symbols var |
| E3 | Geçti; durum değiştirme ve "Geri al" `MOB-TEST-002` ile. Filtre paneli emülatörde açılmadı, yalnızca testli |
| E4 | Geçti; koyu tema, 800 dp, yatay |
| E5 | Geçti; animasyonsuz gezinmede eksik bilgi yok |
| E6 | Ortalama kare süresi 48,3 ms'den 50,5 ms'ye çıktı (%4,5, sınır %10). İki sürüm art arda, aynı kaydırmalarla ölçüldü |
| E7 | Geçti; arama çubuğu üç rolde, kaydırma işlemi, alt çubuk. Mini grafik sunucunun `ticketTrend` cevabıyla aynı (AC-31) |

- **Bulunan ve düzeltilen hatalar (emülatör, önce testi yazıldı):** tanıtımda durum çubuğu simgeleri açık temada görünmüyordu;
  çalışan arama çubuğuna dokununca gereksiz kamera izni soruluyordu; aramadan "Cihaz ekle" veya okutmaya gidip dönünce klavye
  kendiliğinden açılıyordu.
- **Sapmalar:** yukarıdaki maddeler. Kare süresi kod öncesinde değil, sonunda eski commit (`cd525d6`) ayrıca derlenerek ölçüldü.
- **Öz denetim cevapları:**
  - FR-67 - FR-70 ve FR-72 - FR-76'nın kodu ve testi var mı? Evet (T11 - T14, T19 - T27).
  - En düşük kontrast kaç? Açık temada 5,12, koyu temada 6,61 (T03).
  - T01 kaç sabit değer buldu? 0. Çizim dosyasındaki yay koordinatları için tek ve açık bir istisna var.
  - Değişen beklentiler yalnızca görünüm müydü? Evet; parça parça yukarıda yazılıdır.
  - `backend/`, `lib/repositories/`, `lib/models/` değişti mi? `backend/` ve `database/` değişmedi. `report_repository.dart` ve
    `dashboard_summary.dart` onaylı istisnayla değişti.
  - Başka paket eklendi mi? Hayır, yalnızca `shared_preferences`.
  - Hero ve FAB etiketleri farklı mı? Evet (T17).
  - "Animasyonları azalt" açıkken hareket kaldı mı? Testlerde ve emülatörde görülmedi.
  - Yardım'da çalışmayan bir özellik var mı? Hayır.
  - Gizli bilgi veya sahte veri sızdı mı? Hayır; parola yalnızca değişken olarak kullanıldı.
- **Denenmeyenler:** gerçek telefon, titreşimin hissi, yeni çerçeveyle QR okutma (yalnızca görünümü görüldü), ekran okuyucuyla gezinme.
- **Adım 14b'ye bırakılanlar:** uygulama ikonu (Android'in ilk karesinde hâlâ Flutter logosu var); listede "Kaydedildi" mesajı "Cihaz ekle"
  düğmesinin altına kısmen biniyor.
- **Güncellenen dokümanlar:** `02`, `03`, `05`, `07`, `modules/design-system.md`, `modules/dashboard.md`, `CLAUDE.md`, `PROMPT_LOG.md`.

## 11. Ek: Görsel güzelleştirme (2027-01-01)

**Prompt (düzenlenmiş):** Uygulama çok düz duruyor. Yalnızca görünümü güzelleştir: kartlarda hafif gölge, hafif tonlu zemin, indigo degrade, dengeli liste satırları, renkli etiketler, boş durumda büyük modül ikonu, yumuşak geçişler. Ekran, gezinme,
yerleşim, iş mantığı ve paket değişmesin. Değişikliği tema ve ortak bileşenlerde yap ki bütün ekranlara yansısın. Testlerin tamamı ve kontrast testleri geçsin, golden farklarına bakılsın, koyu tema da denetlensin.

**Kararlar:** `docs/modules/design-system.md` "Görsel güzelleştirme (2027-01-01)".

**Sonuç:** Ortak bileşenler ve tema değişti, ekran dosyaları değişmedi. 1811 mobil testin hepsi geçti (110 golden yenilendi ve farklarına bakıldı, 82 kontrast ve erişilebilirlik denetimi dahil). İmzalı release APK emülatörde Çalışan rolüyle açıldı, altı ekranın önce/sonra görüntüsü alındı. Testler iki şeyi yakaladı: durum etiketine eklenen ince çerçeve kontrast denetimini bozdu ve geri alındı; yeni satır yüksekliğinde, satırın bir kısmı ekran dışındayken tema değişince Flutter hata verdi, satırdaki `MergeSemantics` kaldırılarak çözüldü. Bildirim testindeki satır arası çizgi beklentisi yeni görünüme göre güncellendi, silme testi satıra önce kaydırır. **İkinci tur:** ana sayfa ve Cihazlarım neredeyse aynı kaldığı için sayı kartları modül rengine çalan zemin, 36'lık sayı ve dolgulu ikon aldı; hızlı işlemler ve cihaz satırı aynı dile geçti, cihaz detayının degradesi belirginleşti, talep satırındaki süre ayrı satıra alındı ve artık kesilmiyor. 28 golden yenilendi, 1811 mobil test geçti.
