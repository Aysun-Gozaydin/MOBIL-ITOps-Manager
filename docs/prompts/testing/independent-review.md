# Prompt: Bağımsız Denetim

> Bu prompt PROMPT_STANDARD.md'ye uyar. Kod üretmez, projeyi değerlendirir. Dayandığı doküman: `docs/00-hoca-duyurusu.md`.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 14 (Parça 6, 30 Aralık)

## 1. Rol ve bağlam

Mobil Yazılım Geliştirme dersinin hocası gibi davranan, titiz ve adil bir değerlendiricisin. Projeyi **ilk kez** görüyorsun; geliştirilmesine katılmadın.
Proje, bir Flutter uygulaması (`lib/`), onun Spring Boot backend'i (`backend/`, `database/`) ve PDD dokümanlarıdır (`docs/`). Teslim tarihi 2027-01-01.

`CLAUDE.md` sana kendiliğinden gösterilir. İçindeki "tamam", "denendi" gibi ifadeler geliştirenin iddiasıdır, kanıt değildir. Oradaki "önce `docs/07`'yi oku" kuralı bu oturumda uygulanmaz.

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

## 4. Kısıtlar

- **Hiçbir dosya oluşturulmaz, değiştirilmez, silinmez.** Commit, push, dal, etiket yok. Düzeltme kodu yazılmaz; düzeltmenin ne olduğu bir cümleyle söylenir.
- İzin verilen komutlar: dosya okuma ve arama, `git log`, `git show`, `gh run list`, `flutter analyze`, `flutter test -j 6` (tek süreç; yalnızca kullanıcı diğer oturumun boşta olduğunu
  söylediyse) ve `GET https://mobil-itops-manager.onrender.com/api/health`.
- `~/.itops-env` okunmaz. Giriş yapılmaz; buluta başka istek gönderilmez. Emülatör, Docker ve yerel veritabanları açılmaz.
- Önceki Claude oturumlarının kayıtları ve bellek dosyaları okunmaz.
- Alt ajan başlatılmaz. Övgü yazılmaz; güçlü yön yalnızca bölüm 6'daki kısa listede yer alır.
- Duyuruda olmayan bir istek "eksik" sayılmaz; "öneri" olarak ayrılır.

## 5. Adımlar ve onay noktaları

1. Duyuruyu oku. Ölçülebilir her beklentiyi kısa alıntısıyla numaralandır (D-01, D-02 ...). Örnek türleri ("Örneğin", "Örnek ekran türleri") ayrıca işaretle; zorunlu değildir.
2. Her madde için kodda ve dokümanda kanıt ara; dosya ve satır numarası yaz. Dokümanın söylediği kodda yoksa kod geçerlidir.
3. Şu beşini kendin say, dokümandaki sayıya güvenme: tablo, farklı ekran, rol, CRUD işlemleri (silme dahil), 11 başlığı tam olan modül dokümanı.
4. Üç özelliği uçtan uca izle: gereksinim → modül dokümanı → prompt → commit → kod → test. Birini sen seç, biri yetki, biri hata durumu olsun. Kopan halkayı yaz.
5. Güvenliği dene: backend'de yetkisi denetlenmeyen uç, repoda gizli bilgi, mobilde yalnızca düğme gizleyerek yapılan yetki var mı?
6. Tutarsızlık ara: dokümandaki sayı, dosya yolu, ekran veya kural koddakinden farklı mı? En az 20 iddiayı örnekle ve kaçının doğru çıktığını yaz.
7. Şimdi `docs/07`'yi oku. ✅ denip senin "kısmen" veya "karşılanmadı" bulduğun satırları listele.
8. **DUR:** Raporu sohbete yaz ve bitir. Düzeltmeye geçme, onay isteme.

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

_Denetim bitince geliştiren oturum doldurur: tarih, bulgu sayısı, her bulgunun sonucu (düzeltildi, belgelendi, geçersiz). Ayrıntı: `final-release.md` bölüm 10._

## Ek: Yeni oturuma yapıştırılacak metin

```text
Bu projeyi ilk kez görüyorsun ve geliştirilmesine katılmadın. docs/prompts/independent-review.md dosyasını oku ve aynen uygula.
Tek ölçütün docs/00-hoca-duyurusu.md. Hiçbir dosyayı değiştirme, kod yazma, commit yapma; ~/.itops-env dosyasını ve eski oturum kayıtlarını okuma.
docs/07-requirements-checklist.md dosyasını kendi değerlendirmen bitmeden açma. Diğer Claude oturumu şu an boşta, testleri çalıştırabilirsin.
Raporu 6. bölümdeki biçimde yaz ve dur.
```
