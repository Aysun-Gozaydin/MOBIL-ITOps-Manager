import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/action_bar.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/module_fab.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import 'asset_test_helpers.dart';

const _all = '/v1/assets';
const _mine = '/v1/assets/my';
const _detail = '/v1/assets/1';
const _status = '/v1/assets/1/status';

Map<String, dynamic> _asset(String status) => {
  ...assetDetailJson(),
  'status': status,
};

Future<void> _swipe(WidgetTester tester) async {
  await tester.drag(find.byType(AppListRow), const Offset(-300, 0));
  await tester.pumpAndSettle();
}

/// docs/modules/design-system.md: cihaz ekranlarının yeni davranışları.
void main() {
  Future<AppHarness> openList(
    WidgetTester tester,
    String status, {
    String role = 'IT_STAFF',
    Future<ResponseBody> Function()? answer,
  }) => openAt(
    tester,
    role,
    '/assets',
    responses: {
      _all: ok(pageJson([assetListItemJson(status: status)])),
      _mine: ok([assetListItemJson(status: status)]),
      _status: ?answer,
    },
  );

  group('T21 FR-75 kaydırma (K19, AC-30)', () {
    for (final role in ['ADMIN', 'IT_STAFF']) {
      testWidgets('$role: panel açılır, seçilen durum gider, liste yenilenir', (
        tester,
      ) async {
        final app = await openList(
          tester,
          'AVAILABLE',
          role: role,
          answer: ok(_asset('FAULTY')),
        );
        await _swipe(tester);
        expect(find.text('Yeni durum'), findsOneWidget);
        expect(app.requestCount(_status), 0);
        app.responses[_all] = ok(
          pageJson([assetListItemJson(status: 'FAULTY')]),
        );
        await tap(tester, find.text('Arızalı'));
        expect(app.lastTo(_status).data, {'status': 'FAULTY'});
        expect(app.requestCount(_all), 2);
        expect(find.text('Arızalı'), findsOneWidget);
        expect(title('Cihazlar'), findsOneWidget);
      });
    }

    testWidgets('panel kapatılırsa istek gitmez, satır yerindedir', (
      tester,
    ) async {
      final app = await openList(tester, 'AVAILABLE');
      final before = tester.getTopLeft(find.text('Dell Latitude 5440'));
      await _swipe(tester);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Yeni durum'), findsNothing);
      expect(app.requestCount(_status), 0);
      expect(tester.getTopLeft(find.text('Dell Latitude 5440')), before);
    });

    testWidgets('emekli seçimi yine onay ister (NFR-08)', (tester) async {
      final app = await openList(tester, 'FAULTY');
      await _swipe(tester);
      await tap(tester, find.text('Emekli'));
      expect(find.text('Cihaz emekliye ayrılsın mı?'), findsOneWidget);
      await tap(tester, find.text('Vazgeç'));
      expect(app.requestCount(_status), 0);
    });

    testWidgets('kilitli cihazda ve EMPLOYEE\'de satır kaymaz', (tester) async {
      for (final (role, status) in [
        ('IT_STAFF', 'ASSIGNED'),
        ('IT_STAFF', 'IN_MAINTENANCE'),
        ('ADMIN', 'RETIRED'),
        ('EMPLOYEE', 'AVAILABLE'),
      ]) {
        await openList(tester, status, role: role);
        expect(find.byType(Dismissible), findsNothing, reason: '$role $status');
        await _swipe(tester);
        expect(find.text('Yeni durum'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('ekran okuyucu aynı işlemi menüden açar (NFR-10)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openList(tester, 'AVAILABLE');
      final node = tester.getSemantics(
        find
            .descendant(
              of: find.byType(AppListRow),
              matching: find.byType(Dismissible),
            )
            .first,
      );
      final action = CustomSemanticsAction(label: 'Durumu değiştir');
      expect(
        node.getSemanticsData().customSemanticsActionIds,
        contains(CustomSemanticsAction.getIdentifier(action)),
      );
      semantics.dispose();
    });
  });

  group('T09 "Geri al" (K10, NFR-08)', () {
    testWidgets('Müsait → Arızalı geri alınır: iki istek', (tester) async {
      final app = await openAt(
        tester,
        'ADMIN',
        '/assets/1',
        responses: {
          _detail: ok(_asset('AVAILABLE')),
          _status: ok(_asset('FAULTY')),
        },
      );
      await tap(tester, find.text('İşlemler'));
      await tap(tester, find.text('Durumu değiştir'));
      await tap(tester, find.text('Arızalı'));
      app.responses[_status] = ok(_asset('AVAILABLE'));
      await tap(tester, find.text('Geri al'));
      expect(app.requestCount(_status), 2);
      expect(app.lastTo(_status).data, {'status': 'AVAILABLE'});
      expect(find.text('Geri alındı'), findsOneWidget);
      expect(find.text('Müsait'), findsOneWidget);
    });

    testWidgets('geri alma başarısızsa mesaj çıkar, durum yenilenir', (
      tester,
    ) async {
      final app = await openAt(
        tester,
        'ADMIN',
        '/assets/1',
        responses: {
          _detail: ok(_asset('AVAILABLE')),
          _status: ok(_asset('FAULTY')),
        },
      );
      await tap(tester, find.text('İşlemler'));
      await tap(tester, find.text('Durumu değiştir'));
      await tap(tester, find.text('Arızalı'));
      app.responses[_status] = networkError;
      app.responses[_detail] = ok(_asset('IN_MAINTENANCE'));
      await tap(tester, find.text('Geri al'));
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      expect(find.text('Bakımda'), findsOneWidget);
    });

    testWidgets('detaydan çıktıktan sonra da çalışır', (tester) async {
      final app = await openList(
        tester,
        'AVAILABLE',
        answer: ok(_asset('FAULTY')),
      );
      app.responses[_detail] = ok(_asset('AVAILABLE'));
      await tap(tester, find.text('Dell Latitude 5440'));
      await tap(tester, find.text('İşlemler'));
      await tap(tester, find.text('Durumu değiştir'));
      await tap(tester, find.text('Arızalı'));
      await tap(tester, find.byTooltip('Geri'));
      await tap(tester, find.text('Geri al'));
      expect(app.requestCount(_status), 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('emeklide "Geri al" yok', (tester) async {
      await openAt(
        tester,
        'ADMIN',
        '/assets/1',
        responses: {
          _detail: ok(_asset('FAULTY')),
          _status: ok(_asset('RETIRED')),
        },
      );
      await tap(tester, find.text('Durumu değiştir'));
      await tap(tester, find.text('Emekli'));
      await tap(tester, find.text('Emekliye ayır'));
      expect(find.text('Kaydedildi'), findsWidgets);
      expect(find.text('Geri al'), findsNothing);
    });

    testWidgets('temizlenen filtreler geri gelir (FR-15)', (tester) async {
      final app = await openList(tester, 'AVAILABLE');
      await tap(tester, find.widgetWithText(InputChip, 'Durum'));
      app.responses[_all] = ok(pageJson([], total: 0, totalPages: 0));
      await tap(tester, find.widgetWithText(ListTile, 'Emekli'));
      await tester.enterText(find.byType(TextField), 'yok');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Filtreleri temizle'));
      expect(app.lastTo(_all).queryParameters.containsKey('q'), isFalse);
      await tap(tester, find.text('Geri al'));
      final query = app.lastTo(_all).queryParameters;
      expect((query['q'], query['status']), ('yok', 'RETIRED'));
      expect(find.text('Durum: Emekli'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'yok',
      );
    });
  });

  group('T17 Hero ve FAB (K15)', () {
    Finder hero() => find.byWidgetPredicate(
      (widget) => widget is Hero && widget.tag == 'assets-1',
    );

    testWidgets(
      'ikon kutusu detay yüklenirken de hedefte, geri dönüş sorunsuz',
      (tester) async {
        final app = await openList(tester, 'AVAILABLE');
        expect(hero(), findsOneWidget);
        app.responses[_detail] = () => Future<ResponseBody>.delayed(
          const Duration(seconds: 1),
          ok(_asset('AVAILABLE')),
        );
        await tester.tap(find.text('Dell Latitude 5440'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        // Liste altta kalır; detayın kendi hedefi yükleme sırasında hazırdır.
        expect(hero(), findsOneWidget);
        expect(find.text('Genel'), findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('Genel'), findsOneWidget);
        await tap(tester, find.byTooltip('Geri'));
        expect(title('Cihazlar'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('öbür sekmeler açıkken detay hata vermez; FAB etiketi modüle '
        'özgü', (tester) async {
      await openAt(tester, 'ADMIN', '/home');
      for (final tab in ['Talepler', 'Cihazlar']) {
        await tap(
          tester,
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tab),
          ),
        );
      }
      expect(
        tester
            .widget<FloatingActionButton>(
              find.descendant(
                of: find.byType(ModuleFab),
                matching: find.byType(FloatingActionButton),
              ),
            )
            .heroTag,
        'fab-assets',
      );
      await tap(tester, find.text('Dell Latitude 5440'));
      expect(title('A-0001'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('T10 liste yüklenince bekleyen animasyon karesi yok (K11)', (
    tester,
  ) async {
    await openList(tester, 'AVAILABLE');
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  group('T29 detayda sabit çubuk (K27)', () {
    testWidgets('kilitli cihazda neden, yanında "Düzenle"', (tester) async {
      await openAt(
        tester,
        'IT_STAFF',
        '/assets/1',
        responses: {_detail: ok(_asset('IN_MAINTENANCE'))},
      );
      final bar = find.byType(ActionBar);
      expect(
        find.descendant(
          of: bar,
          matching: find.textContaining('bakım kaydı kapatılınca'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bar, matching: find.text('Düzenle')),
        findsOneWidget,
      );
    });

    testWidgets('EMPLOYEE yalnızca "Sorun bildir" görür; talep formu bu cihaz '
        'seçili açılır (FR-30, R14)', (tester) async {
      final app = await openAt(
        tester,
        'EMPLOYEE',
        '/assets/1',
        responses: {_detail: ok(employeeAssetDetailJson())},
      );
      final bar = find.byType(ActionBar);
      expect(
        find.descendant(of: bar, matching: find.bySubtype<ButtonStyleButton>()),
        findsOneWidget,
      );
      await tap(tester, find.text('Sorun bildir'));
      expect(title('Yeni talep'), findsOneWidget);
      expect(find.text('Dell Latitude 5440 (A-0001)'), findsOneWidget);
      expect(app.requests, isNot(contains(_all)));
    });

    for (final (size, scale) in const [
      (Size(360, 640), 1.0),
      (Size(360, 640), 1.3),
      (Size(640, 360), 1.3),
      (Size(800, 1000), 1.0),
    ]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()} %$scale: son '
          'bölüm ve mesaj çubuğun altında kalmaz (NFR-05)', (tester) async {
        await openAt(
          tester,
          'ADMIN',
          '/assets/1',
          size: size,
          textScale: scale,
          responses: {
            _detail: ok(_asset('AVAILABLE')),
            _status: ok(_asset('FAULTY')),
          },
        );
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -5000),
        );
        await tester.pumpAndSettle();
        final barTop = tester.getTopLeft(find.byType(ActionBar)).dy;
        expect(
          tester.getBottomLeft(find.text('Kaydedildi')).dy,
          lessThanOrEqualTo(barTop),
        );
        expect(tester.getSize(find.text('İşlemler')).height, lessThan(60));
        await tap(tester, find.text('İşlemler'));
        await tap(tester, find.text('Durumu değiştir'));
        await tap(tester, find.text('Arızalı'));
        expect(
          tester.getBottomLeft(find.text('Geri al')).dy,
          lessThanOrEqualTo(barTop),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
