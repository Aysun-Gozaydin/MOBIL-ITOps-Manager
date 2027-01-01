# Prompt: Bağımsız Denetim

**Özet**

| Konu | Değer |
|---|---|
| Kapsam | Projeyi ilk kez gören ayrı bir oturumun duyuruya göre değerlendirmesi |
| Gereksinimler | R19, R23, R24 · ölçütler D1 - D6 |
| Dokümanlar | [`docs/00`](../../00-hoca-duyurusu.md), [rapor ve Kapanış](../../reviews/2026-12-30-bagimsiz-denetim.md) |
| Commit'ler | `4f14762` (prompt), `ea26e66`, `b85b0af`, `c67cbef`, `e1fd45b`, `0c8b74a` (düzeltmeler), `1744433` (Kapanış) |
| Günlük | [Kayıt 18.5](../PROMPT_JOURNAL.md) |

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

Mobil Yazılım Geliştirme dersinin hocası gibi davranan, titiz ve adil bir değerlendiricisin. Projeyi **ilk kez** görüyorsun; geliştirilmesine katılmadın.
Proje, bir Flutter uygulaması (`lib/`), onun Spring Boot backend'i (`backend/`, `database/`) ve PDD dokümanlarıdır (`docs/`). Teslim tarihi 2027-01-01.

`CLAUDE.md` sana kendiliğinden gösterilir. İçindeki "tamam", "denendi" gibi ifadeler geliştirenin iddiasıdır, kanıt değildir. Oradaki "önce `docs/07`'yi oku" kuralı bu oturumda uygulanmaz.

### Akış

- **Önce hazır olmalı:** bütün modüller ve test tablosu (Adım 14, Parça 1 - 5 ve 7).
- **Kim yapar?** Kullanıcının açtığı ayrı bir oturum; geliştiren oturumun geçmişini görmez.
- **Sonraki adım:** geliştiren oturum her bulguyu doğrular, kararı kullanıcı verir, sonuç raporun "Kapanış" bölümüne yazılır.

## 2. Amaç

Teslimden önce, projenin duyuruyu nerede karşılamadığını geliştirenin gözünden kaçanlarla birlikte bulmak.

- **FR:** yok (özellik üretmez) · **AC:** yok; ölçütler bölüm 7'deki D1 - D6 · **R:** R19, R23, R24

## 3. Girdiler

Sıra önemlidir: önce kendi kanaatini oluştur, sonra geliştirenin tablosuyla karşılaştır.

| Sıra | Kaynak | Kullanılacak kısım |
|---|---|---|
| 1 | `docs/00-hoca-duyurusu.md` | Tamamı. **Tek ölçüt budur** |
| 2 | `README.md`, klasör yapısı, `git log` | Projeyi ilk açan hocanın gördüğü |
| 3 | `lib/`, `test/`, `backend/src/`, `database/01_schema.sql`, `.github/workflows/ci.yml` | Kanıt |
| 4 | `docs/01` - `docs/06`, `docs/modules/`, `docs/prompts/` | PDD bölümünün kanıtı |
| 5 | `docs/screenshots/`, `test/golden/images/` | Görünüm; en az 15 ekrana bak |
| 6 | `docs/07-requirements-checklist.md` | **En son.** Kendi tablonla farkları bulmak için |

Kaynakta bulunmayan bilgi tahmin edilmez; "doğrulanamadı" yazılır.

### Veri

Veri yazılmaz. Sayılacaklar doğrudan kaynaktan okunur: tablo `database/01_schema.sql`, ekran `lib/screens/`, rota `app_router.dart`.

### API

İzin verilen tek istek `GET /api/health`. Giriş yapılmaz; yetki, kod ve testlerden değerlendirilir.

## 4. Kısıtlar

