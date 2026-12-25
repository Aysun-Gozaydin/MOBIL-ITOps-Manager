# İster Kontrol Listesi ve Yol Haritası

> Projeye her devam edildiğinde önce bu dosya okunur, adım bitince güncellenir.
> Kaynak: `docs/00-hoca-duyurusu.md`. Bir ister yalnızca **çalıştığı denenmişse** ✅ olur.

**Durum işaretleri:** ⬜ başlanmadı · 🔶 kısmen / hazır ama mobilde denenmedi · ✅ tamam ve denendi

**Son güncelleme:** 2026-12-25 · **Sıradaki adım:** Adım 7 (navigasyon, rol bazlı menü, dashboard), önce `modules/dashboard.md`

## 1. İsterler

| No | İster | Duyuru bölümü | Durum | Not / kanıt |
|---|---|---|---|---|
| R01 | Flutter + Dart ile mobil uygulama | 1 | 🔶 | Flutter temeli ve Auth modülü emülatörde çalışıyor (2026-12-25). Diğer modül ekranları yok |
| R02 | En az 15 anlamlı, ilişkili tablo | 2.1 | 🔶 | 22 tablo, `04-database-design.md`. Şema test veritabanına hatasız kuruldu |
| R03 | CRUD işlemleri (silme dahil) online | 2.1, 2.3 | 🔶 | Backend'e iki DELETE ucu eklendi ve testlendi (yorum, bildirim; E1). Mobilden denenmedi |
| R04 | Veri modelinin PDD dokümanında tanımı | 2.1 | ✅ | `04-database-design.md` |
| R05 | En az 15 farklı ekran | 2.2 | 🔶 | 21 ekran tanımlı (`05`); 3'ü yazıldı: giriş, kayıt, parola değiştirme |
| R06 | Anlamlı navigasyon akışı | 2.2 | 🔶 | Akış şeması `05`'te. `go_router` ile açılış, giriş, kayıt, parola ve geçici ana sayfa bağlandı; menü Adım 7'de |
| R07 | Loading / Error / Empty durumları | 2.2 | 🔶 | `AsyncView` + `StatusMessage` yazıldı, dört durum widget testiyle denendi. Emülatörde yalnızca açılış ekranının bekleme ve uyanma durumları görüldü (2026-12-22) |
| R08 | Responsive tasarım, UX ve görsel kalite | 2.2 | 🔶 | 360 / 800 dp, renk ve yazı kuralları `05`'te; denenmedi |
| R09 | Online backend, mock/statik veri yok | 2.3 | 🔶 | Backend canlıda: `https://mobil-itops-manager.onrender.com` (Render, Docker) + Neon PostgreSQL 18.7 (Frankfurt), demo veriyle. Dışarıdan denendi (2026-12-18). Mobil uygulama emülatörden bağlandı, sağlık cevabını (`neondb`, 18.7, 10/60/7) ekranda gösterdi (2026-12-22, `docs/screenshots/`) |
| R10 | Güvenli iletişim | 2.3 | 🔶 | Canlıda denendi (2026-12-18): HTTPS sertifikası geçerli, `http://` → 301 `https://`; tokensız ve bozuk token 401. Backend → Neon: `sslmode=verify-full` + `channelBinding=require`. Mobil: buluta HTTPS ile bağlandı (2026-12-22); release'de yalnızca HTTPS (`AppConfig`, birim testi), HTTP izni yalnızca debug manifest'inde |
| R11 | Kayıt, giriş, çıkış | 2.4 | ✅ | Emülatörde bulutla denendi (2026-12-25): üç rolle giriş, hatalı parola, kayıt başvurusu, onaysız girişin reddi, çıkış |
| R12 | Oturum yönetimi, kimlik bilgisinin güvenli saklanması | 2.4 | 🔶 | Token `flutter_secure_storage`'da; uygulama kapanıp açılınca oturum sürdü, internetsiz açılışta silinmedi, çıkışta silindi (emülatör, 2026-12-25). 8 saatlik sürenin dolması yalnızca otomatik testle denendi |
| R13 | Korumalı ekranlara yetkisiz erişimin engellenmesi | 2.4 | 🔶 | `redirect` kuralları yazıldı, tablonun her satırı testli; çıkıştan sonra açılışta giriş ekranı geldi (2026-12-25). Rol bazlı rota kontrolü Adım 7'de |
| R14 | Ekran/modül ve CRUD bazında yetki | 2.4, 2.5 | 🔶 | Yetki tablosu `06-authentication-authorization.md`; mobilde uygulanmadı |
| R15 | Yetkinin backend'de de uygulanması | 2.4 | 🔶 | `06`'daki 46 satır üç rolle testlendi (`PermissionMatrixIntegrationTest`, 2026-12-18). Canlıda denendi (2026-12-18): tokensız/bozuk token 401; üç rolle 18/18 (7 izinli 200, 8 rol reddi 403, "Kendi": kendi talebi 200, başkasınınki 403). Mobilden denenmedi |
| R16 | Çoklu rol, role göre farklı menü/ekran | 2.5 | 🔶 | Backend'de `ADMIN`, `IT_STAFF`, `EMPLOYEE`; mobil menü yok |
| R17 | Rol/yetki yönetiminin merkezi olması | 2.5 | 🔶 | `lib/core/permissions.dart` yazıldı: 40 işlem, `can(rol, işlem)`; `docs/06` tablosuyla testli (2026-12-22). Ekranlarda henüz kullanılmadı |
| R18 | Android veya iOS'ta sorunsuz çalışma | 2.6 | 🔶 | Android emülatöründe (Pixel 8, API 36) açıldı ve buluta bağlandı (2026-12-22). Hedef Android (2026-12-22 kararı). iOS yalnızca disk yeri açılırsa projenin sonunda bir kez denenecek (Xcode kurulu değil) |
| R19 | Kapsamlı PDD dokümantasyonu | 3 | 🔶 | `01`-`06` onaylandı; modül dokümanları Adım 6-13'te doldurulacak |
| R20 | Her modül dokümanında 11 başlık | 3 | 🔶 | `auth.md` dolu ve onaylı (2026-12-25); kalan 9 şablonda 11 başlık var, içerikleri boş |
| R21 | Prompt'ların kaydı ve izlenebilirliği | 3, 7 | 🔶 | `prompts/PROMPT_LOG.md` 13 satır; `project-setup.md`, `api-client.md`, `authentication.md` sonuçlarıyla dolu |
| R22 | Gereksinim → prompt → kod → test izi | 3 | 🔶 | Adım 5'ten itibaren her commit mesajında FR/NFR numarası var; testlerde de geçiyor (örnek: FR-07, NFR-05) |
| R23 | Üretilen kodun incelenmesi ve test edilmesi | 4, 7 | 🔶 | Backend: 228 test geçti (2026-12-18). Mobil: 146 birim + widget testi geçti, `flutter analyze` 0 sorun (2026-12-25). Rol senaryoları sonra |
| R24 | Doküman ile kodun tutarlı kalması | 7 | ⬜ | Her adımın son kontrolü |
| R25 | Excel'e ad, açıklama, GitHub linki (10 Aralık 23:59) | 7 | ✅ | Kullanıcı girdiğini söyledi (2026-12-16) |

