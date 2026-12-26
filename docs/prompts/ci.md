# Prompt: Sürekli Entegrasyon (GitHub Actions)

> Bu prompt PROMPT_STANDARD.md'ye uyar. Dayandığı doküman: `docs/03-technical-architecture.md` "Sürekli entegrasyon". Bu bir
> uygulama modülü olmadığı için ayrı modül dokümanı yoktur.

**Durum:** Onaylandı · **Tarih:** 2026-12-26 · **Adım:** 9 (ilk bölüm)

## 1. Rol ve bağlam

Kıdemli bir DevOps ve Flutter geliştiricisi olarak çalışıyorsun. Adım 8.5 bitti. Mobilde 498 test var, 24'ü yalnızca macOS'ta
denetlenen golden testidir. Backend'de 228 test var ve gerçek PostgreSQL ister. Repo herkese açıktır, CI henüz yoktur; testler yalnızca
geliştiricinin Mac'inde çalışıyor.

## 2. Amaç

Her push ve pull request'te kodun temiz bir makinede otomatik denetlenmesi ve sonucun README'de görünmesi.

- **FR:** yok (kullanıcıya görünen bir özellik değil)
- **AC:** yok; ölçütler bölüm 7'deki C1 - C7
- **R:** R23, R24

## 3. Girdiler

| Kaynak | Kullanılacak kısım |
|---|---|
| `CLAUDE.md` | Çalışma kuralları |
| `docs/03-technical-architecture.md` | "Sürekli entegrasyon" |
| `docs/modules/design-system.md` | Golden testlerinin GitHub'da neden atlandığı |
| `dart_test.yaml`, `pubspec.yaml`, `pubspec.lock` | `golden` etiketi, Dart sürümü, kilitli paketler |
| `backend/pom.xml`, `application.properties`, `application-test.properties` | Java sürümü, `DB_PASSWORD`, `JWT_SECRET`, test veritabanının adresi |
| `README.md` "Backend kurulumu" | Şema dosyalarının sırası |
| Kullanılan action'ların GitHub sayfası | Güncel sürüm ve commit kimliği |

Kaynakta bulunmayan bilgi tahmin edilmez, sorulur.

## 4. Kısıtlar

- `backend/`, `database/` ve `lib/` değişmez. Test silinmez, atlanmaz, beklentisi gevşetilmez; tek istisna golden etiketidir.
- GitHub secret'ı tanımlanmaz. Neon, Render, demo hesabı bilgisi ve gerçek parola dosyada geçmez.
- Klasöre göre süzme (`paths`) kullanılmaz; her push'ta iki iş de çalışır.
- APK üretimi, yayınlama ve emülatör testi bu işte yapılmaz (Adım 14b).
- Yerelde geçip CI'da kalan test, atlanarak değil nedeni bulunarak düzeltilir. Düzeltme `backend/` veya `lib/` değişikliği
  gerektirirse **DUR** ve sor.

## 5. Adımlar ve onay noktaları

1. **DUR 1:** `docs/03` bölümünü ve bu prompt'u göster, onay bekle.
2. **Parça 1: İş akışı (R23):** `.github/workflows/ci.yml`; mobil ve backend işi, paralel. Dosyayı push'tan önce yerelde denetle.
3. **Parça 2: İlk çalışma:** push'la, `gh run watch` ile izle. Kırmızıysa günlüğü oku, nedenini yaz, düzelt.
4. **Parça 3: Rozet ve kanıt (R24):** README rozeti, `docs/07` R23 kanıtı, bu dosyanın 10. bölümü, `PROMPT_LOG.md`.
5. **DUR 2:** Özeti göster. Adım 9'un talepler bölümüne geçme.

## 6. Beklenen çıktı biçimi

| Parça | Dosyalar |
|---|---|
| 1 | `.github/workflows/ci.yml` |
| 3 | `README.md`, `docs/03-technical-architecture.md`, `docs/07-requirements-checklist.md`, `docs/prompts/ci.md`, `docs/prompts/PROMPT_LOG.md` |

Sohbette gösterilecekler: iki işin sonucu ve süresi, çalışan test sayıları, çalışmanın bağlantısı, varsa düzeltilen hatalar.

## 7. Kabul kriterleri ve test planı

