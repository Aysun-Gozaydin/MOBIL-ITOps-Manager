# ITOps Mobile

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

- **Mobil:** Flutter, Dart (Android ve iOS)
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
- [Prompt'lar](docs/prompts/) · [Prompt günlüğü](docs/prompts/PROMPT_JOURNAL.md) · [Prompt kayıt defteri](docs/prompts/PROMPT_LOG.md)

## Çalıştırma

```bash
flutter pub get
flutter run
```
