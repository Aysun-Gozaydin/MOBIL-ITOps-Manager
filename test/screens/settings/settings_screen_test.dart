import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _route = '/settings';

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

/// İşaretli tema seçeneği.
String _selected(WidgetTester tester) {
  final tile = tester.widget<ListTile>(
    find.ancestor(
      of: find.byIcon(AppIcons.check),
      matching: find.byType(ListTile),
    ),
  );
  expect(tile.selected, isTrue);
  return (tile.title! as Text).data!;
}

void main() {
  testWidgets('T19 ilk kurulumda "Sistem"; seçim temayı hemen değiştirir ve '
      'saklanır (FR-54)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    expect(title('Ayarlar'), findsOneWidget);
    expect(_selected(tester), 'Sistem');
    expect(_brightness(tester), Brightness.light);

    await tap(tester, find.text('Koyu'));
    expect(_selected(tester), 'Koyu');
    expect(_brightness(tester), Brightness.dark);
    expect(app.settingsStorage.themeMode, 'dark');
    // Yönlendirici yeniden kurulmadı: ekran açık.
    expect(title('Ayarlar'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('T19 telefon koyuyken "Açık" seçilebilir, "Sistem" telefonu '
      'izler (FR-54)', (tester) async {
    final platform = tester.platformDispatcher
      ..platformBrightnessTestValue = Brightness.dark;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    await openAt(tester, 'ADMIN', _route);
    expect(_brightness(tester), Brightness.dark);
    await tap(tester, find.text('Açık'));
    expect(_brightness(tester), Brightness.light);
    await tap(tester, find.text('Sistem'));
    expect(_brightness(tester), Brightness.dark);
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(_brightness(tester), Brightness.light);
  });

  testWidgets('T19 tema değişince açık sekmenin kaydırma yeri korunur '
      '(FR-54)', (tester) async {
    await openAt(
      tester,
      'ADMIN',
      '/assets',
      responses: {
        '/v1/assets': ok(
          pageJson([
            for (var id = 1; id <= 20; id++) assetListItemJson(id: id),
          ], total: 20),
        ),
      },
    );
    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
    double offset() => tester
        .state<ScrollableState>(
          find
              .ancestor(
                of: find.byType(AppListRow).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    await tester.drag(find.byType(AppListRow).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    final before = offset();
    expect(before, greaterThan(0));

    await tap(tester, tab('Diğer'));
    await tap(tester, find.text('Ayarlar'));
    await tap(tester, find.text('Koyu'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(title('Diğer'), findsOneWidget);
    await tap(tester, tab('Cihazlar'));
    expect(offset(), before);
    expect(_brightness(tester), Brightness.dark);
  });

  testWidgets('T19 kayıtlı tema ilk karede uygulanır (FR-54, AC-22)', (
    tester,
  ) async {
    final app = AppHarness(token: 't')..settingsStorage.themeMode = 'dark';
    app.repo.onFetchMe = () async => sampleUser();
    final seen = <Brightness>{};
    // Her karede çizilen tema toplanır; açık tema hiç görünmemelidir.
    var collecting = true;
    void collect(Duration _) {
      // Kare dinleyicisi kaldırılamaz; sonraki testlerde bir şey yapmasın.
      if (!collecting) return;
      final scaffold = find.byType(Scaffold);
      if (scaffold.evaluate().isNotEmpty) seen.add(_brightness(tester));
    }

    tester.binding.addPersistentFrameCallback(collect);
    await app.pump(tester);
    collecting = false;
    expect(title('Ana sayfa'), findsOneWidget);
    expect(seen, {Brightness.dark});
  });

  testWidgets('T19 telefona yazılamazsa tema uygulanır ve kullanıcı bilir '
      '(FR-54)', (tester) async {
    final app = await openAt(tester, 'ADMIN', _route);
    app.settingsStorage.failsToWrite = true;
    await tap(tester, find.text('Koyu'));
    expect(_brightness(tester), Brightness.dark);
    expect(
      find.text(
        'Seçiminiz kaydedilemedi, uygulama kapanınca eski görünüme döner.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('T20 çıkış Ayarlar\'dadır, tema silinmez (FR-08)', (
    tester,
  ) async {
    final app = await openAt(tester, 'IT_STAFF', _route);
    await tap(tester, find.text('Koyu'));
    expect(find.text(sampleUser().email), findsOneWidget);
    await tap(tester, find.text('Çıkış yap'));
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(app.storage.token, isNull);
    expect(app.settingsStorage.themeMode, 'dark');
    expect(_brightness(tester), Brightness.dark);
  });

  testWidgets('T21 Yardım, tanıtım ve Hakkında açılıp Ayarlar\'a döner; ekran '
      'sunucuya istek atmaz (FR-68 - FR-70)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', _route);
    final requests = app.requests.length;
    for (final (row, page) in [
      ('Yardım', 'Yardım'),
      ('Hakkında', 'Hakkında'),
    ]) {
      await tap(tester, find.text(row));
      expect(title(page), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(title('Ayarlar'), findsOneWidget);
    }
    await tap(tester, find.text('Tanıtımı yeniden göster'));
    expect(title('Tanıtım'), findsOneWidget);
    await tap(tester, find.text('Atla'));
    expect(title('Ayarlar'), findsOneWidget);
    expect(app.requests, hasLength(requests));
  });

  for (final size in checkedSizes) {
    testWidgets('T22 Ayarlar ${size.width.toInt()}×${size.height.toInt()} dp, '
        '%130 yazı: taşma yok (NFR-05)', (tester) async {
      await openAt(tester, 'ADMIN', _route, size: size, textScale: 1.3);
      await tap(tester, find.text('Koyu'));
      await tester.ensureVisible(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
