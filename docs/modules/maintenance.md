# Modül: Bakım ve Arıza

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

## API uç noktaları

_Doldurulacak._

## Yetkilendirme

_Doldurulacak._

## Hata yönetimi ve validasyon

_Doldurulacak._

## Diğer modüllerle ilişkiler

_Doldurulacak._

**Önceden bilinen (Adım 11'de kararlaştırıldı, 2026-12-27).** Bakım bildirimleri (`MAINTENANCE_UPCOMING`, `MAINTENANCE_OVERDUE`) Adım 12'ye kadar
cihaz detayını açar. Bakım detayı yapılınca hedef `/maintenance/{maintenanceId}` olur: `core/notification_target.dart`, testi (`notifications.md`
T03) ve `notifications.md`'deki tür tablosu birlikte güncellenir.

## Test senaryoları

_Doldurulacak._

## Kodlama standartları ve mimari kurallar

_Doldurulacak._ Genel kurallar: `03-technical-architecture.md`. Burada yalnızca bu modüle özel ek kurallar yazılır.
