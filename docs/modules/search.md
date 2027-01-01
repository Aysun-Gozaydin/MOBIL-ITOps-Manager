# Modül: Genel Arama

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-28 · **Adım:** 13 · **Gereksinimler:** FR-71, FR-72 · **İsterler:** R05, R06, R07, R08, R09, R13, R14

Aynı adımın diğer kısımları: `user-role-management.md` (ister tablosu, kalıcı değişiklikler), `administration.md`.

Arama alanları `AssetQueryRepository`, `TicketQueryRepository`, `AssignmentQueryRepository`, `MaintenanceQueryRepository`, `SqlPaging` ve `SecurityConfig`'ten okundu.

## Amaç ve kapsam

Yönetici ve BT personeli cihaz, talep, zimmet ve bakımı ana sayfadaki tek kutudan arar.

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-71 | Dört kayıt türünde birlikte arama, gruplu sonuç | F |
| FR-72 | Ana sayfadaki çubuğun genel aramaya bağlanması | F |

**Yapılmayacaklar:** kullanıcı, kategori ve departman arama (uçları `q` almaz); arama geçmişi; `EMPLOYEE` için genel arama. Gün kayarsa bu modül ertelenir
(`docs/07` risk kuralı), çubuk bugünkü gibi cihaz listesini açar.

## Veri modelleri

Yeni backend modeli yoktur; `Asset`, `Ticket`, `Assignment` ve `MaintenanceItem` kullanılır. `SearchGroup<T>`: ilk 5 kayıt, toplam sayı, yükleniyor / hata durumu.

## Kullanılan tablolar

Yalnızca okuma: `assets`, `support_tickets`, `assignments`, `maintenance_records`, `employees`.

## Ekranlar ve davranışları

### 34. Genel arama (`/search`)

Ana sayfadaki çubuktan açılır, kutu odaklıdır. Çubuğun yazısı `ADMIN` ve `IT_STAFF` için "Cihaz, talep, etiket ara…" olur; QR simgesi ve `EMPLOYEE`'nin
"Cihaz etiketi ara…" çubuğu değişmez. Kutunun altında: "Etiket, model, talep başlığı veya kişi".

| Grup | Uç | `q` nerede arar? | Dokununca | "Tümünü gör" |
|---|---|---|---|---|
| Cihazlar | `GET /assets` | Demirbaş no, marka, model, seri no, kullanan kişi | `/assets/:id` | Cihaz listesi |
| Talepler | `GET /tickets` | Başlık, talep no (`#12` de olur), açan kişi, demirbaş no | `/tickets/:id` | Talep listesi |
| Zimmetler | `GET /assignments` | Demirbaş no, marka, model, çalışan adı | `/assignments/:id` | Zimmet listesi, bütün durumlar |
| Bakımlar | `GET /maintenance` | Demirbaş no, açıklama, servis firması | `/maintenance/:id` | Bakım listesi, bütün durumlar |

- Her grup bir `SectionCard`: başlıkta toplam ("Zimmetler · 3"), kendi listesindeki satır görünümüyle ilk 5 kayıt. 5'ten çoksa "Tümünü gör" listeyi aynı metinle ve başka süzgeç
  olmadan açar.
- Boş kutu: "Aramak için en az 2 karakter yazın".

| Durum | Görünüm |
|---|---|
| Loading | Grup başına iskelet |
| Error | Yalnızca o grupta mesaj ve "Tekrar dene"; dördü de ağ hatasıysa tek hata görünümü |
| Empty | Sonucu olmayan grup gizlenir; hepsi boşsa "Aramanızla eşleşen kayıt yok" |

Telefonda tek sütun, 800 dp ve yatayda gruplar iki sütun.

- Kartlarda durum etiketi yazının altındadır; yanda kalınca telefonda kişi adı kesiliyordu. Listelerde yeri değişmez.
- Sonuçtan açılan kayıt değişirse sonuçlar kendiliğinden yenilenir (ayrı testi yok).
- Detaya geçişte ikon uçma animasyonu yoktur: aynı kayıt alttaki listede de bulunabilir.
- Yatayda çentik payı kutuya ve sonuçlara birlikte verilir.

## İş kuralları

