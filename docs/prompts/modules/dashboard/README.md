# Prompt: Navigasyon, Rol Bazlı Menü ve Ana Sayfa

> Yapay zekâya verilecek prompt. Dayandığı dokümanlar başta belirtilir.

**Durum:** Onaylandı · **Tarih:** 2026-12-25 · **Adım:** 7 (Dashboard modülü) · **Gereksinimler:** FR-09 - FR-12, FR-42 ·
**İlgili isterler:** R06, R07, R08, R13, R14, R16, R17

## Dayandığı dokümanlar

| Doküman | Bu prompt için kullanılan kısım |
|---|---|
| `modules/dashboard.md` | Tamamı: modeller, menü, kartlar, 7 iş kuralı, bölüm yetki tablosu, T01-T14 |
| `modules/auth.md` | `redirect` tablosu, `AuthProvider`, çıkış ve parola ekranı davranışı |
| `02-functional-requirements.md` | FR-09 - FR-12, FR-42, NFR-01, NFR-02, NFR-04, NFR-05, AC-05, AC-14 |
| `03-technical-architecture.md` | Katmanlar, "Durum yönetimi", "Tek merkezi yetki dosyası", hata tablosu |
| `05-ui-ux-guidelines.md` | "Geçiş kuralları", "Role göre menü", renkler, responsive kurallar |
| `06-authentication-authorization.md` | Yetki tablosu, mobil taraftaki kontroller |

## Prompt metni

> CLAUDE.md, docs/modules/dashboard.md ve yukarıdaki dokümanları oku. Yalnızca bu modülü yaz. Uygulamada sahte veri olmasın;
> sahte sınıflar yalnızca `test/` altında dursun. Sırayı bozma: her parça kendi testleriyle biter, `flutter analyze` ve
> `flutter test` temizse commit'lenir.
>
> **Parça 1: Modeller ve repository'ler (FR-10, FR-11, FR-42)**
>
> 1. `models/dashboard_summary.dart`: dashboard.md'deki alanlarla `MySummary` ve `OrgSummary`, elle yazılmış `fromJson`,
>    dashboard.md'deki boş durum kuralını veren `isEmpty`. Eksik alan 0 sayılmaz, hata olur.
> 2. `repositories/report_repository.dart`: `fetchMySummary()` (`/v1/reports/me`) ve `fetchOrgSummary()`
>    (`/v1/reports/overview` cevabındaki `summary` nesnesi; dıştaki `openTickets` listesiyle karıştırma).
> 3. `repositories/notification_repository.dart`: `fetchUnreadCount()`.
> 4. Beklenmeyen cevap biçimi `AppException.server` olur.
>
> **Parça 2: Yetki, menü ve navigasyon (FR-09, R13, R16, R17)**
>
> 5. `core/permissions.dart`: `enum AppSection`, `requiredAction(section)` (yalnızca oturum isteyenlerde null),
>    `canOpen(role, section)`, `bottomMenuFor(role)`, `moreMenuFor(role)`. Listeler `can()` ile süzülür, rol için ayrı liste
>    yazılmaz. Dosya Flutter'a bağımlı olmaz.
> 6. `core/app_menu.dart`: bölümün rotası, ikonu, seçili ikonu ve role göre adı. "Cihazlarım" gibi adlar da `can()` ile seçilir.
> 7. `core/app_router.dart`:
>    - Beş kök sayfa `StatefulShellRoute.indexedStack` içinde. Diğer bölümler ve parola ekranı kök navigator'da, menünün
>      üstünde tam ekran açılır.
>    - `redirectFor` rolü de alır ve saf fonksiyon kalır. auth.md kuralları önce, `canOpen` kontrolü sonra çalışır. Alt
>      adresler (`/maintenance/5`) bölümünün yetkisini alır; `/assetsx` gibi benzer adresler o bölüm sayılmaz.
>    - Tanımsız adres oturum varsa `/home`, yoksa `/login`. İngilizce hata sayfası görünmez.
> 8. `widgets/app_scaffold.dart`: 600 dp altında `NavigationBar`, 600 dp ve üstünde `NavigationRail`. Alçak ekranda
>    (yatay telefon) yan ray taşmaz.
> 9. `screens/coming_soon_screen.dart`: başlıkta bölüm adı, ortada "Bu bölüm sonraki adımda eklenecek".
> 10. `screens/more/more_screen.dart`: bilgi kartı, role göre satırlar, "Parolamı değiştir", "Çıkış yap".
> 11. `flutter_localizations` ekle; `MaterialApp` dili `tr` olarak sabit. Testlerde uygulamayı açan yardımcı da aynı ayarı kullansın.
>
> **Parça 3: Ana sayfa ve rozet (FR-10, FR-11, FR-12, FR-42)**
>
> 12. `providers/dashboard_provider.dart`: ucu `can(role, AppAction.reportOverview)` ile seçer. `load()` ve `refresh()`;
>     yenileme hata verirse eski veri kalır ve hata ekrana bildirilir. Ekran kapandıktan sonra gelen cevap hata vermez.
> 13. `providers/notification_badge_provider.dart` (genel): `AuthProvider`'ı dinler. Oturum açılınca sayıyı alır, kapanınca
>     sıfırlar; parola değişimi zorunluyken istek atmaz. Hata sessizdir, son sayı kalır. Önceki oturumdan geç gelen cevap
>     yok sayılır. Ana sayfa yenilenince, Bildirimler sekmesine girilince ve uygulama ön plana dönünce yeniden alınır.
> 14. `screens/home/home_screen.dart`: geçici ana sayfayı kaldır. Selamlama ve dashboard.md'deki kartlar; `AsyncView` ile dört
>     durum; aşağı çekerek yenileme. Uyarı kartı yalnızca n > 0 iken en üstte. Kartlar 2 / 3 / 4 sütun (600 ve 900 dp,
>     `AppSizes`), yükseklik sabit değil.
> 15. Karta dokununca: hedef alt menüdeyse o sekmeye geçilir, değilse sayfa üstte açılır ve geri ana sayfaya döner.
> 16. Rozet: 0'da yok, 99'dan büyükse "99+". Ekran okuyucu "3 okunmamış bildirim" diye okur.
>
> **Testler:** dashboard.md'deki T01-T14'ün hepsi. Üç rolün menüsü yetki tablosuyla birebir karşılaştırılır; beklenen listeler
> testte elle yazılır, koddan üretilmez. Test adında FR numarası geçer. Gerçek sunucuya istek atılmaz.
>
> **Kurallar:** Kod İngilizce, yorum ve ekran metni Türkçe. Ekranda `role == ...`, sabit renk ve rastgele ölçü yazılmaz.
> `flutter_localizations` dışında paket eklenmez. Backend değiştirilmez. Doküman ile kod çelişirse dur ve sor.

