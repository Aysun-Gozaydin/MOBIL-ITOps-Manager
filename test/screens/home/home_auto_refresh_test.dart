import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/repositories/asset_repository.dart';
import 'package:itops_mobile/widgets/stat_card.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_summaries.dart';
import '../../fakes/sample_tickets.dart';
import '../assets/asset_test_helpers.dart';

const _me = '/v1/reports/me';
const _overview = '/v1/reports/overview';
const _unread = '/v1/notifications/unread-count';
const _assetStatus = '/v1/assets/1/status';

int _count(WidgetTester tester, String title) => tester
    .widgetList<StatCard>(find.byType(StatCard))
    .singleWhere((card) => card.title == title)
    .count;

Finder _tab(String name) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(name));

Future<ResponseBody> Function() _faulty(int count) => ok({
  ...overviewJson(),
  'summary': {...orgSummaryJson(), 'faultyAssets': count},
});

void main() {
  /// Açık olan ekrandan bağımsız olarak bir cihazın durumunu değiştirir.
  Future<void> changeAsset(WidgetTester tester) async {
    final context = tester.element(find.byType(Scaffold).first);
    final change = context.read<AssetRepository>().changeStatus(
      1,
      AssetStatus.faulty,
    );
    // Cevap ancak test saati ilerleyince gelir.
    await tester.pumpAndSettle();
    await change;
  }

  Future<AppHarness> openHome(WidgetTester tester, String role) => openAt(
    tester,
    role,
    '/home',
    responses: {_assetStatus: ok(assetDetailJson())},
  );

  testWidgets('T15 başka sekmede iki kayıt değişti: dönünce tek istek, yeni '
      'sayı, rozet istenmez (FR-11, NFR-02)', (tester) async {
    final app = await openHome(tester, 'ADMIN');
    await tap(tester, _tab('Cihazlar'));
    final before = app.requestCount(_overview);
    final badge = app.requestCount(_unread);
    await changeAsset(tester);
    await changeAsset(tester);
    expect(app.requestCount(_overview), before);

    app.responses[_overview] = _faulty(8);
    await tap(tester, _tab('Ana sayfa'));
    expect(app.requestCount(_overview), before + 1);
    expect(app.requestCount(_unread), badge);
    expect(_count(tester, 'Arızalı'), 8);

    // Sayılar güncel: yeniden gidip gelmek istek göndermez.
    await tap(tester, _tab('Cihazlar'));
    await tap(tester, _tab('Ana sayfa'));
    expect(app.requestCount(_overview), before + 1);
  });

  testWidgets('T15 kayıt değişmediyse sekme ve detay dönüşünde istek yok '
      '(NFR-02)', (tester) async {
    final app = await openHome(tester, 'IT_STAFF');
    final before = app.requestCount(_overview);
    await tap(tester, _tab('Cihazlar'));
    await tap(tester, find.text('Dell Latitude 5440'));
    await tap(tester, find.byTooltip('Geri'));
    await tap(tester, _tab('Ana sayfa'));
    await tap(tester, find.text('Talep aç'));
    await tap(tester, find.byTooltip('Geri'));
    expect(title('Ana sayfa'), findsOneWidget);
    expect(app.requestCount(_overview), before);
  });

  testWidgets('T15 ana sayfanın üstünde açılan formdan talep açıldı: geri '
      'dönünce sayı yenilenir (FR-10, FR-30)', (tester) async {
    final app = await openHome(tester, 'EMPLOYEE');
    final before = app.requestCount(_me);
    await tap(tester, find.text('Talep aç'));
    app.responses['/v1/tickets'] = () async =>
        jsonResponse(ticketDetailJson(), 201);
    app.responses[_me] = ok(mySummaryJson(open: 2, total: 6));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Başlık *'),
      'Yazıcı',
    );
    await tap(tester, find.text('Talebi gönder'));
    expect(title('Talep #12'), findsOneWidget);
    expect(app.requestCount(_me), before);

    await tap(tester, find.byTooltip('Geri'));
    expect(app.requestCount(_me), before + 1);
    expect(_count(tester, 'Açık taleplerim'), 2);
    expect(_count(tester, 'Tüm taleplerim'), 6);
  });

  testWidgets('T16 yenileme hata aldı: eski sayı kalır, mesaj yok, sonraki '
      'dönüşte yeniden denenir (NFR-04)', (tester) async {
    final app = await openHome(tester, 'ADMIN');
    await tap(tester, _tab('Cihazlar'));
    await changeAsset(tester);
    final before = app.requestCount(_overview);
    app.responses[_overview] = networkError;
    await tap(tester, _tab('Ana sayfa'));
    expect(app.requestCount(_overview), before + 1);
    expect(_count(tester, 'Arızalı'), 6);
    expect(find.byType(SnackBar), findsNothing);

    app.responses[_overview] = _faulty(9);
    await tap(tester, _tab('Cihazlar'));
    await tap(tester, _tab('Ana sayfa'));
    expect(app.requestCount(_overview), before + 2);
    expect(_count(tester, 'Arızalı'), 9);
  });

  testWidgets('T16 istek sürerken kayıt değişti: bir istek daha gider, son '
      'sayı kalır (NFR-02)', (tester) async {
    final app = await openHome(tester, 'ADMIN');
    await tap(tester, _tab('Cihazlar'));
    await changeAsset(tester);
    final before = app.requestCount(_overview);
    final slow = Completer<ResponseBody>();
    app.responses[_overview] = () => slow.future;
    await tap(tester, _tab('Ana sayfa'));
    app.responses[_overview] = _faulty(10);
    await changeAsset(tester);
    expect(app.requestCount(_overview), before + 1);

    slow.complete(await _faulty(7)());
    await tester.pumpAndSettle();
    expect(app.requestCount(_overview), before + 2);
    expect(_count(tester, 'Arızalı'), 10);
  });
}
