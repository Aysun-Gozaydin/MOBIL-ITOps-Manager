import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_illustration.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/priority_chip.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/stat_card.dart';

import '../../fakes/sample_assets.dart';
import '../../fakes/sample_tickets.dart';
import '../assets/asset_test_helpers.dart';

const _tickets = '/v1/tickets';

void main() {
  Finder chip(String label) => find.widgetWithText(InputChip, label);

  Future<void> choose(WidgetTester tester, String filter, String option) async {
    await tap(tester, chip(filter));
    await tap(tester, find.widgetWithText(ListTile, option));
  }

  testWidgets('T07 satır: başlık, numara, açan, süre, durum; öncelik yalnızca '
      'acilde (FR-28, NFR-10)', (tester) async {
    final semantics = tester.ensureSemantics();
    await openAt(
      tester,
      'IT_STAFF',
      '/tickets',
      size: const Size(400, 1000),
      responses: {
        _tickets: ok(
          pageJson([
            ticketItemJson(id: 1, priority: 'CRITICAL', status: 'WAITING'),
            ticketItemJson(id: 2, priority: 'HIGH', status: 'IN_PROGRESS'),
            ticketItemJson(id: 3, priority: 'MEDIUM', status: 'RESOLVED'),
            ticketItemJson(id: 4, priority: 'LOW', status: 'CLOSED'),
          ], total: 4),
        ),
      },
    );
    expect(title('Talepler'), findsOneWidget);
    expect(find.text('4 talep'), findsOneWidget);
    expect(find.text('Laptop ekranı titriyor'), findsNWidgets(4));
    expect(find.text('#1 · Ayşe Çelik'), findsOneWidget);
    expect(find.text('1 gündür açık'), findsWidgets);
    expect(find.text('#3 · Ayşe Çelik'), findsOneWidget);
    expect(find.text('1 günde çözüldü'), findsOneWidget);
    for (final status in ['Beklemede', 'İşlemde', 'Çözüldü', 'Kapalı']) {
      expect(find.text(status), findsOneWidget);
    }
    expect(find.byType(PriorityChip), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp('Öncelik: Kritik')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('T07 yükleniyor, hata ve "Tekrar dene" (NFR-01)', (tester) async {
    final pending = Completer<ResponseBody>();
    final app = await openAt(
      tester,
      'ADMIN',
      '/tickets',
      responses: {_tickets: () => pending.future},
      settle: false,
    );
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    pending.completeError(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    app.responses[_tickets] = ok(pageJson([ticketItemJson()]));
    await tap(tester, find.text('Tekrar dene'));
    expect(find.byType(AppListRow), findsOneWidget);
  });

  testWidgets('T07 boş durum rolüne göre anlatılır (NFR-01)', (tester) async {
    for (final (role, message) in [
      ('ADMIN', 'Henüz talep yok'),
      ('EMPLOYEE', 'Henüz talebiniz yok'),
    ]) {
      await openAt(
        tester,
        role,
        '/tickets',
        responses: {_tickets: ok(pageJson([], total: 0, totalPages: 0))},
      );
      expect(find.text(message), findsOneWidget);
      expect(find.text('Filtreleri temizle'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T07 filtreler birlikte uygulanır, tek tek kaldırılır; boş sonuç '
      'temizlenir ve geri alınır (FR-29)', (tester) async {
    final app = await openAt(tester, 'IT_STAFF', '/tickets');
    await tap(tester, chip('Durum'));
    expect(find.text('açık, işlemde ve beklemede'), findsOneWidget);
    await tap(tester, find.widgetWithText(ListTile, 'Çözülmemiş'));
    await choose(tester, 'Atama', 'Bana atanan');
    app.responses[_tickets] = ok(pageJson([], total: 0, totalPages: 0));
    await choose(tester, 'Öncelik', 'Orta');
    expect(app.lastTo(_tickets).queryParameters, {
      'page': 0,
      'size': 20,
      'open': true,
      'priority': 'MEDIUM',
      'mine': true,
    });
    expect(find.text('Aramanızla eşleşen talep yok'), findsOneWidget);
    expect(
      tester.widget<AppIllustration>(find.byType(AppIllustration)).kind,
      IllustrationKind.noResults,
    );

    await tap(tester, find.byTooltip('Atama filtresini kaldır'));
    expect(app.lastTo(_tickets).queryParameters.containsKey('mine'), isFalse);
    // Çip aranırken sayfa kaymış olabilir.
    await tester.ensureVisible(find.byType(TextField, skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '#12');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(app.lastTo(_tickets).queryParameters['q'], '#12');

    await tap(tester, find.text('Filtreleri temizle'));
    expect(app.lastTo(_tickets).queryParameters, {'page': 0, 'size': 20});
    await tap(tester, find.text('Geri al'));
    expect(app.lastTo(_tickets).queryParameters, {
      'page': 0,
      'size': 20,
      'q': '#12',
      'open': true,
      'priority': 'MEDIUM',
    });
    expect(chip('Durum: Çözülmemiş'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '#12',
    );
  });

  testWidgets('T07 ADMIN\'e talep atanamadığı için "Bana atanan" yoktur '
      '(FR-35)', (tester) async {
    for (final (role, count) in [('ADMIN', 0), ('IT_STAFF', 1)]) {
      await openAt(tester, role, '/tickets');
      await tap(tester, chip('Atama'));
      expect(find.text('Atanmamış'), findsOneWidget);
      expect(find.text('Bana atanan'), findsNWidgets(count), reason: role);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T07 sonraki sayfa hatası listenin altında kalır (NFR-09)', (
    tester,
  ) async {
    final rows = [
      for (var id = 1; id <= 20; id++)
        ticketItemJson(id: id, title: 'Talep $id'),
    ];
    final app = await openAt(
      tester,
      'ADMIN',
      '/tickets',
      responses: {_tickets: ok(pageJson(rows, total: 21, totalPages: 2))},
    );
    app.responses[_tickets] = networkError;
    await tester.scrollUntilVisible(
      find.text('Tekrar dene'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Talep 20'), findsOneWidget);
    app.responses[_tickets] = ok(
      pageJson(
        [ticketItemJson(id: 21, title: 'Talep 21')],
        page: 1,
        total: 21,
        totalPages: 2,
      ),
    );
    await tap(tester, find.text('Tekrar dene'));
    await tester.scrollUntilVisible(
      find.text('Talep 21'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(app.lastTo(_tickets).queryParameters['page'], 1);
  });

  testWidgets('T08 "Taleplerim": arama ve durum filtresi var, öncelik ve atama '
      'yok; yönetim uçları çağrılmaz (FR-28, FR-29, R14)', (tester) async {
    final app = await openAt(tester, 'EMPLOYEE', '/tickets');
    expect(title('Taleplerim'), findsOneWidget);
    expect(find.text('#12 · Atanmadı'), findsOneWidget);
    expect(find.text('1 gündür açık'), findsWidgets);
    expect(find.byType(InputChip), findsOneWidget);
    await choose(tester, 'Durum', 'Kapalı');
    await tester.enterText(find.byType(TextField), 'yazıcı');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(app.lastTo(_tickets).queryParameters, {
      'page': 0,
      'size': 20,
      'q': 'yazıcı',
      'status': 'CLOSED',
    });
    for (final path in ['/v1/tickets/workload', '/v1/assets']) {
      expect(app.requests, isNot(contains(path)));
    }
  });

  group('T15 ana sayfa kartları (FR-12, K9)', () {
    Finder tab(String name) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(name),
    );

    const cards = {
      'ADMIN': {
        'Açık talep': [
          {'open': true},
        ],
        'Acil talep': [
          {'open': true, 'priority': 'CRITICAL'},
          {'open': true, 'priority': 'HIGH'},
        ],
        'Atanmamış talep': [
          {'open': true, 'unassigned': true},
        ],
      },
      'EMPLOYEE': {
        'Açık taleplerim': [
          {'open': true},
        ],
        'Tüm taleplerim': [<String, Object>{}],
      },
    };
    cards.forEach((role, expected) {
      testWidgets('$role: her kart kendi filtresiyle açılır', (tester) async {
        final app = await openAt(tester, role, '/home');
        for (final MapEntry(key: card, value: queries) in expected.entries) {
          final before = app.requestCount(_tickets);
          await tap(tester, find.widgetWithText(StatCard, card));
          final sent = app.sent.where((r) => r.path == _tickets).skip(before);
          expect(
            [for (final r in sent) r.queryParameters],
            [
              for (final q in queries) {'page': 0, 'size': 20, ...q},
            ],
            reason: card,
          );
          await tap(tester, tab('Ana sayfa'));
        }
      });
    });

    testWidgets('filtre elle değişince aynı kart yeniden uygulanır, sekmeye '
        'dönmek bozmaz', (tester) async {
      final app = await openAt(tester, 'ADMIN', '/home');
      final card = find.widgetWithText(StatCard, 'Acil talep');
      await tap(tester, card);
      expect(find.text('Öncelik: Acil'), findsOneWidget);
      expect(find.text('2 talep'), findsOneWidget);
      await tap(tester, find.byTooltip('Öncelik filtresini kaldır'));
      final sent = app.requestCount(_tickets);
      await tap(tester, tab('Ana sayfa'));
      await tap(tester, tab('Talepler'));
      expect(app.requestCount(_tickets), sent);
      expect(find.text('Öncelik: Acil'), findsNothing);
      await tap(tester, tab('Ana sayfa'));
      await tap(tester, card);
      expect(find.text('Öncelik: Acil'), findsOneWidget);
    });
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(800, 1000)]) {
    testWidgets('T16 liste ${size.width.toInt()}×${size.height.toInt()}, %130 '
        'yazı: taşma yok (NFR-05)', (tester) async {
      await openAt(
        tester,
        'IT_STAFF',
        '/tickets',
        size: size,
        textScale: 1.3,
        responses: {
          _tickets: ok(
            pageJson([
              ticketItemJson(
                title: 'Muhasebe katındaki ortak yazıcı kâğıt sıkıştırıyor',
                priority: 'CRITICAL',
                status: 'IN_PROGRESS',
              ),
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
