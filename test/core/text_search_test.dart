import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/text_search.dart';

void main() {
  test('T11 Türkçe harf ve büyük-küçük harf farkı kalkar (FR-24)', () {
    for (final text in ['Işık', 'ISIK', 'ışık', 'isik', 'İŞIK']) {
      expect(foldForSearch(text), 'isik', reason: text);
    }
    expect(foldForSearch('ÇĞÖÜ çğöü'), 'cgou cgou');
  });
}
