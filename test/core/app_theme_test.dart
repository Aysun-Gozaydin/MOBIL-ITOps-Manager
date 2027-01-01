import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/core/permissions.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/widgets/app_illustration.dart';
import 'package:itops_mobile/widgets/initials_avatar.dart';

/// WCAG 2 kontrast oranı.
double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final name = theme.brightness.name;
    final scheme = theme.colorScheme;
    final modules = theme.extension<ModuleColors>()!;
    final statuses = theme.extension<StatusColors>()!;

    test('T03 NFR-11 $name: bütün yazılar en az 4,5:1', () {
      final pairs = <String, (Color, Color)>{
        'ana yazı': (scheme.onSurface, scheme.surface),
        'ikincil yazı': (
          scheme.onSurfaceVariant,
          scheme.surfaceContainerHighest,
        ),
        'hata': (scheme.error, scheme.surface),
        'ana renk': (scheme.onPrimary, scheme.primary),
        for (final tone in StatusTone.values)
          'durum ${tone.name}': statuses.of(tone),
        for (final module in AppModule.values) ...{
          '${module.name} vurgu': (
            modules.of(module).onAccent,
            modules.of(module).accent,
          ),
          '${module.name} yüzeyde': (
            modules.of(module).accent,
            scheme.surfaceContainerHighest,
          ),
          '${module.name} zemin': (
            modules.of(module).onContainer,
            modules.of(module).container,
          ),
          for (final (name, text) in [
            ('yazı', theme.colorScheme.onSurface),
            ('açıklama', theme.colorScheme.onSurfaceVariant),
            ('uyarı sayısı', theme.colorScheme.error),
          ])
            '${module.name} sayı kartı $name': (
              text,
              modules
                  .of(module)
                  .tint(AppSurfaces.card(theme.colorScheme), theme.brightness),
            ),
          for (final color in modules.of(module).gradient)
            '${module.name} gradyan $color': (ModulePalette.onGradient, color),
        },
      };
      for (final MapEntry(key: pair, value: (a, b)) in pairs.entries) {
        expect(_contrast(a, b), greaterThanOrEqualTo(4.5), reason: pair);
      }
    });

    test(
      'T19 NFR-10 $name: grafik renkleri kart yüzeyinde en az 3:1 (K16)',
      () {
        final surface = AppSurfaces.card(scheme);
        final charts = theme.extension<ChartColors>()!;
        final colors = <String, Color>{
          'birinci seri': charts.first,
          'ikinci seri': charts.second,
          // Ç1 ve Ç6: durum etiketinin yazı tonu.
          for (final tone in StatusTone.values)
            'durum ${tone.name}': statuses.of(tone).$2,
        };
        for (final MapEntry(key: use, value: color) in colors.entries) {
          expect(
            _contrast(color, surface),
            greaterThanOrEqualTo(3),
            reason: use,
          );
        }
      },
    );

    test('T30 NFR-10 $name: avatar harfleri en az 4,5:1 (K28)', () {
      final lowest = <bool, double>{};
      for (final onGradient in [false, true]) {
        for (final module in AppModule.values) {
          final (background, letters) = InitialsAvatar.colorsOf(
            modules.of(module),
            onGradient: onGradient,
          );
          final value = _contrast(background, letters);
          expect(value, greaterThanOrEqualTo(4.5), reason: module.name);
          if (value < (lowest[onGradient] ?? 99)) lowest[onGradient] = value;
        }
      }
      final (background, letters) = InitialsAvatar.colorsOf(
        modules.of(AppModule.general),
        onGradient: false,
      );
      // docs/05'te yazan değerler.
      expect(_contrast(background, letters), closeTo(7.24, 0.01));
      final (white, indigo) = InitialsAvatar.colorsOf(
        modules.of(AppModule.general),
        onGradient: true,
      );
      expect(_contrast(white, indigo), closeTo(10.39, 0.01));
      printOnFailure('en düşük: $lowest');
    });

    test('T20 FR-75 $name: beş cihaz türünün ikon ve rengi farklı (K18)', () {
      final styles = {
        for (final type in SpecType.values) type: type.colors(theme.brightness),
      };
      expect({for (final t in SpecType.values) t.icon}, hasLength(5));
      expect({for (final s in styles.values) s.$1}, hasLength(5));
      for (final MapEntry(key: type, value: (a, b)) in styles.entries) {
        expect(_contrast(a, b), greaterThanOrEqualTo(4.5), reason: type.name);
      }
    });

    test('T18 T23 $name: kart zeminden ayrılır, çizimin dolgusu soluktur', () {
      final card = AppSurfaces.card(scheme);
      expect(card, isNot(scheme.surface));
      expect(AppShadows.card, hasLength(2));
      expect(AppIllustration.fillOf(scheme), card);
      expect(HSLColor.fromColor(card).saturation, lessThanOrEqualTo(0.15));
    });

    test('T03 NFR-11 $name: modül renkleri birbirinden farklı', () {
      final accents = {for (final m in AppModule.values) modules.of(m).accent};
      expect(accents, hasLength(AppModule.values.length));
    });
  }

  test('T11 açılışın koyu zemininde yazılar en az 4,5:1 (K3)', () {
    final scheme = AppTheme.dark.colorScheme;
    final gradient = AppTheme.dark
        .extension<ModuleColors>()!
        .of(AppModule.general)
        .gradient;
    for (final background in gradient) {
      for (final text in [
        ModulePalette.onGradient,
        scheme.onSurface,
        scheme.onSurfaceVariant,
        scheme.error,
      ]) {
        expect(_contrast(background, text), greaterThanOrEqualTo(4.5));
      }
    }
    // Android'in ilk karesi aynı renktir.
    final xml = File('android/app/src/main/res/values/colors.xml')
        .readAsStringSync();
    final first = gradient.first.toARGB32() & 0xFFFFFF;
    expect(
      xml.toUpperCase(),
      contains('#${first.toRadixString(16)}'.toUpperCase()),
    );
  });

  test('T03 açık temada ana renk #283593', () {
    expect(AppTheme.light.colorScheme.primary, const Color(0xFF283593));
  });

  test('T03 bölümlerin modülü', () {
    expect(
      {for (final s in AppSection.values) s: AppModule.of(s)},
      {
        AppSection.home: AppModule.general,
        AppSection.assets: AppModule.assets,
        AppSection.tickets: AppModule.tickets,
        AppSection.notifications: AppModule.general,
        AppSection.more: AppModule.general,
        AppSection.assignments: AppModule.assignments,
        AppSection.maintenance: AppModule.maintenance,
        AppSection.reports: AppModule.reports,
        AppSection.users: AppModule.management,
        AppSection.categories: AppModule.management,
        AppSection.departments: AppModule.management,
        AppSection.audit: AppModule.management,
        AppSection.profile: AppModule.general,
        AppSection.settings: AppModule.general,
        AppSection.help: AppModule.general,
        AppSection.about: AppModule.general,
      },
    );
  });

  test('T03 NFR-11 rolün avatar rengi: üçü farklı, iki temada en az 4,5:1', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final modules = theme.extension<ModuleColors>()!;
      final colors = [
        for (final role in UserRole.values)
          InitialsAvatar.colorsOf(
            modules.of(InitialsAvatar.moduleOf(role)),
            onGradient: false,
          ),
      ];
      expect({for (final (background, _) in colors) background}, hasLength(3));
      for (final (background, letters) in colors) {
        expect(_contrast(background, letters), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