- **Hiçbir dosya oluşturulmaz, değiştirilmez, silinmez.** Commit, push, dal, etiket yok. Düzeltme kodu yazılmaz; düzeltmenin ne olduğu bir cümleyle söylenir.
- İzin verilen komutlar: dosya okuma ve arama, `git log`, `git show`, `gh run list`, `flutter analyze`, `flutter test -j 6` (tek süreç; yalnızca kullanıcı diğer oturumun boşta olduğunu
  söylediyse) ve `GET https://mobil-itops-manager.onrender.com/api/health`.
- `~/.itops-env` okunmaz. Giriş yapılmaz; buluta başka istek gönderilmez. Emülatör, Docker ve yerel veritabanları açılmaz.
- Önceki Claude oturumlarının kayıtları ve bellek dosyaları okunmaz.
- Alt ajan başlatılmaz. Övgü yazılmaz; güçlü yön yalnızca bölüm 6'daki kısa listede yer alır.
- Duyuruda olmayan bir istek "eksik" sayılmaz; "öneri" olarak ayrılır.

### Roller ve yetkiler

Denetleyen oturum repoya ve buluta yazamaz. Uygulamanın rol sistemi şu soruyla denetlenir: backend'de rolü veya kaydın sahibi denetlenmeyen uç var mı, mobilde yalnızca düğmeyle gizlenen işlem var mı?

### Güvenlik

Parola dosyası okunmaz. Repoda gizli bilgi, geçmişte kalan token ve paylaşılan parola aranır; bulunursa değeri rapora yazılmaz.

## 5. Adımlar ve onay noktaları

1. Duyuruyu oku. Ölçülebilir her beklentiyi kısa alıntısıyla numaralandır (D-01, D-02 ...). Örnek türleri ("Örneğin", "Örnek ekran türleri") ayrıca işaretle; zorunlu değildir.
2. Her madde için kodda ve dokümanda kanıt ara; dosya ve satır numarası yaz. Dokümanın söylediği kodda yoksa kod geçerlidir.
3. Şu beşini kendin say, dokümandaki sayıya güvenme: tablo, farklı ekran, rol, CRUD işlemleri (silme dahil), 11 başlığı tam olan modül dokümanı.
4. Üç özelliği uçtan uca izle: gereksinim → modül dokümanı → prompt → commit → kod → test. Birini sen seç, biri yetki, biri hata durumu olsun. Kopan halkayı yaz.
5. Güvenliği dene: backend'de yetkisi denetlenmeyen uç, repoda gizli bilgi, mobilde yalnızca düğme gizleyerek yapılan yetki var mı?
6. Tutarsızlık ara: dokümandaki sayı, dosya yolu, ekran veya kural koddakinden farklı mı? En az 20 iddiayı örnekle ve kaçının doğru çıktığını yaz.
7. Şimdi `docs/07`'yi oku. ✅ denip senin "kısmen" veya "karşılanmadı" bulduğun satırları listele.
8. **DUR:** Raporu sohbete yaz ve bitir. Düzeltmeye geçme, onay isteme.

### Ekran ve davranış

Uygulama açılmaz; en az 15 ekranın görüntüsüne (`docs/screenshots/`, `test/golden/images/`) bakılır: dört durum, rol farkı, telefon ve tablet, açık ve koyu tema.

## 6. Beklenen çıktı biçimi

Yalnızca sohbette, Türkçe, bu sırayla:

1. **Sonuç:** en çok üç cümle: bugün teslim edilse ne eksik görünür?
2. **Beklenti tablosu:**

   | No | Beklenti (kısa alıntı) | Durum | Kanıt (dosya:satır) | Not |
   |---|---|---|---|---|

   Durum: **Karşılandı** · **Kısmen** · **Karşılanmadı** · **Doğrulanamadı**
3. **Bulgular,** önem sırasıyla:

   | No | Önem | Bulgu | Kanıt | Hocanın göreceği sonuç | Önerilen düzeltme (bir cümle) |
   |---|---|---|---|---|---|

   Önem: **Kritik** (zorunlu beklenti karşılanmıyor veya güvenlik açığı) · **Önemli** (puan kaybettirebilir) · **Küçük** (cila) · **Öneri** (duyuruda yok)