Commit geçmişi duyuruda yazmıyor, hocanın ayrıca bakacağı söylendi: her küçük adım yapıldığı gün,
kendi commit'iyle gönderilir; tarih değiştirilmez.

## 2. Backend'de bulunan eksikler

İnceleme: `YDG3-ITOps-Manager` deposundaki backend, 2026-12-16.

- ✅ **E1 Silme yok** (düzeltildi: FR-33 yorum silme, FR-44 bildirim silme): Kayıtlar pasifleştiriliyor, DELETE ucu yok. İster için en az bir gerçek silme gerekir
  (öneri: kullanıcının kendi bildirimini veya yorumunu silmesi). Zimmet/cihaz geçmişi silinmez kalır.
- ✅ **E2 Kayıt** (düzeltildi: cevap FR-03 cümlesi, durum ekranda anlatılacak): E-posta çalışan tablosunda yoksa kayıt sessizce hiçbir şey yapmıyor ama "başvuru alındı" dönüyor.
  Varsa hesap `PENDING` açılıyor ve Admin onayı bekliyor. Mobil ekran bunu açıkça anlatmalı.
- ✅ **E3 Oturum** (düzeltildi: 8 saat): Token 30 dakika geçerli, yenileme (refresh token) yok. Mobil için kısa.
- ✅ **E4 Dağıtım** (düzeltildi: `backend/Dockerfile`, Render + Neon; kurulum README'de): Dockerfile ve bulut ayarı yoktu.

## 3. Planlanan ekranlar (21)

1 Giriş · 2 Kayıt · 3 Parola değiştirme · 4 Dashboard (role göre) · 5 Cihaz listesi (arama/filtre) · 6 Cihaz detayı ·
7 Cihaz ekle/düzenle · 8 Zimmet listesi · 9 Zimmet detayı ve teslim onayı · 10 Zimmet ver/iade/devir · 11 Talep listesi ·
12 Talep detayı ve yorumlar · 13 Yeni talep · 14 Bakım listesi · 15 Bakım detayı/formu · 16 Bildirimler · 17 Raporlar ·
18 Kullanıcı listesi · 19 Kullanıcı detayı ve rol değiştirme · 20 Profil · 21 Ayarlar

## 4. Yol haritası

Teslim 2027-01-06 civarı varsayılarak: **1. hafta** (16-22 Aralık) Adım 0-5 · **2. hafta** (23-29 Aralık) Adım 6-10 ·
**3. hafta** (30 Aralık - 5 Ocak) Adım 11-14. Gecikirse önce ekstra ekranlar kısılır, en az 15 ekran korunur.

| Adım | İş | İlgili isterler | Durum |
|---|---|---|---|
| 0 | Açık kararlar; README, `CLAUDE.md` linki, `macos/` ve Android internet izni temizliği | R01 | ✅ |
| 1 | `01` genel bakış + `02` fonksiyonel gereksinimler (FR-01...) | R19, R22 | ✅ |
| 2 | `04` veritabanı + `06` yetki tablosu | R02, R04, R14 | ✅ |
| 3 | `03` mimari + `05` UI/UX ve ekran akışı | R06-R08, R17 | ✅ |
| 4a | Backend'i bu repoya kopyalama, E1-E3'ü yerelde düzeltme, yetki tablosunu üç rolle doğrulama | R03, R15 | ✅ |
| 4b | Backend'i buluta alma (E4) | R09, R10 | ✅ Canlı (Render + Neon), üç rolle denendi, geçici loglar kaldırıldı, uyanma 75,7 sn ölçüldü (2026-12-22); mobil bekleme sınırı 120 sn |
| 5 | Flutter temeli: tema, API istemcisi, ortak widget'lar | R01, R07 | ✅ 7 commit, 85 test; emülatörde bulut backend'ine bağlandı, uyanma mesajı ve sağlık cevabı görüldü (2026-12-22) |
| 6 | Auth modülü | R11-R13 | ✅ 146 test; emülatörde bulutla üç rolle denendi (2026-12-25). Denenmeyenler: `prompts/authentication.md` |
| 7 | Navigasyon, rol bazlı menü, dashboard | R06, R16, R17 | ⬜ |
| 8 | Cihazlar | R03, R05, R14 | ⬜ |
| 9 | Destek talepleri | R03, R05, R14 | ⬜ |
| 10 | Zimmet | R05, R14 | ⬜ |
| 11 | Bildirim, profil, ayarlar | R03, R05 | ⬜ |
| 12 | Bakım ve raporlar | R05 | ⬜ |
| 13 | Kullanıcı ve rol yönetimi | R05, R16 | ⬜ |
| 14 | Rol senaryoları, gerçek cihaz denemesi, son doküman kontrolü, sunum | R08, R18, R23, R24 | ⬜ |

**Adım 6-13'te her modülün döngüsü:** modül dokümanı → kullanıcı onayı → prompt dosyası → kod → inceleme ve test →
`PROMPT_LOG` satırı → bu listenin güncellenmesi.

## 5. Kararlar (2026-12-16)

- Backend: mevcut Spring Boot + PostgreSQL.
- Backend kodu bu repoya `backend/` olarak kopyalanır; diğer derslerin klasör ve repolarına dokunulmaz.
- Platform (2026-12-22): şimdilik yalnızca Android, emülatörde; duyuruya göre biri yeterli. iOS yer açılırsa sonda bir kez.
- Oturum 8 saat sürer, refresh token yok.
- Yorumu yazan kişi ve `ADMIN` silebilir; kapalı talepte silinemez.
- Silinen hatırlatma bildirimi, iş hâlâ bekliyorsa günlük kontrolde yeniden oluşur.
- Mobil: Provider + ChangeNotifier, `go_router`, `dio`, Material 3, indigo tohum renk, alt menü (tablette yan ray).
- Teslim: yaklaşık 3 hafta sonra. [ ] Kesin gün hocadan teyit edilecek.
