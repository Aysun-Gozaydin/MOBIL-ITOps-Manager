import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_info.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

/// T14: Hakkında (FR-70, AC-26).
void main() {
  setUpAll(AppInfo.registerLicenses);

  Future<AppHarness> openAbout(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    setScreen(tester, size, textScale: textScale);
    final app = AppHarness(token: 't');
    app.repo.onFetchMe = () async => sampleUser();
    await app.pump(tester);
    await tapAndSettle(tester, find.text('Diğer'));
    await tapAndSettle(tester, find.text('Hakkında'));
    return app;
  }

  testWidgets('sürüm, geliştirici ve ders görünür', (tester) async {
    await openAbout(tester);
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    expect(find.text('Sürüm $version'), findsOneWidget);
    expect(find.text('Aysun Gözaydın'), findsOneWidget);
    expect(find.text('Mobil Yazılım Geliştirme dönem projesi'), findsOneWidget);
    // Kişisel bilgi olarak yalnızca ad yazılır.
    expect(find.textContaining('@'), findsNothing);
    expect(find.textContaining(RegExp(r'\d{6,}')), findsNothing);
  });

  testWidgets('lisans sayfasında yazı tipi ve ikonlar listelenir', (
    tester,
  ) async {
    await openAbout(tester);
    final button = find.text('Açık kaynak lisansları');
    await tester.ensureVisible(button);
    await tester.tap(button);
    // Lisans dosyaları gerçek zamanlı okunur.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    for (final name in ['Inter', 'Material Symbols']) {
      await tester.scrollUntilVisible(
        find.text(name),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(name), findsOneWidget);
    }
  });

  for (final size in checkedSizes) {
    testWidgets('T16 ${size.width.toInt()} dp, %130 yazı: taşma yok', (
      tester,
    ) async {
      await openAbout(tester, size: size, textScale: 1.3);
      await tester.ensureVisible(find.text('Açık kaynak lisansları'));
      expect(tester.takeException(), isNull);
    });
  }
}
