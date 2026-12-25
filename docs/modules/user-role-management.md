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
