# Prompt Günlüğü

> Proje boyunca verilen önemli prompt'lar: proje o an ne durumdaydı, prompt neden verildi, ne sonuç verdi.
> Prompt'lar sohbette verilen asıl isteklerin düzenlenmiş halidir.
> Tüm prompt'ların kısa listesi: [PROMPT_LOG.md](PROMPT_LOG.md)

---

## Kayıt 1: Projenin analizi ve yol haritası

**Tarih:** 2026-12-16

**Projenin durumu:** Repoda yalnızca boş Flutter iskeleti ve içi doldurulmamış doküman şablonları vardı.

**Neden verildi:** Kod yazmadan önce hocanın isterlerini eksiksiz çıkarmak ve işi adımlara bölmek için.

**Prompt:**

> Ekteki metin, Mobil Yazılım Geliştirme dersi dönem projemin duyurusu ve hocamın tüm isterlerini içeriyor.
> Proje repom: github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager
>
> Bir prompt mühendisi gibi çalışarak projeyi PDD yaklaşımıyla, isterleri en iyi karşılayacak şekilde geliştirmemiz gerekiyor.
>
> 1. Önce duyuruyu ve repodaki mevcut yapıyı incele, sistemi tam olarak anla. Gerekirse mevcut yapı değiştirilebilir.
> 2. Hocanın bütün isterlerini çıkar. Projeye her devam ettiğimizde bu isterleri kontrol et.
> 3. Projeyi nasıl anladığını açıkla ve yapılacakları adım adım sırala.

**Sonuç:** 25 maddelik ister listesi, 21 ekranlık plan ve 15 adımlık yol haritası çıktı
([07-requirements-checklist.md](../07-requirements-checklist.md)). Backend'de 4 eksik bulundu: silme işlemi, kayıt akışı,
oturum süresi ve buluta kurulum. Ardından mevcut Spring Boot backend'iyle devam etmeye karar verildi.

---

## Kayıt 2: Prompt günlüğünün kurulması

**Tarih:** 2026-12-16

**Projenin durumu:** Yol haritası ve 54 gereksinim yazılmıştı. Prompt'lar yalnızca tek satırlık özetlerle tutuluyordu.

**Neden verildi:** O özetler bir prompt'un neden verildiğini ve neyi değiştirdiğini anlatmıyordu. Hocanın prompt mühendisliği
sürecini repodan takip edebilmesi gerekiyordu.

**Prompt:**

> Proje boyunca verdiğim önemli prompt'ların tutulduğu bir dosya oluştur. Her kayıtta projenin o anki durumu, prompt'un neden
> verildiği veya neyi düzelttiği, prompt metni ve elde edilen sonuç bulunsun.
>
> Kurallar:
>
> - Her prompt'u değil, yalnızca sonuç getiren önemli adımları kaydet. Kayıtlar ne çok az ne de gereksiz fazla olsun.
> - "Bunu ekleyeyim mi?" diye sor ve yalnızca ben onaylarsam ekle.
> - Bu yöntemi bütün proje süresince uygula.

**Sonuç:** Prompt günlüğü oluşturuldu ve önemli prompt'ların onaydan sonra kaydedilmesi kuralı getirildi.
