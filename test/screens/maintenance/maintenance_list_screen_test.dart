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
import '../../fakes/sample_maintenance.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';

const _path = '/v1/maintenance';
const _asc = {'sort': 'scheduledDate,asc'};
const _first = {'page': 0, 'size': 20};

final _empty = ok(pageJson([], total: 0, totalPages: 0));

void main() {
  Finder chip(String label) => find.widgetWithText(InputChip, label);

  Future<void> choose(WidgetTester tester, String filter, String option) async {
    await tap(tester, chip(filter));
    await tap(tester, find.widgetWithText(ListTile, option));
  }

  testWidgets('T06 satır ve altı etiket; "Gecikti" yazıyla ve ikonla ayrılır '
      '(FR-37, NFR-10)', (tester) async {
    await openAt(
      tester,
      'IT_STAFF',
      '/maintenance',
      size: const Size(400, 1400),
      responses: {
        _path: ok(
          pageJson([
            maintenanceJson(id: 1, overdue: true, scheduledDate: '2026-12-13'),
            maintenanceJson(id: 2, assignedToId: null, assigneeName: null),
            maintenanceJson(id: 3, status: 'IN_PROGRESS', type: 'CORRECTIVE'),
            maintenanceJson(id: 4, status: 'WAITING'),
            maintenanceJson(id: 5, status: 'COMPLETED'),
            maintenanceJson(id: 6, status: 'CANCELLED'),
          ], total: 6),
        ),
      },
    );
    expect(title('Bakımlar'), findsOneWidget);
    expect(find.text('6 bakım'), findsOneWidget);
    expect(chip('Durum: Açık'), findsOneWidget);
    expect(find.text('A-0001 · Düzeltici bakım'), findsOneWidget);
    expect(find.text('Planlanan: 13.12.2026 · Mehmet Kaya'), findsOneWidget);
    expect(find.text('Planlanan: 30.12.2026 · Atanmamış'), findsOneWidget);
    for (final (label, icon) in [
      ('Gecikti', AppIcons.eventBusy),
      ('Planlandı', AppIcons.event),
      ('Devam ediyor', AppIcons.autorenew),
      ('Beklemede', AppIcons.hourglassTop),
      ('Tamamlandı', AppIcons.checkCircle),
      ('İptal edildi', AppIcons.doNotDisturbOn),
    ]) {
      final row = find.ancestor(
        of: find.text(label),
        matching: find.byType(AppListRow),
      );
      expect(row, findsOneWidget, reason: label);
      // Biri kutuda, biri etikette.
      expect(
        find.descendant(of: row, matching: find.byIcon(icon)),
        findsNWidgets(2),
      );
    }
  });

  testWidgets('T06 yükleniyor, hata ve "Tekrar dene" (NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'ADMIN',
      '/maintenance',
      responses: {_path: () => pending.future},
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
    app.responses[_path] = ok(pageJson([maintenanceJson()]));
    await tap(tester, find.text('Tekrar dene'));
    expect(find.byType(AppListRow), findsOneWidget);
  });

  testWidgets('T06 süzgeçler ve arama birlikte gider; boş sonuç temizlenir ve '
      'geri alınır (FR-37)', (tester) async {
    final app = await openAt(tester, 'IT_STAFF', '/maintenance');
    expect(app.lastTo(_path).queryParameters, {
      ..._first,
      'open': true,
      ..._asc,
    });
    await tap(tester, chip('Durum: Açık'));
    expect(find.text('planlı, süren ve bekleyen'), findsOneWidget);
    await tap(tester, find.widgetWithText(ListTile, 'Beklemede'));
    await choose(tester, 'Tür', 'Düzeltici bakım');
    await choose(tester, 'Kişi', 'Bana atanan');
    app.responses[_path] = _empty;
    await tester.enterText(find.byType(TextField), 'fan');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    const filtered = {
      ..._first,
      'status': 'WAITING',
      ..._asc,
      'q': 'fan',
      'type': 'CORRECTIVE',
      'mine': true,
    };
    expect(app.lastTo(_path).queryParameters, filtered);
    expect(find.text('Bu ölçütlere uyan bakım yok'), findsOneWidget);

    await tap(tester, find.text('Filtreleri temizle'));
    expect(app.lastTo(_path).queryParameters, _first);
    expect(find.text('Henüz bakım yok'), findsOneWidget);
    await tap(tester, find.text('Geri al'));
    expect(app.lastTo(_path).queryParameters, filtered);
  });

  testWidgets('T06 geciken ve yaklaşan boşken kendi mesajı (NFR-01)', (
    tester,
  ) async {
    await openAt(
      tester,
      'ADMIN',
      '/maintenance?filter=overdue',
      responses: {_path: _empty},
    );
    expect(find.text('Geciken bakım yok'), findsOneWidget);
    await choose(tester, 'Durum: Geciken', 'Yaklaşan');
    expect(find.text('30 gün içinde planlı bakım yok'), findsOneWidget);
  });

  testWidgets('T06 ADMIN\'e bakım atanamadığı için "Bana atanan" yok (FR-37)', (
    tester,
  ) async {
    await openAt(tester, 'ADMIN', '/maintenance');
    expect(chip('Tür'), findsOneWidget);
    expect(chip('Kişi'), findsNothing);
  });

  testWidgets('T06 tek cihazın bakımları; çip kapanınca hepsi (FR-37)', (
    tester,
  ) async {
    final app = await openAt(tester, 'ADMIN', '/maintenance?assetId=1');
    expect(app.lastTo(_path).queryParameters, {..._first, 'assetId': 1});
    await tap(tester, find.byTooltip('Cihaz filtresini kaldır'));
    expect(app.lastTo(_path).queryParameters, _first);
    expect(find.text('Yalnızca bu cihaz'), findsNothing);
  });

  testWidgets('T06 sonraki sayfa kaydırınca gelir (NFR-09)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/maintenance',
      responses: {
        _path: ok(
          pageJson(
            [for (var id = 1; id <= 20; id++) maintenanceJson(id: id)],
            total: 21,
            totalPages: 2,
          ),
        ),
      },
    );
    expect(app.requestCount(_path), 1);
    app.responses[_path] = ok(
      pageJson(
        [maintenanceJson(id: 21, assetTag: 'A-0021')],
        page: 1,
        total: 21,
        totalPages: 2,
      ),
    );
    await tester.scrollUntilVisible(
      find.textContaining('A-0021'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(app.lastTo(_path).queryParameters['page'], 1);
  });

  for (final role in ['ADMIN', 'IT_STAFF']) {
    testWidgets('T07 $role: iki kart ve "Tümünü gör ›" doğru süzgeçle açar '
        '(FR-12)', (tester) async {
      final app = await openAt(tester, role, '/home');
      for (final (card, label, query) in const [
        ('Geciken bakım', 'Geciken', {'status': 'PLANNED', 'to': '2026-12-25'}),
        (
          'Yaklaşan bakım',
          'Yaklaşan',
          {'status': 'PLANNED', 'from': '2026-12-26', 'to': '2027-01-25'},
        ),
      ]) {
        await tap(tester, find.widgetWithText(StatCard, card));
        expect(chip('Durum: $label'), findsOneWidget);
        expect(app.lastTo(_path).queryParameters, {
          ..._first,
          ...query,
          ..._asc,
        });
        await tap(tester, find.byTooltip('Geri'));
      }
      await tap(tester, find.text('Tümünü gör ›').last);
      expect(app.lastTo(_path).queryParameters, _first);
    });
  }

  testWidgets('T07 EMPLOYEE ana sayfasında bakım yok (R14)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', '/home');
    expect(find.textContaining('akım'), findsNothing);
    expect(app.requests, isNot(contains(_path)));
  });

  for (final size in checkedSizes) {
    testWidgets('T13 liste ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await openAt(
        tester,
        'IT_STAFF',
        '/maintenance?assetId=1',
        size: size,
        textScale: 1.3,
        responses: {
          _path: ok(
            pageJson([
              {
                ...maintenanceJson(
                  overdue: true,
                  assigneeName: 'Abdurrahman Karamustafaoğlu',
                ),
                'assetModel':
                    'Hewlett Packard Enterprise ProLiant MicroServer Gen10',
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
