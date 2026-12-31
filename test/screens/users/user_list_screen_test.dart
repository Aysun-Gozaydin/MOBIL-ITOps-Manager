import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/filter_menu.dart';
import 'package:itops_mobile/widgets/module_fab.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _path = '/v1/users';

List<String> _names(WidgetTester tester) => [
  for (final row in tester.widgetList<AppListRow>(find.byType(AppListRow)))
    row.title,
];

Future<void> _choose(WidgetTester tester, String menu, String option) async {
  await tap(
    tester,
    find.byWidgetPredicate((w) => w is FilterMenu && w.name == menu),
  );
  await tap(tester, find.widgetWithText(ListTile, option));
}

void main() {
  const tall = Size(400, 1400);

  testWidgets('T05 onay bekleyen üstte, kalanı backend sırasıyla; "(siz)" ve '
      'dört durum (FR-48, NFR-10)', (tester) async {
    await openAt(tester, 'ADMIN', '/users', size: tall);
    expect(_names(tester), [
      'Işıl Öztürk',
      'Can Aydın',
      'Derya Bulut',
      'Deneme Kişi (siz)',
      'Mert Kaya',
      'Elif Şahin',
    ]);
    expect(find.text('6 kullanıcı'), findsOneWidget);
    // Unvanı olmayanda yalnızca rol.
    expect(find.text('BT Personeli'), findsOneWidget);
    expect(find.text('Uzman · Yönetici'), findsOneWidget);
    final chips = tester.widgetList<StatusChip>(find.byType(StatusChip));
    expect(
      {for (final chip in chips) chip.label},
      {'Onay bekliyor', 'Kapalı', 'Reddedildi', 'Aktif'},
    );
    expect({for (final chip in chips) chip.icon}, hasLength(4));
  });

  testWidgets('T05 arama harf farkını ve Türkçe harfi yok sayar; yeni istek '
      'gitmez (FR-48)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/users', size: tall);
    for (final (text, names) in [
      ('sahin', ['Elif Şahin']),
      ('KISI24', ['Can Aydın']),
      ('muhasebe uzmanı', hasLength(4)),
      ('yokböyle', isEmpty),
    ]) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
      expect(_names(tester), names, reason: text);
    }
    expect(find.text('Bu ölçütlere uyan kullanıcı yok'), findsOneWidget);
    await tap(tester, find.text('Filtreleri temizle'));
    expect(_names(tester), hasLength(6));
    await tap(tester, find.text('Geri al'));
    expect(_names(tester), isEmpty);
    expect(app.requestCount(_path), 1);
  });

  testWidgets('T05 durum ve rol süzgeci birlikte (FR-48)', (tester) async {
    await openAt(tester, 'ADMIN', '/users', size: tall);
    await _choose(tester, 'Durum', 'Aktif');
    expect(_names(tester), ['Deneme Kişi (siz)', 'Mert Kaya', 'Elif Şahin']);
    await _choose(tester, 'Rol', 'BT Personeli');
    expect(_names(tester), ['Mert Kaya']);
    expect(find.text('1 kullanıcı'), findsOneWidget);
    await tap(tester, find.byTooltip('Durum filtresini kaldır'));
    await tap(tester, find.byTooltip('Rol filtresini kaldır'));
    expect(_names(tester), hasLength(6));
  });

  testWidgets('T05 ?filter=pending; bekleyen yoksa kendi mesajı (FR-48)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/users?filter=pending');
    expect(_names(tester), ['Işıl Öztürk']);
    app.responses[_path] = ok([accountJson()]);
    await pullDown(tester, find.byType(AppListRow));
    expect(find.text('Onay bekleyen başvuru yok'), findsOneWidget);
  });

  testWidgets('T05 "Hesap aç" yalnızca yöneticide (FR-48, FR-52, R14)', (
    tester,
  ) async {
    await openAt(tester, 'IT_STAFF', '/users');
    expect(find.byType(AppListRow), findsWidgets);
    expect(find.byType(ModuleFab), findsNothing);
  });

  for (final (label, size) in const [
    ('tablet', Size(800, 1280)),
    ('yatay tablet', Size(1280, 800)),
  ]) {
    testWidgets('T05 $label: "Hesap aç" kaydırmadan da hiçbir satırı örtmez '
        '(FR-48, NFR-05)', (tester) async {
      await openAt(
        tester,
        'ADMIN',
        '/users',
        size: size,
        responses: {
          _path: ok([for (var id = 100; id < 140; id++) accountJson(id: id)]),
        },
      );
      final fab = tester.getRect(find.byType(ModuleFab));
      void expectClear() {
        final viewport = tester.getRect(find.byType(CustomScrollView));
        final rows = tester.renderObjectList<RenderBox>(
          find.byType(StatusChip),
        );
        for (final row in rows) {
          final visible = (row.localToGlobal(Offset.zero) & row.size).intersect(
            viewport,
          );
          if (visible.height <= 0) continue;
          expect(visible.overlaps(fab), isFalse, reason: '$visible, $fab');
        }
      }

      expectClear();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expectClear();
    });
  }

  testWidgets('T05 yükleniyor, hata, tekrar dene (NFR-01)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/users',
      responses: {
        _path: () => Future.delayed(
          const Duration(seconds: 2),
          () => jsonResponse(accountsJson(), 200),
        ),
      },
      settle: false,
    );
    expect(find.byType(SkeletonList), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.byType(AppListRow), findsWidgets);

    app.responses[_path] = networkError;
    await pullDown(tester, find.byType(AppListRow).first);
    // Yenileme hatasında eski liste kalır.
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(find.byType(AppListRow), findsWidgets);
  });

  testWidgets('T05 ilk istek hata verirse "Tekrar dene" (NFR-01)', (
    tester,
  ) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/users',
      responses: {_path: networkError},
    );
    app.responses[_path] = ok(accountsJson());
    await tap(tester, find.text('Tekrar dene'));
    expect(find.byType(AppListRow), findsWidgets);
  });

  for (final size in checkedSizes) {
    testWidgets('T19 liste ${size.width.toInt()} dp, %130 yazı: taşma yok '
        '(NFR-05)', (tester) async {
      await openAt(tester, 'ADMIN', '/users', size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(find.byType(AppListRow), findsWidgets);
    });
  }
}
