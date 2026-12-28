import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_theme.dart';

import '../fakes/pump_app.dart';

/// Golden testlerinde gerçek yazı tipleri gerekir; yoksa yazılar kutu olarak çizilir.
Future<void> loadAppFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

const goldenSizes = {'telefon': Size(360, 800), 'tablet': Size(800, 1280)};

/// Sahneyi açık ve koyu temada, telefon ve tablet boyutunda karşılaştırır (4 görüntü).
/// [phoneHeight], telefona sığmayan uzun sahneler içindir.
void goldenScene(String name, Widget Function() build, {double? phoneHeight}) {
  for (final MapEntry(key: device, value: base) in goldenSizes.entries) {
    final size = device == 'telefon' && phoneHeight != null
        ? Size(base.width, phoneHeight)
        : base;
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final mode = theme.brightness == Brightness.light ? 'acik' : 'koyu';
      testWidgets('$name $device $mode', (tester) async {
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        // Flutter testte gölgeyi düz kenarlı çizer; görüntüde gerçeği görünsün.
        debugDisableShadows = false;
        try {
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: (context, page) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: page!,
              ),
              home: build(),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('images/$name-$device-$mode.png'),
          );
        } finally {
          debugDisableShadows = true;
        }
      });
    }
  }
}

/// Uygulamanın gerçek ekranını sahte sunucuyla açıp dört görüntüyle karşılaştırır.
/// [open], ekranı istenen sayfaya getirir; [devices] verilirse yalnızca o boyutlar çizilir. Animasyonlar kapalı, saat sabittir ([AppHarness.now]).
void goldenApp(
  String name, {
  required AppHarness Function() harness,
  Future<void> Function(WidgetTester tester)? open,
  Set<String> devices = const {'telefon', 'tablet'},
}) {
  for (final device in devices) {
    final size = goldenSizes[device]!;
    for (final brightness in Brightness.values) {
      final mode = brightness == Brightness.light ? 'acik' : 'koyu';
      testWidgets('$name $device $mode', (tester) async {
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = size * 2;
        addTearDown(tester.view.reset);
        final platform = tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            disableAnimations: true,
          );
        addTearDown(platform.clearPlatformBrightnessTestValue);
        addTearDown(platform.clearAccessibilityFeaturesTestValue);
        debugDisableShadows = false;
        try {
          await harness().pump(tester);
          await open?.call(tester);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('images/$name-$device-$mode.png'),
          );
        } finally {
          debugDisableShadows = true;
        }
      });
    }
  }
}
