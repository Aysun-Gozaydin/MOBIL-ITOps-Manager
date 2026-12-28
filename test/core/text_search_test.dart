import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/text_search.dart';

void main() {
  test('T11 Türkçe harf ve büyük-küçük harf farkı kalkar (FR-24)', () {
    for (final text in ['Işık', 'ISIK', 'ışık', 'isik', 'İŞIK']) {
      expect(foldForSearch(text), 'isik', reason: text);
    }
    expect(foldForSearch('ÇĞÖÜ çğöü'), 'cgou cgou');
  });

  test(
    'T12 benzer ad: yalnızca büyük-küçük harf farkı yok sayılır (FR-56)',
    () {
      for (final name in ['yazıcı', 'YAZICI', ' Yazıcı ']) {
        expect(isSameName(name, 'Yazıcı'), isTrue, reason: name);
      }
      expect(isSameName('PRINTER', 'printer'), isTrue);
      expect(isSameName('İSTANBUL', 'istanbul'), isTrue);
      // Farklı harf farklı addır.
      expect(isSameName('Kaşa', 'Kasa'), isFalse);
      expect(isSameName('Yazıcılar', 'Yazıcı'), isFalse);
    },
  );
}
