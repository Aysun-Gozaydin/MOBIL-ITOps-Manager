import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/app_search_bar.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/priority_chip.dart';
import 'package:itops_mobile/widgets/section_card.dart';
import 'package:itops_mobile/widgets/skeleton.dart';
import 'package:itops_mobile/widgets/status_chip.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_assets.dart';
import '../../fakes/sample_assignments.dart';
import '../../fakes/sample_maintenance.dart';
import '../../fakes/sample_tickets.dart';
import '../../fakes/screen_helpers.dart';
import '../assets/asset_test_helpers.dart';
import 'search_test_helpers.dart';

const _home = 'Cihaz, talep, etiket ara…';
const _noResult = 'Aramanızla eşleşen kayıt yok';

void main() {
  /// Ana sayfadaki çubuktan açar; geri tuşu gerçek yığınla denenir.
  Future<AppHarness> open(
    WidgetTester tester, {
    String role = 'IT_STAFF',
    Responses? responses,
    Size size = const Size(400, 3000),
    double textScale = 1,
  }) async {
    final app = await openAt(
      tester,
      role,
      '/home',
      size: size,
      textScale: textScale,
      responses: responses ?? searchResponses(),
    );
    await tap(tester, find.text(_home));
    app.requests.clear();
    app.sent.clear();
    return app;
  }

  List<String> groups(WidgetTester tester) => [
    for (final card in tester.widgetList<SectionCard>(find.byType(SectionCard)))
      card.title,
  ];

  Finder inGroup(String title, Finder finder) => find.descendant(
    of: find.byWidgetPredicate((w) => w is SectionCard && w.title == title),
    matching: finder,
  );

  group('T16 arama kuralları', () {
    testWidgets('dört istek birlikte, metin kırpılmış, size=5 (FR-71)', (
      tester,
    ) async {
      final app = await open(tester);
      await search(tester, '  monitör ');
      expect(app.requests, unorderedEquals(searchPaths));
      for (final path in searchPaths) {
        expect(app.lastTo(path).queryParameters, {
          'page': 0,
          'size': 5,
          'q': 'monitör',
        }, reason: path);
      }
    });

    testWidgets('400 ms beklenir, aynı metin yeniden aranmaz (FR-71)', (
      tester,
    ) async {
      final app = await open(tester);
      final field = find.byType(TextField);
      await tester.enterText(field, 'mon');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(field, 'monitör');
      await tester.pump(const Duration(milliseconds: 399));
      expect(app.requests, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(app.requests, hasLength(4));
      expect(app.lastTo('/v1/assets').queryParameters['q'], 'monitör');
      await search(tester, 'monitör ');
      expect(app.requests, hasLength(4));
    });

    testWidgets('tek karakter aranmaz, önceki sonuç kalkar (FR-71)', (
      tester,
    ) async {
      final app = await open(tester);
      const hint = 'Aramak için en az 2 karakter yazın';
      expect(find.text(hint), findsOneWidget);
      await search(tester, 'm ');
      expect(app.requests, isEmpty);
      await search(tester, 'mo');
      expect(groups(tester), hasLength(4));
      await search(tester, 'm');
      expect(find.text(hint), findsOneWidget);
      expect(groups(tester), isEmpty);
      expect(app.requests, hasLength(4));
    });

    testWidgets('geç gelen eski cevap gösterilmez (FR-71)', (tester) async {
      final app = await open(tester);
      final old = Completer<ResponseBody>();
      app.responses['/v1/assets'] = () => old.future;
      await tester.enterText(find.byType(TextField), 'eski');
      await tester.pump(const Duration(milliseconds: 400));
      app.responses['/v1/assets'] = ok(
        pageJson([assetListItemJson(id: 2, tag: 'YENI-2')]),
      );
      await search(tester, 'yeni');
      old.complete(
        jsonResponse(pageJson([assetListItemJson(tag: 'ESKI-1')]), 200),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('YENI-2'), findsOneWidget);
      expect(find.textContaining('ESKI-1'), findsNothing);
    });

    testWidgets('metin silindikten sonra gelen cevap sonuç göstermez '
        '(FR-71)', (tester) async {
      final app = await open(tester);
      final late = Completer<ResponseBody>();
      app.responses['/v1/assets'] = () => late.future;
      await tester.enterText(find.byType(TextField), 'dell');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.enterText(find.byType(TextField), '');
      late.complete(jsonResponse(pageJson([assetListItemJson()]), 200));
      await tester.pumpAndSettle();
      expect(groups(tester), isEmpty);
    });
  });

  group('T17 sonuçlar', () {
    testWidgets('gruplar, toplam, ilk 5 kayıt; "Tümünü gör" yalnızca 5\'ten '
        'çoksa (FR-71)', (tester) async {
      await open(tester);
      await search(tester, 'monitör');
      expect(groups(tester), [
        'Cihazlar · 1',
        'Talepler · 8',
        'Zimmetler · 3',
        'Bakımlar · 7',
      ]);
      const expected = {
        'Cihazlar · 1': (1, false),
        'Talepler · 8': (5, true),
        'Zimmetler · 3': (3, false),
        'Bakımlar · 7': (5, true),
      };
      expected.forEach((name, value) {
        final (rows, seeAll) = value;
        expect(inGroup(name, find.byType(AppListRow)), findsNWidgets(rows));
        expect(
          inGroup(name, find.text('Tümünü gör')),
          seeAll ? findsOneWidget : findsNothing,
          reason: name,
        );
      });
    });

    for (final size in const [Size(360, 3000), Size(800, 3000)]) {
      testWidgets('${size.width.toInt()} dp: etiketler yazının altında, yan '
          'yana ve aynı hizada başlar (NFR-05)', (tester) async {
        await open(tester, size: size);
        await search(tester, 'monitör');
        final row = inGroup('Talepler · 8', find.byType(AppListRow)).first;
        Rect rectOf(Finder finder) =>
            tester.getRect(find.descendant(of: row, matching: finder));
        final details = rectOf(find.textContaining('Ayşe Çelik'));
        final status = rectOf(find.widgetWithText(StatusChip, 'Açık'));
        final priority = rectOf(find.byType(PriorityChip));
        expect(status.top, greaterThanOrEqualTo(details.bottom));
        expect(status.left, details.left);
        expect(priority.left, greaterThan(status.right));
      });
    }

    const details = {
      'Cihazlar · 1': '/v1/assets/1',
      'Talepler · 8': '/v1/tickets/12',
      'Zimmetler · 3': '/v1/assignments/7',
      'Bakımlar · 7': '/v1/maintenance/5',
    };
    details.forEach((name, path) {
      testWidgets('$name: satır kendi detayını açar, dönünce sonuç durur '
          '(FR-71, AC-28)', (tester) async {
        final app = await open(tester);
        await search(tester, 'monitör');
        await tap(tester, inGroup(name, find.byType(AppListRow)).first);
        expect(app.requests, contains(path));
        await tap(tester, find.byTooltip('Geri'));
        expect(groups(tester), hasLength(4));
        expect(app.requestCount('/v1/tickets'), 1);
        // Klavye kendiliğinden yeniden açılmaz.
        expect(tester.testTextInput.isVisible, isFalse);
      });
    });

    testWidgets('sonucu olmayan grup gizlenir; hepsi boşsa mesaj (FR-71, '
        'NFR-01)', (tester) async {
      final app = await open(tester);
      app.responses['/v1/assets'] = ok(pageJson(const [], total: 0));
      await search(tester, 'monitör');
      expect(groups(tester), hasLength(3));
      for (final path in searchPaths) {
        app.responses[path] = ok(pageJson(const [], total: 0));
      }
      await search(tester, 'zzzz');
      expect(groups(tester), isEmpty);
      expect(find.text(_noResult), findsOneWidget);
    });

    testWidgets('tek grubun hatası diğerlerini etkilemez, yalnızca o '
        'yeniden denenir (FR-71, NFR-01)', (tester) async {
      final app = await open(tester);
      app.responses['/v1/tickets'] = networkError;
      await search(tester, 'monitör');
      expect(groups(tester), [
        'Cihazlar · 1',
        'Talepler',
        'Zimmetler · 3',
        'Bakımlar · 7',
      ]);
      expect(
        inGroup('Talepler', find.text(AppErrorMessages.network)),
        findsOneWidget,
      );
      app.responses.addAll(searchResponses());
      await tap(tester, find.text('Tekrar dene'));
      expect(groups(tester), contains('Talepler · 8'));
      expect(app.requestCount('/v1/tickets'), 2);
      expect(app.requestCount('/v1/assets'), 1);
    });

    testWidgets('dördü de ağ hatasıysa tek hata; "Tekrar dene" hepsini ister, '
        'metin kalır (NFR-01)', (tester) async {
      final app = await open(tester);
      for (final path in searchPaths) {
        app.responses[path] = networkError;
      }
      await search(tester, 'monitör');
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      expect(groups(tester), isEmpty);
      app.responses.addAll(searchResponses());
      await tap(tester, find.text('Tekrar dene'));
      expect(groups(tester), hasLength(4));
      expect(find.text('monitör'), findsOneWidget);
    });

    testWidgets('rol düşmüşse yetki mesajı (R13)', (tester) async {
      final app = await open(tester);
      for (final path in searchPaths) {
        app.responses[path] = failure(403, 'Erişim reddedildi');
      }
      await search(tester, 'monitör');
      expect(find.byType(SectionCard), findsNWidgets(4));
      expect(find.text(AppErrorMessages.network), findsNothing);
    });

    testWidgets('beklerken grup başına iskelet (NFR-01)', (tester) async {
      final app = await open(tester);
      final slow = Completer<ResponseBody>();
      for (final MapEntry(key: path, value: respond)
          in searchResponses().entries) {
        app.responses[path] = () =>
            Future.delayed(const Duration(milliseconds: 100), respond);
      }
      app.responses['/v1/maintenance'] = () => slow.future;
      await tester.enterText(find.byType(TextField), 'monitör');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AppSkeleton), findsNWidgets(4));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Gelen gruplar bekleyeni beklemez.
      expect(find.byType(AppSkeleton), findsOneWidget);
      expect(groups(tester).last, 'Bakımlar');
      slow.complete(jsonResponse(pageJson([maintenanceJson()]), 200));
      await tester.pumpAndSettle();
      expect(groups(tester).last, 'Bakımlar · 1');
    });
  });

  group('T18 ana sayfa çubuğu ve "Tümünü gör"', () {
    for (final role in ['ADMIN', 'IT_STAFF']) {
      testWidgets('$role: arama, yazmaya hazır açılır (FR-72, AC-29)', (
        tester,
      ) async {
        await open(tester, role: role);
        expect(title('Arama'), findsOneWidget);
        expect(tester.testTextInput.isVisible, isTrue);
        await tap(tester, find.byTooltip('Geri'));
        expect(find.text(_home), findsOneWidget);
      });
    }

    testWidgets('EMPLOYEE /search adresinde ana sayfada kalır, istek gitmez '
        '(FR-72, R13)', (tester) async {
      final app = await openAt(tester, 'EMPLOYEE', '/search');
      expect(title('Arama'), findsNothing);
      expect(find.text('Cihaz etiketi ara…'), findsOneWidget);
      expect(app.requests, isNot(contains('/v1/assignments')));
      expect(app.requests, isNot(contains('/v1/maintenance')));
    });

    const lists = {
      'Cihazlar': ('/v1/assets', assetListItemJson),
      'Talepler': ('/v1/tickets', ticketItemJson),
      'Zimmetler': ('/v1/assignments', assignmentJson),
      'Bakımlar': ('/v1/maintenance', maintenanceJson),
    };
    lists.forEach((name, target) {
      testWidgets('$name listesi aynı metinle ve süzgeçsiz açılır (FR-71)', (
        tester,
      ) async {
        final (path, row) = target;
        final app = await open(tester);
        app.responses[path] = ok(pageJson([row()], total: 9));
        // Ayraç ve Türkçe harf adreste bozulmamalı.
        const text = 'ağ & 50% #12';
        await search(tester, text);
        await tap(tester, inGroup('$name · 9', find.text('Tümünü gör')));
        expect(title(name), findsOneWidget);
        expect(app.lastTo(path).queryParameters, {
          'page': 0,
          'size': 20,
          'q': text,
        });
        expect(find.widgetWithText(TextField, text), findsOneWidget);
        expect(find.textContaining(RegExp('^9 ')), findsOneWidget);
      });
    });

    testWidgets('açık sekmenin eski süzgeci kalkar (FR-71)', (tester) async {
      final app = await openAt(
        tester,
        'IT_STAFF',
        '/assets',
        responses: {
          '/v1/assets': ok(pageJson([assetListItemJson()], total: 9)),
        },
      );
      await search(tester, 'lenovo');
      await tap(tester, find.text('Ana sayfa'));
      await tap(tester, find.text(_home));
      await search(tester, 'dell');
      await tap(tester, inGroup('Cihazlar · 9', find.text('Tümünü gör')));
      expect(app.lastTo('/v1/assets').queryParameters['q'], 'dell');
      expect(find.text('lenovo'), findsNothing);
      expect(find.widgetWithText(TextField, 'dell'), findsOneWidget);
    });
  });

  testWidgets('yatayda çentik payı kutuyu ve sonuçları birlikte kaydırır '
      '(NFR-05)', (tester) async {
    tester.view.padding = const FakeViewPadding(left: 60);
    addTearDown(tester.view.resetPadding);
    await open(tester, size: const Size(1000, 1500));
    await search(tester, 'monitör');
    final cards = [
      for (final card in find.byType(SectionCard).evaluate())
        tester.getRect(find.byWidget(card.widget)),
    ];
    final left = cards.map((r) => r.left).reduce((a, b) => a < b ? a : b);
    final right = cards.map((r) => r.right).reduce((a, b) => a > b ? a : b);
    expect(
      tester.getCenter(find.byType(AppSearchBar)).dx,
      closeTo((left + right) / 2, 0.5),
    );
  });

  for (final size in checkedSizes) {
    testWidgets('T19 arama ${size.width.toInt()} dp, %130 yazı: taşma yok '
        '(NFR-05)', (tester) async {
      final app = await open(tester, size: size, textScale: 1.3);
      expect(tester.takeException(), isNull);
      app.responses['/v1/assets'] = networkError;
      await search(tester, 'monitör');
      expect(tester.takeException(), isNull);
      final columns = {
        for (final card in find.byType(SectionCard).evaluate())
          tester.getTopLeft(find.byWidget(card.widget)).dx,
      };
      expect(columns, hasLength(size.width < 600 ? 1 : 2));
    });
  }
}
