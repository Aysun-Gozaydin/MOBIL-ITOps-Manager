# ITOps Mobile

[![CI](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/workflows/ci.yml?query=branch%3Amain)

Kurumların IT cihazlarını, zimmetlerini, destek taleplerini ve bakımlarını telefondan yönetmek için geliştirilen Flutter uygulaması.
Mobil Yazılım Geliştirme dersinin dönem projesidir ve **PDD (Prompt Driven Development)** yaklaşımıyla geliştirilir.

> **Durum:** Geliştirme aşamasında. Güncel durum: [İster kontrol listesi](docs/07-requirements-checklist.md)

## Roller

| Rol | Özet |
|---|---|
| `ADMIN` | Kullanıcı, rol, cihaz, zimmet, talep ve rapor yönetimi |
| `IT_STAFF` | Cihaz, zimmet, destek talebi ve bakım işlemleri |
| `EMPLOYEE` | Kendi cihazları, zimmet onayı ve kendi destek talepleri |

## Teknolojiler

- **Mobil:** Flutter, Dart (Android)
- **Backend:** Java, Spring Boot REST API, JWT
- **Veritabanı:** PostgreSQL

Backend, aynı öğrencinin başka bir ders için geliştirdiği
[ITOps Manager](https://github.com/Aysun-Gozaydin/YDG3-ITOps-Manager) projesine dayanır.
`backend/` ve `database/` klasörleri o projenin
[`b4f72b9`](https://github.com/Aysun-Gozaydin/YDG3-ITOps-Manager/commit/b4f72b9fe39a2999651888bea1ba44f3995b0621)
commit'inden 2026-12-16'da kopyalandı; mobil için gereken değişiklikler bu kopyada yapılır.

## PDD dokümanları

Her özellik şu sırayla geliştirilir: gereksinim → modül dokümanı → prompt → kod → test.

- [Hocanın duyurusu](docs/00-hoca-duyurusu.md)
- [Analiz ve tasarım dokümanları](docs/)
- [Modül dokümanları](docs/modules/)
- [Prompt'lar](docs/prompts/) · [Prompt standardı](docs/prompts/PROMPT_STANDARD.md) · [Prompt günlüğü](docs/prompts/PROMPT_JOURNAL.md) · [Prompt kayıt defteri](docs/prompts/PROMPT_LOG.md)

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

**3. Örnek ve demo veri** (yalnızca `itops_mobile`)

Repoda kullanılabilir bir demo parolası yoktur. Demo parolasını kendin seçersin; aşağıdaki araç onu gizli okur ve yalnızca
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
Seçilen parolayla `ADMIN` olarak `ahmet.yilmaz@itops.local`, diğer roller için `@demo.itops.local` uzantılı hesaplar kullanılır.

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

## Mobil uygulamayı çalıştırma

Gereksinim: Flutter 3.47 ve açık bir Android emülatörü ya da bağlı bir telefon.

```bash
flutter pub get
flutter run --dart-define-from-file=config/cloud.json
```

Sunucu adresi `config/cloud.json` dosyasındadır; bu ayar verilmezse uygulama "Sunucu adresi ayarlanmamış" der. Sunucu ücretsiz planda uyur:
ilk açılışta uyanması bir dakikayı aşabilir, uygulama bu sırada bekler ve geçen süreyi gösterir.

### Kayıt akışını deneme

Kayıt herkese açık değildir: yalnızca kurumda kayıtlı olup henüz hesabı olmayan bir çalışan başvurabilir. Bunu denemek için bulutta iki demo çalışan hazırdır:

- `kayit.demo2@itops.local`
- `kayit.demo3@itops.local`

1. Giriş ekranından kayıt ekranını açın, bu adreslerden birini ve kendi seçtiğiniz bir parolayı (en az 8 karakter) yazın.
2. Uygulama "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz." der. Bu cümle her adreste aynıdır; hangi e-postanın kayıtlı olduğu belli edilmez.
3. Onaydan önce giriş yapmayı deneyin: reddedilir.
4. Yönetici hesabıyla (`ahmet.yilmaz@itops.local`) girin: **Diğer → Kullanıcılar** listesinde başvuru "Onay bekliyor" olarak en üsttedir. Açıp onaylayın.
5. Çıkış yapıp 1. adımdaki adres ve parolayla girin: çalışan menüsü açılır.

Her adres **bir kez** kullanılabilir, çünkü hesaplar silinmez. Başvuru "Onay bekliyor" olarak çıkmıyorsa o adres daha önce kullanılmıştır, sıradakini deneyin.
Aynı akış 2026-12-31'de üçüncü bir demo çalışanla (`kayit.demo1@itops.local`) bulutta baştan sona denendi; o adres artık kullanılmıştır.
Yönetici parolası repoda yoktur, teslimle birlikte ayrıca iletilir.

## Otomatik denetim (CI)

Her push ve pull request'te GitHub Actions iki işi paralel çalıştırır: mobil (biçim, analiz, testler) ve backend (gerçek PostgreSQL ile
testler). Ayrıntı: [docs/03, "Sürekli entegrasyon"](docs/03-technical-architecture.md#sürekli-entegrasyon).

Golden (görüntü) testleri CI'da atlanır, çünkü yazılar Linux'ta macOS'takinden farklı çizilir. macOS'ta çalıştırmak için:
`flutter test test/golden`
