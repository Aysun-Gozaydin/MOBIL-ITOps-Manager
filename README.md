# ITOps Mobile

[![CI](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/workflows/ci.yml?query=branch%3Amain)

Kurumların IT cihazlarını, zimmetlerini, destek taleplerini ve bakımlarını telefondan yönetmek için geliştirilen Flutter uygulaması.
Mobil Yazılım Geliştirme dersinin dönem projesidir ve **PDD (Prompt Driven Development)** yaklaşımıyla geliştirildi.

> **Sürüm:** v1.0.1 · [APK'yı indir](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/latest) · Duyurudaki isterlerin durumu: [İster kontrol listesi](docs/07-requirements-checklist.md)

| | |
|---|---|
| Ekran | 32 ([liste](docs/05-ui-ux-guidelines.md)) |
| Veritabanı | 22 tablo, 45 yabancı anahtar ([docs/04](docs/04-database-design.md)) |
| Rol | 3; yetki hem uygulamada hem backend'de denetlenir ([docs/06](docs/06-authentication-authorization.md)) |
| Test | 1811 mobil, 252 backend ([ayrıntı](docs/prompts/testing/testing.md)) |
| Sunucu | Canlıda: Render (Spring Boot) ve Neon (PostgreSQL). Uygulamada mock veri yoktur |

**İçindekiler:** [Kurulum](#uygulamayı-telefona-kurma) · [Giriş hesapları](#giriş-hesapları) · [Yeni kullanıcı kaydı](#yeni-kullanıcı-kaydı) · [Ekran görüntüleri](#ekran-görüntüleri) · [Tanıtım videoları](#tanıtım-videoları) ·
[Gösterim günü](#gösterim-günü-kontrol-listesi) · [Mimari](#mimari) · [PDD akışı](#pdd-akışı) · [Testler](#testler-ve-ci) · [Bilinen kısıtlar](#bilinen-kısıtlar) · [Geliştirici kurulumu](#mobil-uygulamayı-çalıştırma-geliştirici)

## Neler yapar?

- **Cihazlar:** arama, filtre, ekleme ve düzenleme, durum ve konum değiştirme, yaşam döngüsü, QR / barkod okutma
- **Zimmet:** verme, çalışanın teslim onayı, iade, devir
- **Destek talepleri:** açma, atama, durum değiştirme, yorumlar
- **Bakım ve raporlar:** bakım planlama, gecikenler; cihaz, talep, bakım ve maliyet grafikleri
- **Yönetim:** kullanıcı onayı, roller, kategoriler, departmanlar, denetim kaydı, genel arama
- **Her yerde:** yükleniyor / hata / boş durumları, açık ve koyu tema, telefon ve tablet düzeni, internetsizken son listeleri okuma

| Rol | Özet |
|---|---|
| `ADMIN` | Kullanıcı, rol, cihaz, zimmet, talep, bakım, rapor ve denetim kaydı yönetimi |
| `IT_STAFF` | Cihaz, zimmet, destek talebi, bakım işlemleri ve raporlar |
| `EMPLOYEE` | Kendi cihazları, zimmet onayı ve kendi destek talepleri |

## Uygulamayı telefona kurma

<img src="docs/images/release-qr.png" width="180" alt="Son sürüm sayfasının QR kodu">

1. **İndir:** Android telefonun kamerasıyla QR kodu okutun veya [son sürümün sayfasını](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/latest) açın; `itops-mobile-1.0.1-arm64-v8a.apk` dosyasını indirin.
   Güncel telefonların çoğu bunu kullanır; eski 32 bit telefonlar için `armeabi-v7a`, x86 emülatörler için `x86_64` dosyası vardır.
2. **İzin ver:** Dosyayı açın. Android "bilinmeyen kaynak" uyarısı verirse **Ayarlar**'a dokunup dosyayı açan uygulamaya (ör. Chrome) izin verin.
3. **Kur:** Geri dönüp **Yükle**'ye dokunun. İşiniz bitince izni kapatabilirsiniz.
4. **Gir:** Uygulamayı açıp aşağıdaki hesaplardan biriyle girin. Sunucu uyuyorsa ilk açılış 1 - 2 dakika sürebilir; uygulama bekler ve geçen süreyi gösterir.

Bu adımlar emülatörde denendi, gerçek telefonda denenmedi. iPhone'da çalışmaz.

## Giriş hesapları

| Rol | E-posta |
|---|---|
| Yönetici (`ADMIN`) | `ahmet.yilmaz@itops.local` |
| BT personeli (`IT_STAFF`) | `deniz.kurt@itops.local` |
| Çalışan (`EMPLOYEE`) | `kerem.erdogan@itops.local` |

**Parola bu repoda yoktur; teslimle birlikte hocaya ayrıca iletilir.** Kişiler ve kayıtlar örnektir, gerçek kişilere ait değildir.

## Yeni kullanıcı kaydı

Kayıt herkese açık değildir: yalnızca kurumda kayıtlı olup henüz hesabı olmayan bir çalışan başvurabilir. Bulutta bu durumda iki çalışan vardır:

- `elcin.tuna@itops.local` (Elçin Tuna, Satış)
- `ceren.aktas@itops.local` (Ceren Aktaş, İnsan Kaynakları)

1. Giriş ekranından kayıt ekranını açın, bu adreslerden birini ve kendi seçtiğiniz bir parolayı (en az 8 karakter) yazın.
2. Uygulama "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz." der. Bu cümle her adreste aynıdır; hangi e-postanın kayıtlı olduğu belli edilmez.
3. Onaydan önce giriş yapmayı deneyin: reddedilir.
4. Yönetici hesabıyla (`ahmet.yilmaz@itops.local`) girin: **Diğer → Kullanıcılar** listesinde başvuru "Onay bekliyor" olarak en üsttedir. Açıp onaylayın.
5. Çıkış yapıp 1. adımdaki adres ve parolayla girin: çalışan menüsü açılır.

Her adres **bir kez** kullanılabilir, çünkü hesaplar silinmez. Başvuru "Onay bekliyor" olarak çıkmıyorsa o adres daha önce kullanılmıştır, sıradakini deneyin.
Aynı akış 2026-12-31'de Selim Aydoğan'ın hesabıyla (`selim.aydogan@itops.local`) bulutta baştan sona denendi.
Yönetici parolası repoda yoktur, teslimle birlikte ayrıca iletilir.

## Gösterim günü kontrol listesi

Gösterim 3 - 13 Ocak 2027 arasında herhangi bir gün istenebilir; Mac'teki Android emülatöründen yapılır. 15 dakikalık hazırlık ve ayrıntılı senaryo: [docs/gosterim-gunu.md](docs/gosterim-gunu.md)

- [ ] Docker Desktop'ı kapatın (menü → **Quit Docker Desktop**); açıkken emülatör yavaşlar.
- [ ] `zsh tool/system_check.sh`: sunucu, veritabanı, Release ve bu bilgisayar tek bakışta. Her gün bir kez çalıştırılır.
- [ ] **5 dakika önce:** `zsh tool/demo.sh`. Sunucuyu uyandırır, emülatörü açar, imzalı APK'yı indirip kurar ve uygulamayı başlatır.
- [ ] Sonunda "Sunucu: hazır" ve "Hazır" yazdığını görün. Sunucu 15 Ocak 2027'ye kadar dış bir izleme servisiyle uyanık tutulur; yine de uyumuşsa ilk açılış 1 - 2 dakika sürebilir.
- [ ] Üç hesabın parolasını yanınızda bulundurun; ekranda veya repoda göstermeyin.
- [ ] Yönetici canlı gösterilir; BT personeli ve çalışan videodan. Videolar bu bilgisayarda `videolar/` klasöründedir (GitHub'da [Tanıtım videoları](#tanıtım-videoları)). İnternet yoksa yönetici de videodan gösterilir.

## Ekran görüntüleri

Görüntüler canlı sunucuya bağlı Android emülatöründendir. Çalışan ekranları v1.0.1 APK'sıyla çekildi; yönetici ve BT personeli ekranları aynı görünümle yapılan video kayıtlarından alındı. Diğerleri: [docs/screenshots](docs/screenshots/)

| Yönetici | BT personeli | Çalışan |
|---|---|---|
| <img src="docs/screenshots/readme-admin-ana-sayfa.png" width="240" alt="Yönetici ana sayfası"> | <img src="docs/screenshots/readme-bt-ana-sayfa.png" width="240" alt="BT personeli ana sayfası"> | <img src="docs/screenshots/readme-calisan-ana-sayfa.png" width="240" alt="Çalışan ana sayfası"> |
| Ana sayfa | Ana sayfa | Ana sayfa |
| <img src="docs/screenshots/readme-admin-menu.png" width="240" alt="Yönetici menüsü"> | <img src="docs/screenshots/readme-bt-menu.png" width="240" alt="BT personeli menüsü"> | <img src="docs/screenshots/readme-calisan-menu.png" width="240" alt="Çalışan menüsü"> |
| Role göre menü | Role göre menü | Role göre menü |
| <img src="docs/screenshots/readme-admin-raporlar.png" width="240" alt="Raporlar"> | <img src="docs/screenshots/readme-bt-talepler.png" width="240" alt="Talep listesi"> | <img src="docs/screenshots/readme-calisan-cihazlar.png" width="240" alt="Çalışanın cihazları"> |
| Raporlar | Bütün talepler | Yalnızca kendi cihazları |
| | | <img src="docs/screenshots/readme-calisan-talepler.png" width="240" alt="Çalışanın talepleri"> |
| | | Yalnızca kendi talepleri |

## Tanıtım videoları

Üç kısa video uygulamayı üç rolün gözünden gösterir. Android emülatöründe, canlı sunucuya bağlıyken çekildi; sesleri yoktur, açıklamalar ekrandadır. Bağlantıya dokununca dosya iner.
Onay pencereleri gösterilip kapatılır, canlı kayıtlar değiştirilmez.

| Video | Hesap | Süre |
|---|---|---|
| [1. Yönetici](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/download/v1.0.1/1-yonetici.mp4) | Ahmet Yılmaz | 3 dk 11 sn |
| [2. BT personeli](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/download/v1.0.1/2-bt-personeli.mp4) | Deniz Kurt | 3 dk 2 sn |
| [3. Çalışan](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/download/v1.0.1/3-calisan.mp4) | Kerem Erdoğan | 3 dk 3 sn |

**Aşamalar ve başlangıç zamanları**

| Yönetici | BT personeli | Çalışan |
|---|---|---|
| `00:02` Giriş | `00:02` Giriş | `00:02` Giriş |
| `00:13` Ana sayfa | `00:12` Genel arama | `00:12` Ana sayfa |
| `00:22` Kullanıcılar ve roller | `00:21` Talep kuyruğu | `00:21` Cihazlarım |
| `00:51` Kategori ve departman | `00:40` Atama ve durum akışı | `00:48` Zimmetlerim |
| `01:15` Cihaz yönetimi | `01:05` Bakım | `01:08` Taleplerim |
| `01:44` Zimmet yönetimi | `01:34` Zimmet, iade ve devir | `01:36` Yeni talep |
| `02:08` Raporlar | `02:06` Cihazlar ve QR | `02:08` Bildirimler ve hesap |
| `02:28` Denetim kaydı | `02:24` Yetki sınırları | `02:45` Yetki sınırları |
| `02:41` Yetki sınırları | `02:52` Çıkış | `02:54` Çıkış |
| `03:00` Çıkış |   |   |

## Mimari

```mermaid
flowchart LR
    subgraph APP["Flutter uygulaması (Android)"]
        S["screens/ ve widgets/"] --> P["providers/<br/>ekranın durumu"]
        P --> R["repositories/<br/>modülün API çağrıları"]
        R --> C["services/api_client<br/>Dio, token, hata çevirme"]
    end
    subgraph RENDER["Render"]
        F["Spring Security<br/>JWT ve rol denetimi"] --> K["Controller"] --> V["Service<br/>iş kuralları"] --> J["Repository"]
    end
    C -- "HTTPS + JSON<br/>Bearer token" --> F
    J --> D[("Neon<br/>PostgreSQL")]
```

- **Mobil:** Flutter, Dart; Provider, `go_router`, `dio`, `flutter_secure_storage`, `fl_chart`
- **Backend:** Java, Spring Boot REST API, JWT
- **Veritabanı:** PostgreSQL; bazı kurallar tetikleyicilerle veritabanında da korunur
- **Oturum:** token telefonda Android Keystore ile korunur. Parola değişince önceki token'lar geçersiz olur.

Ayrıntı: [docs/03](docs/03-technical-architecture.md)

Backend, aynı öğrencinin başka bir ders için geliştirdiği
[ITOps Manager](https://github.com/Aysun-Gozaydin/YDG3-ITOps-Manager) projesine dayanır.
`backend/` ve `database/` klasörleri o projenin
[`b4f72b9`](https://github.com/Aysun-Gozaydin/YDG3-ITOps-Manager/commit/b4f72b9fe39a2999651888bea1ba44f3995b0621)
commit'inden 2026-12-16'da kopyalandı; mobil için gereken değişiklikler bu kopyada yapıldı.

## PDD akışı

Her özellik şu sırayla geliştirildi: **gereksinim → modül dokümanı → prompt → kod → test**.

Bir özelliğin izi, QR ile cihaz bulma:

| Adım | Nerede? |
|---|---|
| Gereksinim | [docs/02](docs/02-functional-requirements.md): FR-62 ve kabul kriteri AC-16 |
| Modül dokümanı | [modules/assets.md](docs/modules/assets.md): FR-62, K9 |
| Prompt | [prompts/modules/assets/README.md](docs/prompts/modules/assets/README.md), Parça 5 |
| Kod | [`ba25dc7`](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/commit/ba25dc7): [`asset_scan_screen.dart`](lib/screens/assets/asset_scan_screen.dart) |
| Test | [`asset_scan_screen_test.dart`](test/screens/assets/asset_scan_screen_test.dart); emülatör denemesi E9 ve E10 |

- [Hocanın duyurusu](docs/00-hoca-duyurusu.md) · [Modül dokümanları](docs/modules/) · [Prompt'lar](docs/prompts/)
- [Prompt günlüğü](docs/prompts/PROMPT_JOURNAL.md): önemli prompt'lar, sonuçları ve çıkarılan dersler · [Prompt kayıt defteri](docs/prompts/PROMPT_LOG.md) · [Prompt standardı](docs/prompts/PROMPT_STANDARD.md)
- [Bağımsız denetim raporu](docs/reviews/2026-12-30-bagimsiz-denetim.md): projeyi ayrı bir yapay zekâ oturumu denetledi; bulgular ve her birinin sonucu raporun "Kapanış" bölümündedir

## Testler ve CI

| Tür | Sayı | Nerede çalışır? |
|---|---|---|
| Mobil: birim, provider, ekran, erişilebilirlik, golden | 1811 | Yerelde tamamı; CI'da 1619 (golden ve kontrast testleri yalnızca macOS'ta) |
| Backend: birim ve gerçek PostgreSQL ile entegrasyon | 252 | Yerelde ve CI'da |
| Uçtan uca (`integration_test/`) | Üç rol ve bir uçtan uca senaryo | Emülatörde, canlı sunucuyla |

Her push ve pull request'te GitHub Actions iki işi paralel çalıştırır: mobil (biçim, analiz, testler) ve backend (gerçek PostgreSQL ile
testler). Ayrıntı: [docs/03, "Sürekli entegrasyon"](docs/03-technical-architecture.md#sürekli-entegrasyon).

Golden (görüntü) testleri CI'da atlanır, çünkü yazılar Linux'ta macOS'takinden farklı çizilir. macOS'ta çalıştırmak için:
`flutter test test/golden`

## Bilinen kısıtlar

- **Sunucu uyur:** ücretsiz planda 15 dakika istek gelmezse durur. 15 Ocak 2027'ye kadar cron-job.org 5 dakikada bir istek atarak uyanık tutar; GitHub'daki `keep-awake.yml` yedektir, tek başına güvenilir çalışmadı. Uyanması 75 - 85 saniye ölçüldü; bir kez yaklaşık 13 dakika cevap vermedi.
- **Yalnızca Android.** iOS süre nedeniyle kapsam dışıdır.
- **Emülatörde denendi**, gerçek telefon ve tablette denenmedi.
- **İnternetsizken yalnızca okunur:** beş listenin son görülen kayıtları açılır; arama, filtre ve kayıt işlemleri kapalıdır.
- **Kapsam dışı:** arıza kaydı (FR-65, FR-66) ve form taslağı (FR-64). Gerekçeleri [docs/02](docs/02-functional-requirements.md)'dedir.
- **Örnek veride iz:** emekli cihaz `LT-0135`'in konum geçmişinde "Test Odasi" yazar. Geçmiş kayıtlar değiştirilemediği için bırakıldı.
- **Denenmeyenler** tek listede: [testing.md](docs/prompts/testing/testing.md)

## Backend kurulumu

Gereksinimler: Java 25, Maven 3.9+, PostgreSQL 14+ (yerelde 14.18 ile kuruldu).
Parola ve anahtarlar hiçbir dosyaya yazılmaz, yalnızca açık olan terminalde tanımlanır.

**1. Ortam değişkenleri** (zsh; `read -s` yazılanı ekranda göstermez)

```zsh
read -s "DB_PASSWORD?PostgreSQL parolası: "; echo
export DB_PASSWORD PGPASSWORD="$DB_PASSWORD"
export PGHOST=localhost PGPORT=5432 PGUSER=postgres
export JWT_SECRET="$(openssl rand -base64 48)"
```

**2. Veritabanları:** uygulama için `itops_mobile`, otomatik testler için `itops_mobile_test`

```zsh
for d in itops_mobile itops_mobile_test; do
  createdb -E UTF8 -T template0 $d
  for f in 01_schema 02_indexes 03_views 04_functions 05_triggers; do
    psql -v ON_ERROR_STOP=1 -d $d -f database/$f.sql
  done
done
```

**3. Örnek veri** (yalnızca `itops_mobile`)

Repoda kullanılabilir bir parola yoktur. Örnek hesapların parolasını kendin seçersin; aşağıdaki araç onu gizli okur ve yalnızca
BCrypt özetini verir. Özet de dosyaya yazılmaz.

```zsh
cd backend
mvn -q compile dependency:build-classpath -Dmdep.outputFile=target/cp.txt
java -cp "target/classes:$(cat target/cp.txt)" com.itops.manager.tools.PasswordHashTool
cd ..
read -s "DEMO_HASH?Yukarıda çıkan özeti yapıştır: "; echo
psql -v ON_ERROR_STOP=1 -d itops_mobile -f database/06_sample_data.sql
psql -v ON_ERROR_STOP=1 -v demo_hash="$DEMO_HASH" -d itops_mobile <<'SQL'
UPDATE users SET password_hash = :'demo_hash';
SQL
psql -v demo_hash="$DEMO_HASH" -d itops_mobile -f database/07_demo_data.sql
unset DEMO_HASH
```

`UPDATE` adımı gereklidir ve `07`'den **önce** çalışır: `06_sample_data.sql` içindeki dokuz hesap internette yaygın bir örnek özeti paylaşır,
hepsinin parolası değişir. `07_demo_data.sql` ise `ADMIN` hesabı açmaz.
Seçilen parolayla `ADMIN` olarak `ahmet.yilmaz@itops.local`, diğer roller için `deniz.kurt@itops.local` ve `kerem.erdogan@itops.local` kullanılır.

**4. Çalıştırma ve testler**

```zsh
cd backend
mvn spring-boot:run     # http://localhost:8080
mvn test                # yalnızca itops_mobile_test kullanılır, her test geri alınır
```

## Bulut kurulumu (Render + Neon)

Backend Render'da Docker ile (`backend/Dockerfile`), veritabanı Neon'da (PostgreSQL 18, Frankfurt, veritabanı adı `neondb`)
çalışır. Gizli değerler yalnızca Render'ın ortam değişkeni ekranına ve yerelde `~/.itops-env` dosyasına girilir; repoya yazılmaz.

| Render ortam değişkeni | Değer |
|---|---|
| `DB_URL` | `jdbc:postgresql://<neon-sunucu>/neondb?sslmode=verify-full&sslfactory=org.postgresql.ssl.DefaultJavaSSLFactory&channelBinding=require` |
| `DB_USERNAME` | Neon kullanıcı adı |
| `DB_PASSWORD` | Neon parolası |
| `JWT_SECRET` | En az 32 bayt rastgele değer (yerelden farklı) |
| `SPRING_DATASOURCE_HIKARI_MINIMUMIDLE` | `0`: kullanılmayan son bağlantı da kapanır, Neon uyuyabilir |
| `SPRING_DATASOURCE_HIKARI_IDLETIMEOUT` | `120000`: 2 dakika kullanılmayan bağlantı kapanır |

- `<neon-sunucu>`: Neon'un **doğrudan** adresi (`-pooler` içermeyen, `...eu-central-1.aws.neon.tech`).
- `sslmode=verify-full` + `DefaultJavaSSLFactory`: bağlantı şifrelenir, sunucu sertifikası ve adı Java'nın güven deposuyla
  doğrulanır. `sslmode=require` sertifikayı doğrulamadığı için kullanılmaz.
- `channelBinding=require`: Java sürücüsünün (pgjdbc) yazımıdır. Neon'un verdiği `channel_binding` yazımı sürücünün
  dokümanında yoktur, kullanılmaz.
- Şema yerelden `psql` ile yüklenir (Neon'un verdiği `postgresql://...` adresiyle, `01`-`05` sırayla). PostgreSQL 18,
  NOT NULL kurallarını da kısıt olarak saydığı için kısıt sayısı PostgreSQL 14'tekinden fazla görünür; şema aynıdır.

**Testler geçmeden deploy olmasın:** Render'da servis → **Settings** → **Auto-Deploy** → **After CI Checks Pass**. Seçilince Render, GitHub
Actions'ın bütün işleri yeşil olmadan yeni sürümü yayınlamaz ([Render dokümanı](https://render.com/docs/deploys)). Root Directory `backend`
olduğu için yalnızca bu klasör değişince deploy başlar.

## Mobil uygulamayı çalıştırma (geliştirici)

Gereksinim: Flutter 3.47 (Dart 3.13), Android Studio ile gelen Android SDK ve açık bir Android emülatörü ya da bağlı bir telefon. `flutter doctor` "Android toolchain" satırında sorun göstermemelidir.

```bash
git clone https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager.git   # teslim zip'i kullanılıyorsa gerekmez
cd MOBIL-ITOps-Manager
flutter pub get
flutter analyze                                # sorun çıkmamalı
flutter test --exclude-tags golden             # 1619 test; golden testleri yalnızca macOS'ta
flutter build apk --debug --dart-define-from-file=config/cloud.json   # build/app/outputs/flutter-apk/app-debug.apk
flutter run --dart-define-from-file=config/cloud.json
```

Sunucu adresi `config/cloud.json` dosyasındadır; bu ayar verilmezse uygulama "Sunucu adresi ayarlanmamış" der. Sunucu ücretsiz planda uyur:
ilk açılışta uyanması bir dakikayı aşabilir, uygulama bu sırada bekler ve geçen süreyi gösterir.

**İmzalı APK:** `zsh tool/create_release_key.sh` anahtarı repo dışında (`~/.itops-keys/`) oluşturur, parolayı gizli okur. Anahtar yoksa APK debug anahtarıyla imzalanır.

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=config/cloud.json
```
