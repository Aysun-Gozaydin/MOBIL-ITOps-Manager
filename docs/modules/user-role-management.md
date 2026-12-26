# Modül: Kullanıcı ve Rol Yönetimi

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Taslak (Adım 13'te doldurulacak; aşağıda yalnızca önceden bilinenler yazılı)

Adım 13'ün tamamını kapsar: kullanıcı ve rol yönetimi, kategori ve departman yönetimi, denetim kaydı (FR-48 - FR-52, FR-55 - FR-61).

## Amaç ve kapsam

_Doldurulacak._

## Veri modelleri

_Doldurulacak._

## Kullanılan tablolar

_Doldurulacak._

## Ekranlar ve davranışları

_Doldurulacak._

**Genel arama (karar 2026-12-26, ekran 34, `/search`, FR-71).** `ADMIN` ve `IT_STAFF` ana sayfasındaki arama ikonundan açılır. Yeni uç
yoktur; mevcut `q` parametreleri kullanılır (`*QueryRepository` kodundan okundu).

| Grup | Uç | `q` nerede arar? | Dokununca |
|---|---|---|---|
| Cihazlar | `GET /assets` | Demirbaş no, marka, model, seri no, kullanan kişi | `/assets/:id` |
| Talepler | `GET /tickets` | Başlık, talep no (`#12` de olur), açan kişi, demirbaş no | `/tickets/:id` |
| Zimmetler | `GET /assignments` | Demirbaş no, marka, model, çalışan adı | `/assignments/:id` |
| Bakımlar | `GET /maintenance` | Demirbaş no, açıklama, servis firması | `/maintenance/:id` |

- En az 2 karakterde, yazma durduktan 400 ms sonra aranır (cihaz listesiyle aynı süre). Yeni arama başlayınca eskisinin geç gelen
  cevabı gösterilmez.
- Dört istek birlikte gider, her gruptan ilk 5 kayıt (`size=5`) ve toplam sayı gösterilir. "Tümünü gör" ilgili listeyi aynı metinle açar.
- Bir grubun isteği hata verirse yalnızca o grupta "Tekrar dene" çıkar. Hepsi boşsa "Aramanızla eşleşen kayıt yok".
- Kullanıcılar aranmaz: `GET /users` arama parametresi almaz ve backend bu iş için değiştirilmez.
- Yetki `assetListAll`; `EMPLOYEE` `/search` adresinde ana sayfaya yönlenir (AC-28).
- Test: dört doğru istek, geç cevap, tek grubun hatası, boş sonuç, üç rolün erişimi.

## İş kuralları

_Doldurulacak._

**Bilinen eksik (denetim kaydı ekranı):** Backend departman ekleme, güncelleme ve pasife alma işlemlerini ve parola değişikliğini
`audit_logs` tablosuna **yazmıyor** (2026-12-25, `DepartmentService` ve `AuthService.changePassword` okundu). Bu yüzden ekranda
görünmezler. Kategori, kullanıcı, rol, cihaz, zimmet, talep ve bakım işlemleri yazılır. Ekran, kaydın eksiksiz olduğunu söylemez.

## API uç noktaları

_Doldurulacak._

## Yetkilendirme

_Doldurulacak._

## Hata yönetimi ve validasyon

_Doldurulacak._

## Diğer modüllerle ilişkiler

_Doldurulacak._

## Test senaryoları

_Doldurulacak._

## Kodlama standartları ve mimari kurallar

_Doldurulacak._ Genel kurallar: `03-technical-architecture.md`. Burada yalnızca bu modüle özel ek kurallar yazılır.
