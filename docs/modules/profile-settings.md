# Modül: Profil ve Ayarlar

> Bu modülün PDD tanımı. Prompt'lar bu dosyaya dayanır.

**Durum:** Onaylandı · **Tarih:** 2026-12-27 · **Adım:** 11 · **Gereksinimler:** FR-53, FR-54; FR-05, FR-08, FR-68 - FR-70'in girişleri ·
**İsterler:** R03, R05, R06, R07, R08, R13, R14, R17 (katkıları `notifications.md`'de)

API alanları ve kurallar `backend/` kaynak kodundan okundu (`AuthController`, `AuthService`, `ProfileUpdateRequest`, `ChangePasswordRequest`,
`UserResponse`, `PasswordPolicy`, `EmployeeService`, `SecurityConfig`), `PermissionMatrixIntegrationTest`, `AuthIntegrationTest` ve
`EmployeeDepartmentIntegrationTest` ile karşılaştırıldı.
Üç demo hesabının profili ve birimi 2026-12-27'de canlı sunucudan yalnızca okunarak kontrol edildi.

## Amaç ve kapsam

Kullanıcı kendi bilgilerini görür, telefon numarasını günceller, parolasını değiştirir. Uygulamanın görünümünü seçer; yardım, tanıtım, uygulama
bilgisi ve çıkış aynı yerdedir. Üç rolde iki ekran da aynıdır.

**Bu adımda yapılacaklar**

| Gereksinim | Karşılığı | Öncelik |
|---|---|---|
| FR-53 | Profil ekranı; telefon güncelleme | Z |
| FR-05 | Parola değiştirme ekranına Profil'den geçiş (ekran Adım 6'da yapıldı, değişmez) | Z |
| FR-54 | Tema: açık, koyu, sistem; telefonda saklanır | Z |
| FR-08 | Çıkışın "Diğer" sayfasından Ayarlar'a taşınması | Z |
| FR-68 - FR-70 | Ayarlar'dan tanıtım, Yardım ve Hakkında'ya geçiş | F |

**Bu adımda yapılmayacaklar**

- Ad, soyad, unvan, birim veya e-posta düzenleme: kurumsal kayıttır, backend bu uçta yalnızca telefonu kabul eder (yönetici için de ekranı yoktur, karar 2026-12-28).
- Profil fotoğrafı, dil seçimi, bildirim tercihi: backend'de karşılığı yoktur.
- Parola ekranının kuralları (`auth.md`). Demo hesaplarının parolası bu adımda **değişmez**; Adım 14b'de değişecek.

## Veri modelleri

**`User`** (hazır, backend `UserResponse`). Bugün okunmayan `createdAt` (hesabın açıldığı zaman) eklenir.

| Alan | Ekranda | Değişir mi? |
|---|---|---|
| `firstName`, `lastName`, `email`, `jobTitle`?, `role` | Evet | Hayır |
| `phone`? | Evet | **Evet, tek alan** |
| `lastLoginAt`?, `createdAt` | Evet | Hayır |
| `userId`, `employeeId`, `accountStatus`, `mustChangePassword` | Hayır | Hayır |

**Birim** `UserResponse`'ta yoktur. `GET /employees/{employeeId}` cevabındaki `departmentName` okunur (`EmployeeOption`, hazır model).