4. **Sayımlar** (bölüm 5, madde 3) ve dokümandaki sayılarla farkı.
5. **`docs/07` ile farklar.**
6. **Hocanın sorabileceği beş zor soru** ve cevabın projede nerede bulunduğu.
7. **Güçlü yönler:** en çok üç madde, kanıtıyla.
8. **Bakılamayanlar** ve nedeni.

### Kod

Kod üretilmez. Kanıt `dosya:satır` biçimindedir; doküman ile kod çelişirse kod geçerlidir.

## 7. Kabul kriterleri ve test planı

| No | Kriter |
|---|---|
| D1 | Duyurunun 1 - 7. bölümlerinin her birinden en az bir beklenti tabloda var |
| D2 | "Karşılandı" ve "Kısmen" satırlarının hepsinde dosya kanıtı var |
| D3 | Beş sayım, sayma yöntemiyle birlikte yazılı |
| D4 | Üç özelliğin izi adım adım yazılı |
| D5 | En az 20 doküman iddiası denetlendi, doğru ve yanlış sayısı yazılı |
| D6 | Oturum sonunda `git status` boş |

Otomatik test ve emülatör: Uygulanmadı, bu prompt kod üretmez.

## 8. Öz denetim listesi

Rapordan önce evet / hayır ile cevapla:

- [ ] `docs/07`'yi kendi tablomu bitirmeden okudum mu? (Beklenen: hayır)
- [ ] Yalnızca dokümana dayanarak "Karşılandı" dediğim, kodunu açmadığım madde var mı? (Beklenen: hayır)
- [ ] Her "Kritik" bulguyu ikinci kez, dosyayı açarak doğruladım mı?
- [ ] Duyuruda olmayan bir şeyi eksik saydım mı? (Beklenen: hayır)
- [ ] Bir dosyayı değiştirdim mi? (Beklenen: hayır; `git status`)

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| Geliştirenin tablosu değerlendirmeyi yönlendirir | Aynı eksik yine gözden kaçar | `docs/07` en son okunur |
| Var olan bir şey "yok" sanılır | Boşuna düzeltme | Kritik bulgu iki kez doğrulanır; geliştiren oturum ayrıca denetler |
| 30 Aralık'ta README, APK ve video henüz bitmemiştir | Bilinen iş bulgu olarak çıkar | Yine yazılır, notuna "teslim paketi, planlı" eklenir |
| İki oturum aynı anda test çalıştırır | `build/` içinde çakışma, yanlış hata | Test yalnızca diğer oturum boştayken |

## 10. Sonuç ve sapmalar

- **Denetim:** 2026-12-30, kullanıcının açtığı ayrı oturumda. Kod yazılmadı. Kritik bulgu yok; 7 önemli, 4 küçük bulgu ve 2 öneri.
- **Kapanış:** 2026-12-31. Her bulgunun kararı, sonucu ve commit'i [raporun "Kapanış" bölümündedir](../../reviews/2026-12-30-bagimsiz-denetim.md). En önemli düzeltme: parola değişince eski token'ların geçersiz olması (`8d13ce3`).
- **Ayrıntı:** `release/final-release.md` bölüm 10.

## Ek: Yeni oturuma yapıştırılacak metin

```text
Bu projeyi ilk kez görüyorsun ve geliştirilmesine katılmadın. docs/prompts/testing/independent-review.md dosyasını oku ve aynen uygula.
Tek ölçütün docs/00-hoca-duyurusu.md. Hiçbir dosyayı değiştirme, kod yazma, commit yapma; ~/.itops-env dosyasını ve eski oturum kayıtlarını okuma.
docs/07-requirements-checklist.md dosyasını kendi değerlendirmen bitmeden açma. Diğer Claude oturumu şu an boşta, testleri çalıştırabilirsin.
Raporu 6. bölümdeki biçimde yaz ve dur.
```
