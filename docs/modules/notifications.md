# Modül: Bildirimler

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Taslak (henüz doldurulmadı)

## Amaç ve kapsam

_Doldurulacak._

## Veri modelleri

_Doldurulacak._

## Kullanılan tablolar

_Doldurulacak._

## Ekranlar ve davranışları

_Doldurulacak._

## İş kuralları

_Doldurulacak._

**Önceden bilinen (Adım 9'da bulundu, 2026-12-26).** Talep bildiriminin metni ham durum adı içerir: "Talep durumu: OPEN -> IN_PROGRESS"
(`database/05_triggers.sql`, `fn_tickets_notify`). Kullanıcıya böyle gösterilmez. Bu adımda karar verilir: mobil metindeki adları
`TicketStatus` ile Türkçeye çevirir (backend değişmez) ya da metni kullanmayıp yalnızca başlığı gösterir. Öbür bildirim türlerinin metinleri de aynı
gözle kontrol edilir.

**Önceden bilinen (Adım 10'da bulundu, 2026-12-27).** "Size cihaz zimmetlendi" bildirimi cihaz numarasını taşır, zimmet numarasını taşımaz.
Bildirim cihaz detayını açar; oradan "Zimmet detayını aç" ile teslim onayına geçilir. İade ve devirde eski sahibine bildirim gitmez.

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
