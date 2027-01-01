import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_info.dart';
import 'package:itops_mobile/core/app_motion.dart';
import 'package:itops_mobile/core/app_theme.dart';

import '../fakes/font_reader.dart';

/// Ekran ve bileşenlerde yazılmaması gereken sabit değerler (K1).
final _forbidden = {
  'renk': RegExp(r'Color\(0x|Colors\.(?!transparent)\w+'),
  'yazı boyutu': RegExp(r'fontSize\s*:'),
  'boşluk': RegExp(r'EdgeInsets\.\w+\([^()]*?(?<![\w.])[1-9]'),
  'kutu': RegExp(
    r'(?:SizedBox|Container)(?:\.square)?\([^()]*?(?:width|height|dimension)\s*:\s*[1-9]',
  ),
  'köşe': RegExp(r'(?:circular|elliptical)\(\s*[1-9]'),
  'süre': RegExp(r'Duration\('),
  'kalınlık': RegExp(r'strokeWidth\s*:\s*[1-9]'),
};

List<String> _violations(String path, String source) => [
  for (final MapEntry(key: name, value: pattern) in _forbidden.entries)
    for (final match in pattern.allMatches(source))
      '$path:${source.substring(0, match.start).split('\n').length} $name',
];

void main() {
  test('T01 tarayıcı sabit değeri gerçekten bulur', () {
    expect(_violations('x', 'EdgeInsets.all(13)'), hasLength(1));
    expect(_violations('x', 'SizedBox(\n  height: 7)'), hasLength(1));
    expect(_violations('x', 'color: Colors.red'), hasLength(1));
    expect(_violations('x', 'Duration(milliseconds: 90)'), hasLength(1));
    expect(_violations('x', 'EdgeInsets.all(AppSizes.lg)'), isEmpty);
  });

  test('T01 NFR-11 ekran ve bileşenlerde sabit değer yok', () {
    final found = [
      for (final dir in ['lib/screens', 'lib/widgets'])
        for (final file in Directory(dir).listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            ..._violations(file.path, file.readAsStringSync()).where(
              // Çizimdeki yaylar arayüz köşesi değil, 144 birimlik alandaki
              // koordinatlardır. Dosyanın diğer kuralları geçerlidir.
              (found) =>
                  !(file.path.endsWith('illustration_painter.dart') &&
                      found.endsWith(' köşe')),
            ),
    ];
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('T02 NFR-11 ölçüler docs/05 tablosuyla aynı', () {
    expect(
      [
        AppSizes.xs,
        AppSizes.sm,
        AppSizes.lg,
        AppSizes.xl,
        AppSizes.xxl,
        AppSizes.xxxl,
      ],
      [4, 8, 16, 24, 32, 48],
    );
    expect(AppSizes.radius, 16);
    expect(AppShadows.low.single.offset, const Offset(0, 2));
    expect(AppShadows.low.single.blurRadius, 8);
    expect(AppShadows.high.single.offset, const Offset(0, 8));
    expect(AppShadows.high.single.blurRadius, 24);
  });

  test('T02 NFR-11 yazı boyutları docs/05 tablosuyla aynı', () {
    final text = AppTheme.light.textTheme;
    (double, double, int) spec(TextStyle? s) =>
        (s!.fontSize!, s.fontSize! * s.height!, s.fontWeight!.value);
    expect(spec(text.headlineLarge), (36, 44, 700));
    expect(spec(text.headlineMedium), (28, 36, 700));
    expect(spec(text.titleLarge), (22, 28, 700));
    expect(spec(text.titleMedium), (16, 24, 600));
    expect(spec(text.titleSmall), (14, 20, 600));
    expect(spec(text.bodyMedium), (14, 20, 400));
    expect(spec(text.bodySmall), (12, 16, 400));
    expect(spec(text.labelLarge), (14, 20, 600));
    expect(spec(text.labelMedium), (12, 16, 600));
  });

  test('T07 NFR-12 geçiş süreleri 200-350 ms', () {
    for (final duration in [
      AppMotion.short,
      AppMotion.medium,
      AppMotion.long,
    ]) {
      expect(duration.inMilliseconds, inInclusiveRange(200, 350));
    }
  });

  group('T07 NFR-12 sayfa geçişi', () {
    Future<Duration> pushDuration(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const Text('A')),
      );
      final route = MaterialPageRoute<void>(builder: (_) => const Text('B'));
      tester.state<NavigatorState>(find.byType(Navigator)).push(route);
      await tester.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      return route.transitionDuration;
    }

    testWidgets('300 ms', (tester) async {
      expect(await pushDuration(tester), AppMotion.medium);
    });

    testWidgets('animasyonlar kapalıyken 0', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      expect(await pushDuration(tester), Duration.zero);
    });
  });

  group('T08 NFR-11 Inter', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('tema iki temada da Inter kullanır', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        expect(theme.textTheme.bodyMedium!.fontFamily, 'Inter');
        expect(theme.textTheme.displayLarge!.fontFamily, 'Inter');
      }
    });

    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      test('$weight: Türkçe harfler ve ₺ fontta var', () async {
        final data = await rootBundle.load('assets/fonts/Inter-$weight.ttf');
        final codePoints = readCodePoints(data);
        expect(
          'çğıöşüÇĞİÖŞÜ₺·→…'.runes.where((c) => !codePoints.contains(c)),
          isEmpty,
        );
        expect(
          codePoints.contains(0x4E2D),
          isFalse,
          reason: 'okuyucu denetimi',
        );
      });
    }

    test('T24 FR-70 iki kaynağın lisansı da lisans sayfasındadır', () async {
      AppInfo.registerLicenses();
      final texts = {
        await for (final entry in LicenseRegistry.licenses)
          entry.packages.first: entry.paragraphs.map((p) => p.text).join(' '),
      };
      expect(texts['Inter'], contains('SIL Open Font License'));
      expect(texts['Material Symbols'], contains('Apache License'));
      expect(texts['Material Symbols'], contains('değiştirilmiş bir sürüm'));
    });
  });

  group('T24 NFR-11 tek ikon seti', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test("lib/ içinde Flutter'ın Icons sınıfı kullanılmaz", () {
      final found = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              RegExp(r'(?<![A-Za-z])Icons\.').hasMatch(file.readAsStringSync()))
            file.path,
      ];
      expect(found, isEmpty);
    });

    test('listedeki her ikonun sabiti ve fontta karşılığı var', () async {
      final names = File('tool/icon_names.txt').readAsLinesSync()
        ..removeWhere((line) => line.isEmpty);
      final codes = RegExp(r'0x([0-9a-f]+)')
          .allMatches(File('lib/core/app_icons.dart').readAsStringSync())
          .map((match) => int.parse(match.group(1)!, radix: 16))
          .toSet();
      final font = readCodePoints(
        await rootBundle.load('assets/fonts/MaterialSymbolsRounded-subset.ttf'),
      );
      expect(names.toSet(), hasLength(names.length));
      expect(codes, hasLength(names.length));
      expect(codes.difference(font), isEmpty);
    });
  });

  test('FR-70 sürüm pubspec.yaml ile aynı', () {
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    expect(AppInfo.version, version);
  });
}
