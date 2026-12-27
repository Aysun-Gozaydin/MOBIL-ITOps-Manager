/// Telefonda yapılan aramalar için metni sadeleştirir: büyük-küçük harf ve Türkçe harf farkı kalkar.
/// "OTURUM", "sifre" ve "ŞİFRE" gibi yazımlar aynı sonucu bulur.
String foldForSearch(String text) {
  const plain = {
    'ı': 'i', 'I': 'i', 'İ': 'i', 'ş': 's', 'Ş': 's', 'ğ': 'g', 'Ğ': 'g', //
    'ü': 'u', 'Ü': 'u', 'ö': 'o', 'Ö': 'o', 'ç': 'c', 'Ç': 'c',
  };
  return text.split('').map((c) => plain[c] ?? c).join().toLowerCase();
}
