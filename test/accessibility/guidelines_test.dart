import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_theme.dart';

import '../fakes/screen_helpers.dart';
import '../golden/golden_support.dart';
import 'checked_screens.dart';

// T01: Flutter'ın erişilebilirlik kılavuzları (docs/prompts/final-release.md bölüm 7).

const _guidelines = {
  'etiket': labeledTapTargetGuideline,
  'dokunma alanı': androidTapTargetGuideline,
  'kontrast': textContrastGuideline,
};

/// Arama çubuğunun gölgesine düşen kısa yazı. Kılavuz en sık iki rengi (zemin ve gölge) karşılaştırıp yazının
/// rengini hiç görmez; onun yerine aşağıdaki "gölgedeki yazı" testi vardır.
const _onShadow = 'label: "Ad, e-posta veya unvan"';

/// Dokunulabildiği halde türü (düğme, yazı alanı, anahtar ...) söylenmeyen ve aynı yazıyı iki kez okuyan öğeler. Flutter'ın kılavuzları bunu
/// denetlemez; TalkBack turunda bulundu (2026-12-29).
List<String> _roleProblems(SemanticsNode node) {
  final data = node.getSemanticsData();
  final lines = data.label.split('\n');
  final flags = data.flagsCollection;
  final hasRole =
      flags.isButton ||
      flags.isTextField ||
      flags.isLink ||
      flags.isSlider ||
      flags.isInMutuallyExclusiveGroup ||
      flags.isChecked != CheckedState.none ||
      flags.isToggled != Tristate.none ||
      data.role == SemanticsRole.tab;
  final children = <SemanticsNode>[];
  node.visitChildren((child) {
    children.add(child);
    return true;
  });
  return [
    if (data.hasAction(SemanticsAction.tap) &&
        !hasRole &&
        !node.isMergedIntoParent)
      'türü yok: "${data.label.replaceAll('\n', ' / ')}"',
    for (var i = 1; i < lines.length; i++)
      if (lines[i].isNotEmpty && lines[i] == lines[i - 1])
        'iki kez okunuyor: "${lines[i]}"',
    for (final child in children) ..._roleProblems(child),
  ];
}

/// Üç kılavuzu ve öğe türünü da çalıştırır; ilk hatada durmaz.
Future<void> expectAccessible(WidgetTester tester) async {
  final problems = <String>[];
  for (final MapEntry(key: name, value: guideline) in _guidelines.entries) {
    final result = await guideline.evaluate(tester);
    if (result.passed) continue;
    final reason = result.reason!;
    final isOnlyShadow =
        guideline == textContrastGuideline &&
        reason.contains(_onShadow) &&
        'Expected contrast'.allMatches(reason).length == 1;
    if (!isOnlyShadow) problems.add('$name: $reason');
  }
  final root = tester.binding.renderViews.single.owner!.semanticsOwner!;
  problems.addAll(_roleProblems(root.rootSemanticsNode!));
  expect(problems, isEmpty, reason: problems.join('\n'));
}

void main() {
  // Kontrast gerçek yazı tipiyle ölçülür.
  setUpAll(loadAppFonts);

  for (final screen in checkedScreens) {
    for (final brightness in Brightness.values) {
      testWidgets('T01 ${screen.name}, ${brightness.name} (NFR-10, NFR-11)', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        // Uzun görünüm: kaydırınca görünen kısımlar da denetlenir.
        setScreen(tester, const Size(400, 2600));
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        // Flutter testte gölgeyi opak çizer; kontrast ölçümü onu zemin sanırdı.
        debugDisableShadows = false;
        try {
          await screen.open(tester);
          await expectAccessible(tester);
        } finally {
          debugDisableShadows = true;
          semantics.dispose();
        }
      });
    }
  }

  testWidgets('T01 arama alanının adı bir kez okunur (NFR-10)', (tester) async {
    final semantics = tester.ensureSemantics();
    setScreen(tester, const Size(400, 800));
    await checkedScreens
        .firstWhere((s) => s.name == 'cihaz listesi')
        .open(tester);
    final field = find.byType(TextField);
    expect(find.semantics.byLabel('Cihaz ara…'), findsOne);
    // Yazılınca ipucu kaybolur, ad kalır.
    await tester.enterText(field, 'a');
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Cihaz ara…'), findsOne);
    semantics.dispose();
  });

  test('T01 arama çubuğunun gölgesindeki yazı en az 4,5:1 (NFR-11)', () {
    final colors = AppTheme.light.colorScheme;
    // En kötü durum: gölgenin bulanıklaşmamış, tam koyu hali.
    final background = Color.alphaBlend(
      AppShadows.search.single.color,
      colors.surface,
    );
    final text = colors.onSurfaceVariant.computeLuminance();
    final contrast = (background.computeLuminance() + 0.05) / (text + 0.05);
    expect(contrast, greaterThanOrEqualTo(4.5));
  });
}
