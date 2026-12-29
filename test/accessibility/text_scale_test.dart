import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/screen_helpers.dart';
import '../golden/golden_support.dart';
import 'checked_screens.dart';

// T02: büyük yazıda taşma. Taşma, Flutter'da test hatasıdır; ayrıca beklenti gerekmez.

void main() {
  setUpAll(loadAppFonts);

  for (final screen in checkedScreens) {
    for (final scale in [1.3, 2.0]) {
      for (final (name, size) in const [
        ('360 dp', Size(360, 640)),
        // Kaydırılarak görünen kısımlar da çizilsin.
        ('360 dp, sayfanın tamamı', Size(360, 4000)),
        ('yatay', Size(640, 360)),
      ]) {
        testWidgets(
          'T02 ${screen.name}, %${(scale * 100).round()} yazı, $name (NFR-05, NFR-10)',
          (tester) async {
            setScreen(tester, size, textScale: scale);
            await screen.open(tester);
          },
        );
      }
    }
  }

  for (final scale in [1.3, 2.0]) {
    testWidgets(
      'T02 %${(scale * 100).round()} yazıda satırın alt yazısı kesilmez (NFR-10)',
      (tester) async {
        setScreen(tester, const Size(360, 640), textScale: scale);
        await checkedScreens
            .firstWhere((s) => s.name == 'cihaz listesi')
            .open(tester);
        final details = tester.renderObject<RenderParagraph>(
          find.textContaining('A-0001 · '),
        );
        expect(details.didExceedMaxLines, isFalse);
      },
    );
  }
}
