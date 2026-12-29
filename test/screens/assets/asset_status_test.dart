import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _detail = '/v1/assets/1';
const _status = '/v1/assets/1/status';

Map<String, dynamic> _asset(String status) => {
  ...assetDetailJson(),
  'status': status,
  if (status != 'ASSIGNED') ...{
    'holderName': null,
    'activeAssignmentId': null,
    'assignedAt': null,
  },
};

Finder _button() => find.widgetWithText(FilledButton, 'Durumu değiştir');

/// Müsait cihazda birincil düğme "Zimmetle"dir, durum "İşlemler" menüsünden değişir (Adım 10).
Future<void> _openFromMenu(WidgetTester tester) async {
  await tap(tester, find.text('İşlemler'));
  await tap(tester, find.widgetWithText(ListTile, 'Durumu değiştir'));
}

Future<AppHarness> _open(
  WidgetTester tester,
  String status, {
  Future<ResponseBody> Function()? answer,
}) => openAt(
  tester,
  'IT_STAFF',
  '/assets/1',
  responses: {_detail: ok(_asset(status)), _status: ?answer},
);

void main() {
  testWidgets('T12 arızalı yapma: istek gider, yeni durum görünür (FR-19)', (
    tester,
  ) async {
    final app = await _open(tester, 'AVAILABLE', answer: ok(_asset('FAULTY')));
    await _openFromMenu(tester);
    await tap(tester, find.text('Arızalı'));
    final request = app.lastTo(_status);
    expect(request.method, 'PATCH');
    expect(request.data, {'status': 'FAULTY'});
    expect(find.text('Arızalı'), findsOneWidget);
    expect(find.widgetWithText(SnackBar, 'Kaydedildi'), findsOneWidget);
  });

  // Adım 8'de emülatörde bir kez, durum değişince sayfanın en alta kaydığı görüldü (final-release.md, C7).
  for (final part in [0.0, 0.5]) {
    testWidgets(
      'T12 durum değişince ve geri alınınca sayfa kaymaz, konum $part (NFR-05)',
      (tester) async {
        final app = await _open(
          tester,
          'AVAILABLE',
          answer: ok(_asset('FAULTY')),
        );
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        expect(position.maxScrollExtent, greaterThan(100));
        final offset = position.maxScrollExtent * part;
        position.jumpTo(offset);
        await tester.pumpAndSettle();
        await _openFromMenu(tester);
        await tap(tester, find.text('Arızalı'));
        expect(app.requestCount(_status), 1);
        expect(position.pixels, closeTo(offset, 1));
        app.responses[_status] = ok(_asset('AVAILABLE'));
        await tester.tap(find.text('Geri al'));
        await tester.pumpAndSettle();
        expect(app.requestCount(_status), 2);
        expect(position.pixels, closeTo(offset, 1));
      },
    );
  }

  testWidgets('T12 emekliye ayırma: "Vazgeç" istek göndermez, onay bir istek '
      'gönderir (FR-19, NFR-08)', (tester) async {
    final app = await _open(tester, 'FAULTY', answer: ok(_asset('RETIRED')));
    await tap(tester, _button());
    await tap(tester, find.text('Emekli'));
    expect(find.text('Cihaz emekliye ayrılsın mı?'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(app.requestCount(_status), 0);

    await tap(tester, _button());
    await tap(tester, find.text('Emekli'));
    await tap(tester, find.text('Emekliye ayır'));
    expect(app.requestCount(_status), 1);
    expect(find.text('Emekli cihazın durumu değiştirilemez'), findsOneWidget);
    expect(_button(), findsNothing);
  });

  testWidgets('T12 409: mesaj gösterilir, detay yenilenir (FR-19)', (
    tester,
  ) async {
    const message = 'Zimmetli cihazın durumu elle değiştirilemez';
    final app = await _open(tester, 'AVAILABLE', answer: failure(409, message));
    await _openFromMenu(tester);
    app.responses[_detail] = ok(_asset('ASSIGNED'));
    await tap(tester, find.text('Arızalı'));
    expect(find.widgetWithText(AlertDialog, message), findsOneWidget);
    await tap(tester, find.text('Kapat'));
    expect(app.requestCount(_detail), 2);
    expect(find.text('Zimmetli'), findsOneWidget);
  });

  testWidgets('T12 ağ hatasında durum değişmez, SnackBar çıkar (NFR-01)', (
    tester,
  ) async {
    await _open(tester, 'AVAILABLE', answer: networkError);
    await _openFromMenu(tester);
    await tap(tester, find.text('Arızalı'));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Müsait'), findsOneWidget);
    await _openFromMenu(tester);
    expect(find.text('Yeni durum'), findsOneWidget);
  });

  for (final (status, reason) in const [
    ('ASSIGNED', 'Zimmetli cihazın durumu, iade alınınca değişir'),
    ('IN_MAINTENANCE', 'Durum, bakım kaydı kapatılınca değişir'),
  ]) {
    testWidgets('T12 $status cihazda düğme yok, nedeni yazar (FR-19)', (
      tester,
    ) async {
      await _open(tester, status);
      expect(_button(), findsNothing);
      expect(find.text(reason), findsOneWidget);
    });
  }

  testWidgets('T10 EMPLOYEE düzenleme ve durum düğmesi görmez (FR-16, R14)', (
    tester,
  ) async {
    await openAt(
      tester,
      'EMPLOYEE',
      '/assets/1',
      responses: {_detail: ok(employeeAssetDetailJson())},
    );
    expect(find.text('Düzenle'), findsNothing);
    expect(_button(), findsNothing);
  });
}
