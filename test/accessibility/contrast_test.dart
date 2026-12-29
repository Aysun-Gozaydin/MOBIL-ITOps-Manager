// Kılavuz kontrastı çizilen piksellerden ölçer. Linux küçük yazının kenarını farklı yumuşatır ve doğru renk
// orada soluk ölçülür; golden testleri gibi yalnızca bu Mac'te çalışır. Renk çiftleri CI'da app_theme_test.dart'tadır.
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/screen_helpers.dart';
import '../golden/golden_support.dart';
import 'checked_screens.dart';

/// Arama çubuğunun gölgesine düşen kısa yazı. Kılavuz en sık iki rengi (zemin ve gölge) karşılaştırıp yazının
/// rengini hiç görmez; onun yerine guidelines_test.dart içindeki "gölgedeki yazı" testi vardır.
const _onShadow = 'label: "Ad, e-posta veya unvan"';

void main() {
  setUpAll(loadAppFonts);

  for (final screen in checkedScreens) {
    for (final brightness in Brightness.values) {
      testWidgets('T01 kontrast ${screen.name}, ${brightness.name} (NFR-11)', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        setScreen(tester, const Size(400, 2600));
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        // Flutter testte gölgeyi opak çizer; ölçüm onu zemin sanırdı.
        debugDisableShadows = false;
        try {
          await screen.open(tester);
          final result = await textContrastGuideline.evaluate(tester);
          final reason = result.reason ?? '';
          final isOnlyShadow =
              reason.contains(_onShadow) &&
              'Expected contrast'.allMatches(reason).length == 1;
          expect(result.passed || isOnlyShadow, isTrue, reason: reason);
        } finally {
          debugDisableShadows = true;
          semantics.dispose();
        }
      });
    }
  }
}
