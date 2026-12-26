import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_colors.dart';
import 'package:itops_mobile/core/app_theme.dart';
import 'package:itops_mobile/core/permissions.dart';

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
          for (final color in modules.of(module).gradient)
            '${module.name} gradyan $color': (ModulePalette.onGradient, color),
        },
      };
      for (final MapEntry(key: pair, value: (a, b)) in pairs.entries) {
        expect(_contrast(a, b), greaterThanOrEqualTo(4.5), reason: pair);
      }
    });

    test('T03 NFR-11 $name: modül renkleri birbirinden farklı', () {
      final accents = {for (final m in AppModule.values) modules.of(m).accent};
      expect(accents, hasLength(AppModule.values.length));
    });
  }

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
        AppSection.profile: AppModule.general,
        AppSection.settings: AppModule.general,
      },
    );
  });
}