**`ThemeMode`** (Flutter'ın kendi türü): `light`, `dark`, `system`. Telefonda `theme_mode` anahtarıyla aynı adlarla saklanır (`shared_preferences`).
Kişiye değil telefona aittir: çıkışta silinmez, telefondaki bütün hesaplarda geçerlidir.

## Kullanılan tablolar

| Tablo | Kullanımı |
|---|---|
| `users`, `employees` | Profil bilgisi; `employees.phone` güncellenir |
| `departments` | Birim adı |

## Ekranlar ve davranışları

### 20. Profil (`/profile`)

| Bölüm | İçerik |
|---|---|
| Başlık (`GradientHeader`) | `InitialsAvatar`, ad soyad, unvan (varsa), rol |
| İletişim (`SectionCard`) | E-posta; telefon veya "Eklenmemiş"; son satırda `CardAction`: "Telefonu güncelle" / "Telefon ekle" |
| Kurum (`SectionCard`) | Birim, unvan; altında "Bu bilgileri yöneticiniz günceller." |
| Hesap (`SectionCard`) | Son giriş, hesabın açılış tarihi; `CardAction`: "Parolamı değiştir" → `/change-password` |

**Telefon paneli** (`showAppSheet`): tek alan, dolu gelir, telefon klavyesi. "Kaydet"; alan boşaltılırsa düğmenin üstünde "Telefon numaranız silinecek."
yazar. Değer değişmediyse istek gitmez, panel kapanır. Başarı: panel kapanır, "Telefon güncellendi" / "Telefon silindi".

| Durum | Görünüm |
|---|---|
| Loading | Yok: bilgiler oturumdan hazırdır. Yalnızca birim satırında iskelet |
| Error | Birim alınamazsa satırda "Alınamadı" ve "Tekrar dene"; ekranın kalanı çalışır. Yenileme hatasında SnackBar, eski bilgiler kalır |
| Empty | Telefon veya unvan yoksa "Eklenmemiş" / satır yazılmaz |
| Yenileme | Aşağı çekerek: `GET /auth/me` ve birim |

### 21. Ayarlar (`/settings`)

| Bölüm | İçerik |
|---|---|
| Görünüm | Üç seçenek, tek seçim: "Sistem" ("Telefonunuzun ayarını izler"), "Açık", "Koyu". Dokununca hemen uygulanır, kaydet düğmesi yoktur |
| Yardım ve bilgi | "Yardım" → `/help` · "Tanıtımı yeniden göster" → `/intro` · "Hakkında" → `/about` |
| Oturum | Hesabın e-postası; "Çıkış yap" |

- İlk kurulumda "Sistem" seçilidir: bugünkü davranışla aynıdır.
- Seçim açılışta, ilk kare çizilmeden okunur; uygulama yanlış temada açılıp sonra değişmez.
- Çıkışta onay sorulmaz (bugünkü gibi): veri kaybı yoktur, yeniden girilebilir.
- "Tanıtımı yeniden göster" bitince Ayarlar'a dönülür. Yardım'daki aynı düğme kalır.

| Durum | Görünüm |
|---|---|
| Loading, Empty | Yok: ekran sunucudan veri almaz, internetsiz açılır |
| Error | Seçim telefona yazılamazsa tema bu oturumda uygulanır: "Seçiminiz kaydedilemedi, uygulama kapanınca eski görünüme döner." |

### "Diğer" sayfası

"Parolamı değiştir" ve "Çıkış yap" düğmeleri kalkar (Adım 7'de planlandığı gibi). Üstteki kullanıcı kartı Profil'i açar. Satırlar değişmez;
Yardım ve Hakkında burada da kalır. Zorunlu parola değişimindeki "Çıkış yap" düğmesi yerinde kalır.

### Yerleşim

360 dp'de tek sütun; 600 dp ve üstünde en fazla 720 dp, ortada. Telefon paneli klavye açılınca görünür kalır. Yatayda ve %130 yazıda taşma olmaz.

## İş kuralları

1. `PUT /auth/me` yalnızca `phone` okur. **Alan gönderilmezse backend telefonu siler**; mobil alanı her istekte açıkça gönderir.
2. Boş veya yalnızca boşluk olan değer telefonu siler. Baştaki ve sondaki boşluğu mobil atar.
3. Backend telefonun **biçimini** kontrol etmez, yalnızca uzunluğunu. Biçim kuralı mobildedir; kayıtlı eski değer kurala uymasa da gösterilir.
4. Cevaptaki kullanıcı oturumdaki kullanıcının yerine geçer; başlık, "Diğer" ve ana sayfa aynı nesneyi okur.
5. Oturum değişince yönlendirici sayfaları yeniden değerlendirir (`auth.md`'deki parola ekranı sorunu). Bu yüzden **önce panel kapanır, sonra**
   oturumdaki kullanıcı güncellenir; yoksa kapanan panel geri gelebilir.
6. Tema değişince açık ekran, kaydırma konumu ve formda yazılanlar kaybolmaz; yönlendirici tema seçimini dinlemez.
7. Hatalı mevcut parola hesabı kilitlemez: kilit yalnızca girişteki denemeleri sayar.

**Bilinen kısıtlar**

| No | Uyumsuzluk | Mobildeki karşılığı |
|---|---|---|
| 1 | Profil cevabında birim yok | İkinci uçtan alınır, kendi hata durumu vardır |
| 2 | Telefon alanı gönderilmezse silinir | Her istekte gönderilir (iş kuralı 1) |
| 3 | Telefon biçimi denetlenmez | Mobil kuralı |
| 4 | Telefon ve parola değişikliği denetim kaydına yazılmaz | Yok; `06` "Bilinen eksik"e telefon eklenir |

## API uç noktaları

| Uç | İstek | Başarılı cevap | Hatalar |
|---|---|---|---|
| `GET /api/v1/auth/me` | yok | 200, kullanıcı | 401 |
| `PUT /api/v1/auth/me` | `phone` | 200, güncel kullanıcı | 400, 401 |
| `GET /api/v1/employees/{id}` | yok | 200, çalışan | 401, 403 (`EMPLOYEE`, başkası), 404 |
| `POST /api/v1/auth/change-password`, `POST /api/v1/auth/logout` | `auth.md` | 200 (yeni token), 204 | `auth.md` |

Tema, Yardım, Tanıtım ve Hakkında istek göndermez.

## Yetkilendirme

| İşlem | `AppAction` | `ADMIN` | `IT_STAFF` | `EMPLOYEE` |
|---|---|---|---|---|
| **R** Kendi profili | `profileView` | ✔ | ✔ | ✔ |
| **U** Kendi telefonu | `profileUpdate` | ✔ | ✔ | ✔ |
| **R** Kendi çalışan kaydı (birim) | `profileView` | ✔ | ✔ | Yalnızca kendi |
| Ayarlar | yok (oturum yeterli) | ✔ | ✔ | ✔ |

Başkasının profili bu ekranlardan açılamaz: adreste numara yoktur, kimlik token'dan gelir.

**Backend testleri:** `GET` ve `PUT /auth/me` `PermissionMatrixIntegrationTest`'te üç rolle; çalışanın kendi telefonunu güncellemesi
`AuthIntegrationTest`'te deneniyor. `GET /employees/{id}` yetki matrisinde yoktur ama `EmployeeDepartmentIntegrationTest`'te denenir: çalışan kendi
kaydını okur, başkasınınkinde 403 alır. Üç demo hesabı canlıda kendi kaydını okuyabildi (2026-12-27).

## Hata yönetimi ve validasyon

| Alan | Zorunlu | Kural | Mesaj |
|---|---|---|---|
| Telefon `phone` | | En fazla 30 karakter | "Telefon en fazla 30 karakter" (backend ile aynı) |
| | | Rakam, boşluk, `+`, `-`, `(`, `)`; en az 7 rakam | "Geçerli bir telefon numarası girin" |

| Kod | Kullanıcının gördüğü | Gösterim |
|---|---|---|
| 400, `fieldErrors` dolu | Backend'in alan mesajı | Alanın altında |
| 400, parola | "Mevcut parola hatalı" | SnackBar (hazır) |
| 401 | "Oturumunuzun süresi doldu, lütfen tekrar giriş yapın." | Giriş ekranı |
| Ağ hatası, 5xx | Ortak mesajlar | Panel açık, yazılan korunur; mesaj panelin içinde görünür |

## Diğer modüllerle ilişkiler

- **Auth (Adım 6):** parola ekranı Profil'den açılır, çıkış Ayarlar'dadır; davranışları değişmez.
- **Ana sayfa ve "Diğer" (Adım 7):** iki `ComingSoonScreen` kalkar, iki düğme taşınır.
- **Tasarım sistemi (Adım 8.5):** iki tema hazırdı; bu adım yalnızca seçimi ekler. Seçim, tanıtım bilgisiyle aynı `SettingsStorage`'dadır.
- **Yardım (FR-69):** "Parolamı nasıl değiştiririm?" cevabı "Diğer → Profil → Parolamı değiştir" olur. Yeni sorular: "Koyu temayı nasıl açarım?",
  "Adım, unvanım veya birimim yanlış, nasıl düzeltilir?" (hepsi). Bildirimlerin iki sorusuyla birlikte dört yeni soru, Yardım testindeki
  beklenen soru listesini de değiştirdi; prompt yalnızca parola cevabını saymıştı (sapma, prompt bölüm 10).
- **Kullanıcılar (Adım 13):** ad, unvan ve birim orada yalnızca görünür; mobilde düzenlenmez.

## Test senaryoları

**Kabul kriterleri** (`02`'den AC-22 burada denenir)

| No | Kriter | Gereksinim |
|---|---|---|
| K11 | Üç rol kendi bilgilerini görür; birim alınamazsa ekranın kalanı çalışır | FR-53, NFR-01 |
| K12 | Telefon güncellenir, silinir; geçersiz değerde istek gitmez; panel geri gelmez | FR-53, NFR-03 |
| K13 | Üç tema seçeneği anında uygulanır, uygulama kapatılıp açılınca sürer, yanlış temada açılmaz | FR-54, AC-22 |
| K14 | Tema değişince açık ekran ve konumu korunur | FR-54 |
| K15 | Parola değiştirme Profil'den, çıkış Ayarlar'dan çalışır; "Diğer"de ikinci kopyaları yoktur | FR-05, FR-08 |
| K16 | Ayarlar internetsiz çalışır; Yardım, Hakkında ve tanıtım açılıp Ayarlar'a döner | FR-68 - FR-70 |
| K17 | İki ekran 360, 800 dp, yatay ve %130 yazıda, iki temada taşmaz | NFR-05, NFR-10, NFR-11 |

**Otomatik testler**

| No | Tür | Senaryo | Kriter |
|---|---|---|---|
| T14 | Birim | Repository: `PUT` gövdesinde `phone` her zaman var (dolu, boş); `GET /employees/{id}`; `User.createdAt` | K11, K12 |
| T15 | Birim | Telefon kuralı: boş, geçerli biçimler, harf, 6 rakam, 30 ve 31 karakter | K12 |
| T16 | Birim | Tema: okuma, yazma, bozuk değer → sistem, okunamadı → sistem, yazılamadı → oturumda uygulanır | K13 |
| T17 | Ekran | Profil: üç rol, birim yükleniyor / hata / tekrar dene, telefonsuz ve unvansız kullanıcı, yenileme | K11 |
| T18 | Ekran | Telefon paneli: başarı, silme uyarısı, değişmeyen değer, 400, ağ hatası; kapandıktan sonra Profil açık ve panel yok | K12 |
| T19 | Ekran | Ayarlar: seçim temayı değiştirir, açık sekme ve kaydırma korunur; uygulama yeniden kurulunca aynı tema ilk karede | K13, K14 |
| T20 | Ekran | "Diğer": iki düğme yok, kart Profil'i açar; Profil → parola ekranı → hatalı mevcut parola (400) mesajı, **başarılı değişim** (sahte sunucuyla); Ayarlar → çıkış | K15 |
| T21 | Ekran | Ayarlar → Yardım, tanıtım, Hakkında → geri; Yardım'ın yeni soruları | K16 |
| T22 | Ekran | 360, 640 × 360, 800 dp, %130 yazı, klavye açıkken panel | K17 |
| G12, G13 | Golden | Profil ve Ayarlar; telefon ve tablet, açık ve koyu (8 görüntü) | K17 |

**Emülatörde, bulut backend'iyle** (E0 - E5 `notifications.md`'de)

| No | Senaryo | Kriter |
|---|---|---|
| E6 | `EMPLOYEE`: Profil'i görme; telefonu `0555 000 00 00` yapma, "Diğer"e çıkıp dönünce yeni değer; **ardından eski değeri uygulamadan geri yazma** | K11, K12 |
| E7 | Profil → parola ekranı → **hatalı mevcut parola** → "Mevcut parola hatalı" | K15 |
| E8 | Koyu seç → uygulamayı kapatıp aç (AC-22) → koyu sürer; telefon koyuyken "Açık" seçme; "Sistem"e dönme; çıkıştan sonra tema aynı. 800 dp, yatay, animasyonsuz bir tur | K13, K14, K17 |
| E9 | Bitiş kontrolü: telefon E0'daki değerle **birebir aynı**, demo parolası hâlâ geçerli, silinen bildirim tam olarak bir | |

**Canlı veri kuralı.** Yalnızca demo `EMPLOYEE`'nin telefonu değişir ve sonunda eski değeri geri yazılır; deneme yarıda kesilirse ilk iş budur. Eski
değer yalnızca bellekte tutulur, çıktıya ve dokümana yazılmaz. **Demo parolası bu adımda değiştirilmez** (Adım 14b'de değişecek): canlıda yalnızca
hatalı mevcut parola denenir, başarılı değişim otomatik testle doğrulanır. Hatalı deneme için parola alanına gerçek parola yazılmaz.

**Deneme sonucu (2026-12-28):** E6 - E9 geçti; telefon eski değeriyle birebir aynı, demo parolası geçerli. Ayrıntı: prompt bölüm 10.

**Gerçek ortamda denenemeyecekler:** canlıda başarılı parola değişimi, telefonsuz kullanıcı, telefona yazılamayan seçim, gerçek telefon.

## Kodlama standartları ve mimari kurallar

Genel kurallar: `03-technical-architecture.md`. Bu modüle özel olanlar:

| Dosya | Görevi |
|---|---|
| `models/user.dart` | `createdAt` |
| `repositories/auth_repository.dart`, `employee_repository.dart` | `updatePhone`; tek çalışan |
| `providers/auth_provider.dart` | Oturumdaki kullanıcının güncellenmesi ve yenilenmesi |
| `providers/settings_provider.dart`, `services/settings_storage.dart` | Tema seçimi |
| `main.dart` | `themeMode` tercihten gelir |
| `core/validators.dart` | Telefon kuralı |
| `screens/profile/`, `screens/settings/` | İki ekran ve telefon paneli |
| `screens/more/more_screen.dart`, `screens/help/help_topics.dart` | Taşınan düğmeler, sorular |

- Yeni paket ve yeni ikon eklenmez; tema seçenekleri yazı ve seçim işaretiyle gösterilir.
- Ekran telefonu veya e-postayı günlüğe yazmaz; golden testlerinde uydurma kişi kullanılır.
