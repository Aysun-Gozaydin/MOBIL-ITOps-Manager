# Proje Genel Bakış

> Uygulamanın amacı, kapsamı ve kullanıcıları.

**Durum:** Onaylandı · **Tarih:** 2026-12-16 · **Karşıladığı isterler:** R19 (bkz. `07-requirements-checklist.md`)

## Amaç

ITOps Mobile, bir kurumdaki IT cihazlarının, zimmetlerin, destek taleplerinin ve bakımların telefondan takip edilip
yönetilmesini sağlar. Uygulama merkezi bir backend ile çalışır; veriler telefonda değil sunucudaki veritabanında tutulur.

## Problem ve çözüm

| Problem | Uygulamadaki çözüm |
|---|---|
| Hangi cihazın kimde olduğu Excel veya kâğıtla takip ediliyor | Her cihazın güncel sahibi ve zimmet geçmişi kayıtlı |
| Çalışan arızayı telefonla veya sözlü bildiriyor, takip edilemiyor | Çalışan talep açar, durumunu ve yorumları uygulamadan izler |
| BT personeli sahada bilgisayar başında değil | Cihaz bilgisi, talep ve bakım işlemleri telefondan yapılır |
| Cihazın teslim alındığının kaydı yok | Çalışan teslimi uygulamadan onaylar, tarih kaydedilir |
| Bakım ve garanti tarihleri unutuluyor | Yaklaşan ve geciken işler için uygulama içi bildirim |

## Hedef kullanıcılar ve roller

Her kullanıcının tek bir rolü vardır.

| Rol | Kim | Mobilde yaptığı temel işler |
|---|---|---|
| `ADMIN` | BT yöneticisi | Tüm modüller; hesap onayı, rol değiştirme, cihaz konumu, maliyet raporu |
| `IT_STAFF` | BT personeli | Cihaz, zimmet, talep ve bakım işlemleri; teknik raporlar |
| `EMPLOYEE` | Kurum çalışanı | Kendi cihazları, teslim onayı, kendi talepleri ve bildirimleri |

## Örnek senaryo

1. Ayşe (`EMPLOYEE`) bilgisayarı açılmadığı için kendi cihazını seçerek talep açar.
2. Elif (`IT_STAFF`) talebi görür, önceliğini "Yüksek" yapar ve işleme alır.
3. Elif cihaz için düzeltici bakım açar; bakım başlayınca cihazın durumu otomatik "Bakımda" olur.
4. Bakım tamamlanır, Elif talebi çözüm açıklaması yazarak çözer.
5. Ayşe bildirim alır ve talebin çözüldüğünü görür.
6. Ahmet (`ADMIN`) raporlardan talep ve bakım sayılarını izler.

Bu senaryo, son testte ve sunumda uçtan uca gösterilecek ana akıştır.

## Kapsam (var / yok)

**Var:** Giriş, kayıt ve oturum · Role göre ana sayfa · Cihazlar · Zimmet · Destek talepleri · Bakım · Bildirimler ·
Raporlar · Kullanıcı ve rol yönetimi · Profil ve ayarlar

**Yok (bu sürümde):**

| Konu | Neden |
|---|---|
| Çevrimdışı çalışma | Duyuru online çalışmayı istiyor |
| Telefona anlık (push) bildirim ve e-posta | Bildirimler uygulama içinde listelenir; ek servis gerektirir |
| Dosya ve fotoğraf yükleme | Backend'de dosya saklama yok |
| Parolamı unuttum | E-posta gönderimi gerektirir |
| Satın alma, tedarikçi, garanti servisi, denetim kaydı ekranları | Masaüstü işleri; tabloları veritabanında var, mobil ekranı yapılmayacak |

## Backend ilişkisi (ITOps Manager REST API)

- Backend: Spring Boot REST API + PostgreSQL. Uygulama veritabanına doğrudan bağlanmaz, yalnızca API'yi çağırır.
- Kimlik doğrulama JWT ile yapılır; her istekte token gönderilir.
- **Yetki kararını backend verir.** Mobilde buton gizlemek yalnızca kullanım kolaylığıdır.
- İş kuralları (örneğin bir cihazın aynı anda tek kişide olması) backend ve veritabanında zorlanır.
- Backend, aynı öğrencinin ITOps Manager projesinden bu repoya kopyalanacak ve mobil ihtiyaçlara göre geliştirilecek
  (Adım 4a; buluta alma Adım 4b). Şu an bilinen eksikler: `07-requirements-checklist.md` bölüm 2.
