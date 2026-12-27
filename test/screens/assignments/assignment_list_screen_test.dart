import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/stat_card.dart';

import '../../fakes/sample_assets.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_summaries.dart';
import '../assets/asset_test_helpers.dart';

const _all = '/v1/assignments';
const _mine = '/v1/assignments/my';

void main() {
  Finder chip(String label) => find.widgetWithText(InputChip, label);

  Future<void> choose(WidgetTester tester, String filter, String option) async {
    await tap(tester, chip(filter));
    await tap(tester, find.widgetWithText(ListTile, option));
  }

  final everyState = [
    assignmentJson(id: 1),
    assignmentJson(id: 2, acknowledged: true),
    assignmentJson(id: 3, returnType: 'RETURN'),
    assignmentJson(id: 4, returnType: 'TRANSFER'),
  ];

  testWidgets('T06 satır: cihaz, etiket, çalışan, tarih ve dört durum; '
      '"Aktif" ile açılır (FR-22, NFR-10)', (tester) async {
    final app = await openAt(
      tester,
      'IT_STAFF',
      '/assignments',
      responses: {_all: ok(pageJson(everyState, total: 4))},
    );
    expect(title('Zimmetler'), findsOneWidget);
    expect(find.text('4 zimmet'), findsOneWidget);
    expect(chip('Durum: Aktif'), findsOneWidget);
    expect(app.lastTo(_all).queryParameters['active'], true);
    expect(find.text('Dell Latitude 5440'), findsNWidgets(4));
    expect(
      find.text('A-0001 · Deneme Kişi\n20.12.2026 tarihinde verildi'),
      findsNWidgets(2),
    );
    expect(
      find.text('A-0001 · Deneme Kişi\n20.12.2026 - 26.12.2026'),
      findsNWidgets(2),
    );
    for (final (label, icon) in [
      ('Teslim bekliyor', AppIcons.assignmentLate),
      ('Teslim alındı', AppIcons.checkCircle),
      ('İade edildi', AppIcons.assignmentReturn),
      ('Devredildi', AppIcons.swapHoriz),
    ]) {
      final row = find.ancestor(
        of: find.text(label),
        matching: find.byType(AppListRow),
      );
      expect(row, findsOneWidget);
      // Biri kutuda, biri etikette.
      expect(
        find.descendant(of: row, matching: find.byIcon(icon)),
        findsNWidgets(2),
      );
    }
  });

  testWidgets('T06 etiket telefonda altta, tablette sağda; model ve tarih '
      'kesilmez (NFR-05)', (tester) async {
    for (final (size, isBelow) in const [
      (Size(360, 640), true),
      (Size(800, 1000), false),
    ]) {
      await openAt(tester, 'ADMIN', '/assignments', size: size);
      final details = tester.getRect(find.textContaining('tarihinde verildi'));
      final chip = tester.getRect(find.text('Teslim bekliyor'));
      expect(chip.top >= details.bottom, isBelow, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T06 yükleniyor, hata ve "Tekrar dene" (NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'ADMIN',
      '/assignments',
      responses: {_all: () => pending.future},
      settle: false,
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    pending.completeError(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_all] = ok(pageJson([assignmentJson()]));
    await tap(tester, find.text('Tekrar dene'));
    expect(find.byType(AppListRow), findsOneWidget);
  });

  testWidgets('T06 arama ve filtreler birlikte; boş sonuç temizlenir ve geri '
      'alınır (FR-22)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/assignments');
    await tap(tester, chip('Durum: Aktif'));
    // Backend'de karşılığı olmayan seçenek sunulmaz.
    expect(find.text('Onay bekleyen'), findsNothing);
    await tap(tester, find.widgetWithText(ListTile, 'Geçmiş'));
    await choose(tester, 'Kişi', 'Bana zimmetli');
    app.responses[_all] = ok(pageJson([], total: 0, totalPages: 0));
    await tester.enterText(find.byType(TextField), 'dell');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    const filtered = {
      'page': 0,
      'size': 20,
      'q': 'dell',
      'active': false,
      'employeeId': 34,
    };
    expect(app.lastTo(_all).queryParameters, filtered);
    expect(find.text('Aramanızla eşleşen zimmet yok'), findsOneWidget);

    await tap(tester, find.text('Filtreleri temizle'));
    expect(app.lastTo(_all).queryParameters, {'page': 0, 'size': 20});
    expect(find.text('Henüz zimmet yok'), findsOneWidget);
    await tap(tester, find.text('Geri al'));
    expect(app.lastTo(_all).queryParameters, filtered);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'dell',
    );
  });

  testWidgets('T07 "Zimmetlerim": arama, kişi filtresi ve düğme yok; yönetim '
      'uçları çağrılmaz (FR-23, R14)', (tester) async {
    final app = await openAt(
      tester,
      'EMPLOYEE',
      '/assignments',
      responses: {_mine: ok(everyState)},
    );
    expect(title('Zimmetlerim'), findsOneWidget);
    expect(find.text('4 zimmet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(InputChip), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('A-0001\n20.12.2026 tarihinde verildi'), findsNWidgets(2));
    await choose(tester, 'Durum', 'Geçmiş');
    expect(find.text('2 zimmet'), findsOneWidget);
    expect(app.requestCount(_mine), 1);
    for (final path in [_all, '/v1/employees', '/v1/assets/1/assignments']) {
      expect(app.requests, isNot(contains(path)));
    }
  });

  testWidgets('T07 "Zimmetlerim" boş durumları (NFR-01)', (tester) async {
    await openAt(
      tester,
      'EMPLOYEE',
      '/assignments',
      responses: {_mine: ok([])},
    );
    expect(find.text('Üzerinize zimmetli cihaz yok'), findsOneWidget);
    await choose(tester, 'Durum', 'Aktif');
    expect(find.text('Bu durumda zimmetiniz yok'), findsOneWidget);
    await tap(tester, find.text('Filtreleri temizle'));
    expect(find.text('Üzerinize zimmetli cihaz yok'), findsOneWidget);
  });

  group('T15 ana sayfa (FR-12, K10)', () {
    testWidgets('EMPLOYEE: uyarı onay bekleyenleri açar', (tester) async {
      await openAt(
        tester,
        'EMPLOYEE',
        '/home',
        responses: {_mine: ok(everyState)},
      );
      await tap(tester, find.text('2 cihaz teslim onayınızı bekliyor'));
      expect(chip('Durum: Onay bekleyen'), findsOneWidget);
      expect(find.text('1 zimmet'), findsOneWidget);
    });

    for (final role in ['ADMIN', 'IT_STAFF']) {
      testWidgets('$role: "Aktif zimmet" kartı ve "Tümünü gör ›"', (
        tester,
      ) async {
        final app = await openAt(tester, role, '/home');
        final card = find.widgetWithText(StatCard, 'Aktif zimmet');
        expect(tester.widget<StatCard>(card).count, 53);
        // "Zimmetli" (52) kartından farkı kartın üstünde yazar.
        expect(
          find.text('Bakımdaki cihazlar dahil\n8 teslim onayı bekliyor'),
          findsOneWidget,
        );
        await tap(tester, card);
        expect(app.lastTo(_all).queryParameters, {
          'page': 0,
          'size': 20,
          'active': true,
        });
        await tap(tester, find.byTooltip('Geri'));

        await tap(tester, find.text('Tümünü gör ›').at(1));
        expect(app.lastTo(_all).queryParameters, {'page': 0, 'size': 20});
        await tap(tester, find.byTooltip('Geri'));

        // "Zimmetli" kartı cihaz listesini açmayı sürdürür (iş kuralı 9).
        await tap(tester, find.widgetWithText(StatCard, 'Zimmetli'));
        expect(app.lastTo('/v1/assets').queryParameters['status'], 'ASSIGNED');
      });
    }

    testWidgets('onay bekleyen yoksa kartta yalnızca fark yazar', (
      tester,
    ) async {
      await openAt(
        tester,
        'ADMIN',
        '/home',
        responses: {
          '/v1/reports/overview': ok({
            ...overviewJson(),
            'summary': {...orgSummaryJson(), 'pendingAcknowledgements': 0},
          }),
        },
      );
      expect(find.text('Bakımdaki cihazlar dahil'), findsOneWidget);
    });
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(800, 1000)]) {
    testWidgets('T17 liste ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await openAt(
        tester,
        'IT_STAFF',
        '/assignments',
        size: size,
        textScale: 1.3,
        responses: {
          _all: ok(
            pageJson([
              {
                ...assignmentJson(employeeName: 'Abdurrahman Karamustafaoğlu'),
                'brand': 'Hewlett Packard Enterprise',
                'model': 'ProLiant MicroServer Gen10 Plus',
              },
            ]),
          ),
        },
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(AppListRow)).width,
        lessThanOrEqualTo(720),
      );
    });
  }
}
