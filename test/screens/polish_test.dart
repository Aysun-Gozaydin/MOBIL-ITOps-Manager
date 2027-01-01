import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/widgets/app_card.dart';
import 'package:itops_mobile/widgets/app_search_bar.dart';
import 'package:itops_mobile/widgets/form_widgets.dart';
import 'package:itops_mobile/widgets/gradient_header.dart';
import 'package:itops_mobile/widgets/module_badge.dart';
import 'package:itops_mobile/widgets/module_fab.dart';
import 'package:itops_mobile/widgets/section_header.dart';

import '../accessibility/checked_screens.dart';
import '../fakes/fake_http_adapter.dart';
import '../fakes/pump_app.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_user.dart';
import '../fakes/screen_helpers.dart';
import '../golden/golden_support.dart';

// Adım 14, Parça 5: son cila (docs/prompts/release/final-release.md, T04 ve T05).
void main() {
  setUpAll(loadAppFonts);

  for (final section in ['cihaz listesi', 'talep listesi']) {
    for (final (label, size, scale) in const [
      ('telefon', Size(360, 640), 1.0),
      ('telefon, %200 yazı', Size(360, 640), 2.0),
      ('yatay', Size(640, 360), 1.0),
      ('tablet', Size(800, 1000), 1.0),
    ]) {
      testWidgets(
        'T04 $section, $label: mesaj şeridi yüzen düğmeyi örtmez (R08)',
        (tester) async {
          setScreen(tester, size, textScale: scale);
          tester.view.padding = const FakeViewPadding(bottom: 24);
          tester.view.viewPadding = const FakeViewPadding(bottom: 24);
          await checkedScreens
              .firstWhere((s) => s.name == section)
              .open(tester);
          final fab = find.byType(ModuleFab).hitTestable();
          final before = tester.getRect(fab);

          showMessage(tester.element(fab), 'Kaydedildi');
          await tester.pumpAndSettle();

          // SnackBar dış boşluğunu da kaplar; görünen şerit içindeki Material'dir.
          final bar = tester.getRect(
            find
                .descendant(
                  of: find.byType(SnackBar),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(bar.overlaps(tester.getRect(fab)), isFalse);
          expect(tester.getRect(fab), before, reason: 'düğme yerinde kalır');
          expect(bar.top, greaterThanOrEqualTo(0));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('T04 yüzen düğmesi olmayan sekmede şerit altta kalır (R08)', (
    tester,
  ) async {
    setScreen(tester, const Size(360, 640));
    await checkedScreens
        .firstWhere((s) => s.name == 'bildirimler')
        .open(tester);
    showMessage(tester.element(find.byType(NavigationBar)), 'Kaydedildi');
    await tester.pumpAndSettle();
    final bar = tester.getRect(
      find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first,
    );
    final menu = tester.getRect(find.byType(NavigationBar));
    expect(menu.top - bar.bottom, inInclusiveRange(0, 16));
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'T05 seçilemeyen cihazın ikonu yazısı kadar soluk, ${brightness.name} (R08)',
      (tester) async {
        setScreen(tester, const Size(400, 900));
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final app = AppHarness(token: 't');
        app.repo.onFetchMe = () async => sampleUser(role: 'IT_STAFF');
        app.responses['/v1/assets'] = () async => jsonResponse(
          pageJson([
            {...assetListItemJson(id: 1), 'status': 'AVAILABLE'},
            {
              ...assetListItemJson(id: 2),
              'status': 'AVAILABLE',
              'departmentId': 3,
            },
          ]),
          200,
        );
        await app.pump(tester);
        GoRouter.of(tester.element(find.byType(Scaffold).last))
            .go('/assignments/new');
        await tester.pumpAndSettle();
        await tapAndSettle(tester, find.text('Cihaz *'));

        double fadeOf(Finder row) => tester
            .widgetList<Opacity>(
              find.ancestor(
                of: find.descendant(of: row, matching: find.byType(IconBox)),
                matching: find.descendant(
                  of: row,
                  matching: find.byType(Opacity),
                ),
              ),
            )
            .fold(1, (value, widget) => value * widget.opacity);

        final rows = find.ancestor(
          of: find.byType(IconBox),
          matching: find.byType(ListTile),
        );
        expect(rows, findsNWidgets(2));
        expect(fadeOf(rows.first), 1);
        final title = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find
                .descendant(of: rows.last, matching: find.byType(Text))
                .first,
            matching: find.byType(RichText),
          ),
        );
        expect(fadeOf(rows.last), closeTo(title.text.style!.color!.a, 0.01));
      },
    );
  }

  // Yatay telefonda çentik ve gezinme çubuğu yanlardadır; içerik ikisinden de kenar boşluğu kadar uzakta durur.
  const notch = 50.0;
  void setNotch(WidgetTester tester, double width) {
    setScreen(tester, Size(width, 400));
    const padding = FakeViewPadding(left: notch, right: notch);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
  }

  for (final screen in checkedScreens) {
    testWidgets('T06 ${screen.name}: yatayda içerik çentiğe girmez (NFR-05)', (
      tester,
    ) async {
      setNotch(tester, 860);
      await screen.open(tester);
      final content = find.byWidgetPredicate(
        (w) =>
            w is AppCard ||
            w is GradientHeader ||
            w is AppSearchBar ||
            w is TextFormField ||
            w is FilledButton ||
            w is SectionHeader ||
            w is IconBox,
      );
      expect(content.evaluate(), isNotEmpty);
      for (final element in content.evaluate()) {
        final rect = tester.getRect(
          find.byElementPredicate((e) => e == element),
        );
        final name = '${element.widget.runtimeType} $rect';
        // Alt çubuktaki düğmenin payı 4 dp'dir, altı ayrıca güvenli alandadır.
        expect(rect.left, greaterThanOrEqualTo(notch + 4), reason: name);
        expect(
          rect.right,
          lessThanOrEqualTo(860 - notch - 4 + 0.01),
          reason: name,
        );
        if (element.widget is AppCard || element.widget is GradientHeader) {
          expect(rect.left, greaterThanOrEqualTo(notch + 16), reason: name);
          expect(
            rect.right,
            lessThanOrEqualTo(860 - notch - 16 + 0.01),
            reason: name,
          );
        }
      }
    });
  }

  for (final (name, content) in [
    ('cihaz listesi', find.byType(AppSearchBar)),
    ('talep listesi', find.byType(AppSearchBar)),
    ('bildirimler', find.byType(SectionHeader)),
    ('diğer', find.byType(AppCard)),
  ]) {
    for (final width in [860.0, 1000.0, 1280.0]) {
      testWidgets(
        'T06 $name, ${width.round()} dp: başlık içerikle aynı hizada (NFR-05)',
        (tester) async {
          setNotch(tester, width);
          await checkedScreens.firstWhere((s) => s.name == name).open(tester);
          final title = find.descendant(
            of: find.byType(AppBar),
            matching: find.byType(Text),
          );
          expect(
            tester.getTopLeft(title.first).dx,
            closeTo(tester.getTopLeft(content.first).dx, 0.5),
          );
        },
      );
    }
  }

  testWidgets(
    'T06 denetim ayrıntısında metin düğmesi yazılarla aynı hizada (NFR-05)',
    (tester) async {
      setScreen(tester, const Size(400, 900));
      await checkedScreens
          .firstWhere((s) => s.name == 'denetim kaydı')
          .open(tester);
      await tapAndSettle(tester, find.textContaining('Güncellendi').first);
      expect(
        tester.getTopLeft(find.textContaining('Değişmeyen')).dx,
        closeTo(tester.getTopLeft(find.text('İşlemi yapan')).dx, 0.5),
      );
    },
  );
}