1. En az 2 karakterde, yazma durduktan 400 ms sonra aranır (cihaz listesiyle aynı süre).
2. Dört istek birlikte gider (`size=5`); her grup kendi cevabı gelince görünür.
3. Yeni arama başlayınca eskisinin geç gelen cevabı gösterilmez.
4. Metin baştaki ve sondaki boşluktan arındırılır; aynı metin yeniden aranmaz.
5. Sonuçlar kapalı talepleri, geçmiş zimmetleri ve emekli cihazları da içerir; durum etiketi ayırt eder.

**Bilinen kısıtlar**

- Kullanıcı, kategori ve departman uçları `q` almaz; genel aramada çıkmazlar.
- Arama alanları uçlara göre farklıdır. "monitör" talep başlıklarında bulunur ama "Monitör" kategorisindeki cihazları getirmez, çünkü cihaz araması
  kategori adına bakmaz (canlıda 11 talep, 0 cihaz). Bakım, cihaz modelinde aramaz. Kutunun altındaki yazı bu yüzden kategori demez.

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/assets`, `/tickets`, `/assignments`, `/maintenance` | `q`, `size=5`, `page=0` | 200, `PageResponse` | 401, 403 |

Canlıda "MOB-TEST-002": 1 cihaz, 1 talep, 3 zimmet, 2 bakım (2026-12-28).

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Genel arama | `assetListAll` | ✔ | ✔ | ✖ |

`EMPLOYEE` `/assets`, `/assignments` ve `/maintenance`'ta 403 alır (canlıda görüldü); `/search` adresinde ana sayfaya yönlenir. `/search` menüde bölüm değildir, bu yüzden rota
koruması `actionForPath`'e eklenen satırla çalışır ve bölümü olmayan adresin yetkisi de kontrol edilir (`redirectFor` bugün bölümsüz adrese izin verir).

## Hata yönetimi ve validasyon

| Kod | Davranış |
|---|---|
| Ağ, 5xx | Yukarıdaki grup hatası; yazılan metin kalır |
| 401 | Giriş ekranı |
| 403 | Rol bu sırada düşmüş: "Bu işlem için yetkiniz yok" |

## Diğer modüllerle ilişkiler

- **Ana sayfa (Adım 7, 8.5):** çubuğun yazısı ve hedefi (`design-system.md`, P1).
- **Cihaz, talep, zimmet, bakım:** listeler başlangıç arama metni alır. Cihaz ve talep sekmesi `AssetListRequest` ve `TicketListRequest` ile, zimmet ve bakım `?filter=all&q=` ile.
- `AssetListRequest.openSearch` kullanılmaz hale gelir ve kaldırılır.

## Test senaryoları

| No | Kriter | Gereksinim |
|---|---|---|
| K13 | Dört grup, ilk 5 kayıt ve toplam; dokununca o kaydın detayı (AC-28) | FR-71 |
| K14 | "Tümünü gör" listeyi aynı metinle açar, toplam aynıdır | FR-71 |
| K15 | Tek grubun hatası diğerlerini etkilemez; geç cevap ve 2 karakterden kısa metin sonuç üretmez | FR-71, NFR-01 |
| K16 | Çubuğun yazısı ve hedefi role göre yukarıdaki gibidir; `EMPLOYEE` `/search`'e giremez (AC-28, AC-29) | FR-72, R13 |

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T16 | Birim | Provider: dört istek ve parametreleri, 400 ms, kısa metin, geç cevap, tek grup hatası | K13, K15 |
| T17 | Ekran | Gruplar, boş sonuç, ortak ağ hatası, satırdan detay | K13, K15 |
| T18 | Ekran | Ana sayfa çubuğu üç rolle; "Tümünü gör" dört listede metni taşır | K14, K16 |
| G19 | Golden | Sonuçlar; telefon ve tablet, açık ve koyu | K13 |

`/search` rotasının üç rolle denemesi T04'te, ekran boyutları T19'dadır (`user-role-management.md`).

**Emülatörde E8** (`IT_STAFF`): "MOB-TEST-002" aranır; dört grubun toplamı API ile karşılaştırılır; zimmet detayı açılıp dönülür; sonucu 5'ten çok olan "monitör" ile "Tümünü gör";
sonuçsuz metin. Deneme aracı "ö" yazamadığı için aynı 11 talebi bulan "monit" yazıldı.

**Sonuç (2026-12-28):** denendi; senaryo sonuçları ve sapmalar `prompts/modules/administration/README.md` bölüm 10'da.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar: `providers/search_provider.dart` dört repository'yi kullanır, ekran repository çağırmaz; `screens/search/`
satırları listelerin kendi satır widget'larıyla çizer, kopyasını yazmaz.
