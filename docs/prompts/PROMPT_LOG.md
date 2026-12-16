# Prompt Kayıt Defteri

> Hocanın şartı: hangi aşamada, hangi prompt'un verildiği ve sonucu takip edilebilir olmalı.
> Her prompt kullanımı buraya bir satır olarak eklenir. Sohbette verilen kısa talimatlar da özetlenerek yazılır.

| # | Tarih | Prompt dosyası | Dayandığı dokümanlar | Üretilen / değişen dosyalar | Sonuç (çalıştı mı, düzeltme gerekti mi) |
|---|---|---|---|---|---|
| 1 | 2026-12-16 | Sohbet (özet): sistemi ve hocanın isterlerini anla, adım adım ne yapılacağını söyle | `00` | `07-requirements-checklist.md`, `CLAUDE.md` | 25 ister ve 15 adımlık plan çıktı. Backend incelemesinde 4 eksik bulundu (E1-E4). |
| 2 | 2026-12-16 | Sohbet (özet): kararlar (Spring Boot, yalnızca bu repo, 3 hafta) | `00`, `07` | `README.md`, `CLAUDE.md`, `07`, `.gitignore`, `pubspec.yaml`, `AndroidManifest.xml` | Adım 0 tamamlandı. Uygulama henüz çalıştırılıp denenmedi. |
| 3 | 2026-12-16 | Sohbet (özet): Adım 0 commitlendi, Adım 1 dokümanlarını hazırla | `00`, `07`, backend kaynak kodu | `01-project-overview.md`, `02-functional-requirements.md` | 54 FR, 8 NFR, 15 kabul kriteri yazıldı. Onaylandı. |
| 4 | 2026-12-16 | Sohbet (özet): önemli prompt'lar için günlük tut | `00`, `PROMPT_LOG.md` | `PROMPT_JOURNAL.md`, `CLAUDE.md`, `README.md` | Günlük ilk iki kayıtla açıldı. Ayrıntı: Kayıt 2. |
| 5 | 2026-12-16 | Sohbet (özet): Adım 2'ye geç (veritabanı ve yetki dokümanları) | `02`, backend şeması ve `SecurityConfig` | `04-database-design.md`, `06-authentication-authorization.md` | Şema test veritabanına kuruldu, 22 tablo oradan çıkarıldı. Silinen hatırlatma bildiriminin yeniden oluştuğu görüldü ve dokümana yazıldı. Yetki tablosu koddan çıkarıldı, çalıştırılarak denenmedi. |
| 6 | 2026-12-16 | Sohbet (özet): Adım 2 kararları soru olarak soruldu ve cevaplandı | `04`, `06` | `02`, `04`, `06`, `07` | Öneri değişti: yorumu yalnızca yazan değil, `ADMIN` de silebilecek. Oturum 8 saat; hatırlatma yeniden gelecek. |
| 7 | 2026-12-16 | Sohbet (özet): Adım 3; önce seçenekli sorular, sonra `03`, `05` ve modül başlığı; çelişkide karar verme, sor | `01`, `02`, `04`, `06`, `07`, backend hata sınıfları | `03-technical-architecture.md`, `05-ui-ux-guidelines.md`, `modules/*.md`, `07`, `CLAUDE.md` | 4 karar soruyla alındı (indigo, alt menü, Provider, go_router). Hata biçimi backend kaynak kodundan doğrulandı. 21 ekran FR'lerle eşlendi. Kullanıcı iki düzeltme yaptı (AC-10, hatırlatma silme notu). Onaylandı; kod yazılmadı, denenmedi. |