| No | Kriter | Nasıl denenir? |
|---|---|---|
| C1 | İki iş de yeşil ve aynı anda başlıyor | GitHub'daki çalışma |
| C2 | Mobil işinde 474, backend işinde 228 test çalışıyor; atlanan başka test yok | İş günlüğündeki sayılar |
| C3 | Biçimi bozuk dosya veya kalan test işi kırmızı yapıyor | Aynı komutlar yerelde bozuk bir dosyayla çalıştırılır, hata kodu görülür |
| C4 | Yalnızca doküman değişen push'ta da iki iş çalışıyor | Parça 3'ün commit'i |
| C5 | Dosyada gerçek parola, adres veya `secrets.` yok | Arama |
| C6 | Rozet `main` dalını gösteriyor ve yeşil | README'nin GitHub'daki hali |
| C7 | İkinci çalışma önbellekten yararlanıyor | İki çalışmanın süresi |

Emülatör denemesi yoktur: uygulama kodu değişmez.

## 8. Öz denetim listesi

Her maddeye evet / hayır ve kanıt yazılır.

- [ ] İki iş de yeşil mi?
- [ ] Rozet README'de doğru dalı gösteriyor mu?
- [ ] Workflow dosyasında gerçek bir parola veya adres var mı? (Olmamalı)
- [ ] Çalışan test sayıları yereldekilerle aynı mı?
- [ ] `git diff` içinde `backend/`, `database/`, `lib/` veya `test/` var mı? (Olmamalı)
- [ ] Doküman ile workflow aynı mı?

## 9. Bilinen riskler

| Risk | Etkisi | Önlemi |
|---|---|---|
| GitHub makinesi UTC'dedir, bu Mac +03'tedir | Saat ve tarih testleri yalnızca CI'da kalır | Mobil testler yerelde UTC ile denendi (474 geçti); backend'de çıkarsa nedeni bulunur |
| Linux'ta Türkçe sıralama Mac'ten farklı olabilir | Sıralama sınayan backend testi kalır | Konteynerin dil ayarı incelenir; test gevşetilmez |
| Konteyner hazır olmadan şema yüklenir | İş rastgele kırmızı olur | Sağlık kontrolü (`pg_isready`) |
| Üçüncü taraf action'ın kodu değişir | Güvenlik açığı | Commit kimliğiyle sabitleme, yalnızca okuma yetkisi |
| CI kırmızıyken Render deploy eder | Bozuk backend canlıya çıkar | Testler push'tan önce yerelde de çalıştırılır |

## 10. Sonuç ve sapmalar

- **Tarih ve commit'ler:** 2026-12-26. `10c975c` (iş akışı) ve sonraki commit (rozet, kanıtlar).
- **Test sonucu:** iki iş de yeşil; mobil 474, backend 228 test, atlanan başka test yok.
  [İlk çalışma](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/runs/51957589554) ·
  [ikinci çalışma](https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/actions/runs/51958516111)
- **Kriterler:** C1 - C7 sağlandı. C3 yerelde bozuk bir dosya ve kalan bir testle denendi, ikisi de hata kodu verdi. C4 yalnızca doküman
  değişen push'ta görüldü. C7: mobil iş 3 dk 35 sn'den 2 dk 7 sn'ye, backend işi 2 dk 14 sn'den 2 dk 4 sn'ye indi.
- **Sapmalar:** Render'ın CI'ı bekleyen deploy ayarı kullanıcının isteğiyle araştırıldı ve README'ye eklendi.
- **Bulunan sorun:** ilk denemede backend işi testlere başlamadan kaldı; Maven Central, GitHub makinesinin isteklerini sınırladı
  (HTTP 429). Aynı kod yeniden çalıştırılınca geçti. Beklenen saat ve Türkçe sıralama sorunları çıkmadı.
- **Öz denetim cevapları:**
  - İki iş de yeşil mi? Evet.
  - Rozet doğru dalı gösteriyor mu? Evet, `main`; görüntüsünde "passing" yazıyor.
  - Workflow'da gerçek parola veya adres var mı? Hayır; `secrets.`, Neon ve Render araması 0 sonuç verdi.
  - Test sayıları yereldekilerle aynı mı? Evet (498 eksi 24 golden; 228).
  - `backend/`, `database/`, `lib/` veya `test/` değişti mi? Hayır.
  - Doküman ile workflow aynı mı? Evet.
- **Denenmeyenler:** pull request ile tetikleme (yalnızca push denendi); Render'da deploy'un CI'ı beklemesi (ayarı kullanıcı açacak).
- **Güncellenen dokümanlar:** `README.md`, `03`, `07`, `CLAUDE.md`, `PROMPT_LOG.md`.
