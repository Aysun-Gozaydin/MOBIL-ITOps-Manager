# CLAUDE.md | ITOps Mobile (Mobil Yazılım Geliştirme dersi)

Her oturumda önce bu dosya okunur. Kararlar değişirse (kullanıcı onayıyla) burası güncellenir.

## Ders ve amaç
- Ders: Mobil Yazılım Geliştirme, dönem projesi. Hoca duyurusu: `docs/00-hoca-duyurusu.md` (gereksinimlerin ana kaynağı).
- Proje: ITOps Manager backend'ine (Spring Boot REST API, PostgreSQL, JWT, 3 rol) bağlanan Flutter mobil uygulaması.
- Repo: https://github.com/Aysun-Gozaydin/itops-manager-mobile
- Excel son tarihi: 10 Aralık 2026 Perşembe 23:59 (ad, açıklama, repo linki).

## Hocanın şartları (özet)
- Flutter + Dart, Android veya iOS'ta çalışır.
- En az 15 tablo/koleksiyon (backend şeması), en az 15 ekran.
- Online backend; mock/statik veri yok.
- Auth: kayıt, giriş, çıkış, oturum. Çoklu rol, rol bazlı menü, işlem bazında (CRUD) yetki; yetki backend'de de uygulanır.
- Loading / Error / Empty durumları, responsive tasarım.
- **PDD:** önce doküman, sonra prompt, sonra kod, sonra test. Kullanılan her prompt `docs/prompts/PROMPT_LOG.md`'ye yazılır. Doküman ile kod tutarlı tutulur.

## Klasörler
- Diğer dersler ayrı klasörlerde: `YMG3-ITOps-Manager` (web uygulaması/backend), `YDG-ITOps-Manager` (CI/CD, testler). Bu klasörde backend kodu yok, değiştirilmez.

## Çalışma kuralları
- Kod yazmadan önce ilgili doküman ve modül dosyası hazır ve kullanıcı onaylı olmalı.
- Açıklamalar Türkçe, kod/sınıf/değişken isimleri İngilizce.
- Adım adım ilerle, kullanıcı öğrenmek ve hocaya anlatmak istiyor.
- Gizli bilgi (token, parola, .env) commit edilmez.

## Mevcut durum (2026-12-06)
- Flutter iskeleti oluşturuldu (Flutter 3.47.5, Dart 3.13.4), repo açıldı.
- PDD doküman şablonları oluşturuldu (henüz boş).
- Açık konu: backend'in buluta deploy edilmesi (YDG'deki deploy adımıyla birlikte).
