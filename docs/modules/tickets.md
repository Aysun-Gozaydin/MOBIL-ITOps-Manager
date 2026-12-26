# Modül: Destek Talepleri

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Taslak (Adım 9'da doldurulacak; aşağıda yalnızca önceden kararlaştırılanlar yazılı)

## Amaç ve kapsam

_Doldurulacak._

## Veri modelleri

_Doldurulacak._

## Kullanılan tablolar

_Doldurulacak._

## Ekranlar ve davranışları

_Doldurulacak._

**Talep geçmişi zaman çizelgesi (karar 2026-12-26, FR-31).** Talep detayında (ekran 12) "Durum geçmişi" bölümü, ortak `AppTimeline`
bileşeniyle ve talepler renginde. Ayrı ekran değildir.

| Konu | Kural |
|---|---|
| Kaynak | `GET /api/v1/tickets/{id}` cevabındaki `history`. Ayrı istek yoktur |
| Alanlar | `historyId`, `oldStatus`, `newStatus`, `changedById`, `changedByName`, `changedAt` (`TicketDtos.HistoryItem`) |
| İlk kayıt | `oldStatus` boştur, "Talep açıldı" yazılır (`trg_tickets_03_history` talep açılınca kayıt ekler) |
| Diğer kayıtlar | "Açık → İşlemde" gibi Türkçe adlar, yapan kişi ve zaman |
| Sıra | Backend en eskiden yeniye döner; ekranda cihazdaki gibi **en yeni üstte** |
| Roller | Detayı görebilen herkes; `EMPLOYEE` yalnızca kendi talebinde |
| Kapsam | Yalnızca durum değişiklikleri. Atama ve öncelik değişikliği bu tabloya yazılmaz, bölüm bunları gösterdiğini söylemez |
| Test | İlk kayıt, sıralama, Türkçe durum adları, durum değişince yeni satır |

## İş kuralları

_Doldurulacak._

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