## Beklenen çıktı

| Parça | Dosyalar |
|---|---|
| 1 | `lib/models/dashboard_summary.dart`, `lib/repositories/report_repository.dart`, `lib/repositories/notification_repository.dart` |
| 2 | `lib/core/permissions.dart`, `lib/core/app_menu.dart`, `lib/core/app_router.dart`, `lib/widgets/app_scaffold.dart`, `lib/screens/coming_soon_screen.dart`, `lib/screens/more/more_screen.dart`, `lib/main.dart`, `pubspec.yaml` |
| 3 | `lib/providers/dashboard_provider.dart`, `lib/providers/notification_badge_provider.dart`, `lib/screens/home/*`, `lib/core/app_theme.dart`, `lib/widgets/app_scaffold.dart`, `lib/main.dart` |
| Test | `test/` altında aynı klasör yapısıyla karşılıkları ve `test/fakes/` içinde sahte rapor ve bildirim depoları |

Başarı ölçütü: `flutter analyze` 0 sorun, `flutter test` tamamı geçer. Ardından dashboard.md'deki E1-E6 emülatörde bulut
backend'iyle denenir; parolaları kullanıcı girer. Denenene kadar "çalışıyor" denmez.

## Sonuç ve notlar

**Tarih:** 2026-12-25 · **Commit'ler:** `2bef878` (Parça 1), `958b747` (Parça 2), `83a5978` (Parça 3), `db9fd9d` (yatay ekran düzeltmesi)

- Beklenen dosyaların hepsi yazıldı. `flutter analyze`: 0 sorun. `flutter test`: tüm proje 202 test, hepsi geçti (önceden 146).
- T01-T14'ün hepsinin testi var. Üç rolün beklenen menüsü testte elle yazıldı.
- **Prompt'tan sapma:** Ekran testlerinde sahte rapor deposu yerine sahte HTTP cevabı kullanıldı; böylece gerçek repository kodu
  da testten geçiyor. Sahte bildirim deposu yalnızca rozet testinde var.
- **Emülatörün yakaladığı hata:** Yatay ekranda "Ana sayfa" başlığı içeriğe göre sağa kayıyordu; çentik boşluğu hem yan rayda
  hem başlık çubuğunda uygulanıyordu. Önceki testler çentiksiz ekran kullandığı için görmemişti. Önce hatayı gösteren test
  yazıldı (50 dp kayma), sonra düzeltildi ve emülatörde doğrulandı.

**Emülatörde, bulut backend'iyle (2026-12-25, Pixel 8, API 36).** Parolaları kullanıcı girdi, ekranları Claude denedi.

| Senaryo | Sonuç |
|---|---|
| E1 Üç rolle menü | `ADMIN` ve `IT_STAFF`: "Diğer"de 6 satır. `EMPLOYEE`: "Cihazlarım", "Taleplerim" ve "Diğer"de 3 satır |
| E2 Buluttan gelen sayılar | Kurum özeti 137 cihaz (59 + 62 + 7 + 9), 16 açık talep, 9 geciken bakım; çalışan özeti 1 cihaz, 0 açık, 1 toplam talep |
| E3 Karta dokunma | Yöneticide "Toplam cihaz" sekmeyi, "Geciken bakım" tam ekran sayfayı açtı; geri tuşu ana sayfaya döndü |
| E4 Rozet | Yöneticide 5, BT personelinde 1, çalışanda yok |
| E5 İnternetsiz | Yenilemede eski sayılar kaldı ve mesaj çıktı; açılışta hata ekranı, bağlantı gelince "Tekrar dene" çalıştı |
| E6 Genişlik | Emülatör 800 dp'ye ayarlandı: yan ray, 3 sütun. Yatay telefon (914 dp): yan ray, 4 sütun |

Ekran görüntüleri: `docs/screenshots/adim7-*.png`.

**Gerçek sunucuyla denenmeyenler** (hepsinin otomatik testi var)

- Teslim onayı uyarı kartı; denenen çalışanın bekleyen teslimi yoktu.
- Boş durum ve 99'dan büyük rozet.
- Yetkisiz veya tanımsız adrese gitme; menü bu bölümleri göstermediği için emülatörde elle gidilemedi.
- Ana sayfanın kendi hata ekranı ve "Tekrar dene" düğmesi; emülatörde açılış ekranınınki görüldü.
- Rozetin uygulama ön plana dönünce ve Bildirimler'e girince değişmesi; denemede sayı değişmedi.
- Gerçek tablet; yalnızca emülatörün genişliği değiştirildi.
