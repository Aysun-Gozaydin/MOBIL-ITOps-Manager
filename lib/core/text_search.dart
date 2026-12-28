/// İki ad yalnızca büyük-küçük harfle mi ayrılıyor? Backend bunu yakalamaz: "yazıcı" ile "Yazıcı"
/// ayrı kayıt olabilir (administration.md iş kuralı 2). I, İ, ı ve i bir sayılır; Dart Türkçe
/// kuralı bilmez, "YAZICI" sözcüğünü "yazici" yapar.
bool isSameName(String a, String b) {
  String fold(String name) =>
      name.trim().replaceAll(RegExp('[Iİı]'), 'i').toLowerCase();
  return fold(a) == fold(b);
}

/// Telefonda yapılan aramalar için metni sadeleştirir: büyük-küçük harf ve Türkçe harf farkı kalkar.
/// "OTURUM", "sifre" ve "ŞİFRE" gibi yazımlar aynı sonucu bulur.
String foldForSearch(String text) {
  const plain = {
    'ı': 'i', 'I': 'i', 'İ': 'i', 'ş': 's', 'Ş': 's', 'ğ': 'g', 'Ğ': 'g', //
    'ü': 'u', 'Ü': 'u', 'ö': 'o', 'Ö': 'o', 'ç': 'c', 'Ç': 'c',
  };
  return text.split('').map((c) => plain[c] ?? c).join().toLowerCase();
}
