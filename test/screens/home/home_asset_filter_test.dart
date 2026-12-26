import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/screens/home/widgets/summary_card.dart';

import '../../fakes/sample_assets.dart';
import '../assets/asset_test_helpers.dart';

const _assets = '/v1/assets';

void main() {
  Finder card(String name) => find.widgetWithText(SummaryCard, name);
  Finder tab(String name) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(name),
  );

  testWidgets('T13 durum kartı listeyi o filtreyle açar, "Toplam cihaz" '
      'filtreleri temizler (FR-12)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/home');
    const targets = {
      'Müsait': 'AVAILABLE',
      'Zimmetli': 'ASSIGNED',
      'Bakımda': 'IN_MAINTENANCE',
      'Arızalı': 'FAULTY',
      'Toplam cihaz': null,
    };
    for (final MapEntry(key: name, value: status) in targets.entries) {
      await tap(tester, card(name));
      expect(title('Cihazlar'), findsOneWidget);
      expect(
        app.lastTo(_assets).queryParameters['status'],
        status,
        reason: name,
      );
      expect(
        find.text('Durum: $name'),
        status == null ? findsNothing : findsOneWidget,
      );
      await tap(tester, tab('Ana sayfa'));
    }
  });

  testWidgets('T13 filtre elle değişince aynı kart yeniden uygulanır; sekmeye '
      'dönmek uygulamaz (FR-12)', (tester) async {
    final app = await openAt(tester, 'IT_STAFF', '/home');
    await tap(tester, card('Arızalı'));
    // İlk açılışta tek istek gider, önce filtresiz liste yüklenmez.
    expect(app.requestCount(_assets), 1);
    await tap(tester, find.byTooltip('Durum filtresini kaldır'));
    await tester.enterText(find.byType(TextField), 'dell');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(app.lastTo(_assets).queryParameters['q'], 'dell');

    // Sekmeler arasında gezmek kullanıcının filtresini bozmaz.
    final sent = app.requestCount(_assets);
    await tap(tester, tab('Ana sayfa'));
    await tap(tester, tab('Cihazlar'));
    expect(app.requestCount(_assets), sent);

    // Detaya gidip dönmek de bozmaz.
    await tap(tester, find.text('Dell Latitude 5440'));
    await tap(tester, find.byTooltip('Geri'));
    expect(app.requestCount(_assets), sent);

    await tap(tester, tab('Ana sayfa'));
    await tap(tester, card('Arızalı'));
    final query = app.lastTo(_assets).queryParameters;
    expect(query['status'], 'FAULTY');
    expect(query.containsKey('q'), isFalse);
    expect(find.text('dell'), findsNothing);
  });

  testWidgets('T13 liste kaydırılmışken karta dokununca yeni liste baştan '
      'açılır, etkin filtre görünür (FR-12)', (tester) async {
    await openAt(
      tester,
      'ADMIN',
      '/home',
      responses: {
        _assets: ok(
          pageJson([
            for (var id = 1; id <= 20; id++)
              assetListItemJson(id: id, tag: 'A-$id'),
          ]),
        ),
      },
    );
    await tap(tester, card('Toplam cihaz'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsNothing);

    await tap(tester, tab('Ana sayfa'));
    await tap(tester, card('Zimmetli'));
    expect(find.text('Durum: Zimmetli').hitTestable(), findsOneWidget);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
  });
}
