import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_info.dart';
import 'package:itops_mobile/core/app_motion.dart';
import 'package:itops_mobile/core/app_theme.dart';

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
            ..._violations(file.path, file.readAsStringSync()),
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
        final codePoints = _codePoints(data);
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

    test('FR-70 lisans metni lisans sayfasına eklenir', () async {
      AppInfo.registerLicenses();
      final inter = await LicenseRegistry.licenses.firstWhere(
        (entry) => entry.packages.contains('Inter'),
      );
      final text = inter.paragraphs.map((p) => p.text).join(' ');
      expect(text, contains('SIL Open Font License'));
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

/// TrueType `cmap` tablosundaki (biçim 12) karakterler.
Set<int> _codePoints(ByteData data) {
  final result = <int>{};
  for (var i = 0; i < data.getUint16(4); i++) {
    final record = 12 + 16 * i;
    if (data.getUint32(record) != 0x636D6170) continue; // 'cmap'
    final cmap = data.getUint32(record + 8);
    for (var j = 0; j < data.getUint16(cmap + 2); j++) {
      final table = cmap + data.getUint32(cmap + 8 + 8 * j);
      if (data.getUint16(table) != 12) continue;
      for (var g = 0; g < data.getUint32(table + 12); g++) {
        final group = table + 16 + 12 * g;
        for (
          var c = data.getUint32(group);
          c <= data.getUint32(group + 4);
          c++
        ) {
          result.add(c);
        }
      }
    }
  }
  return result;
}
