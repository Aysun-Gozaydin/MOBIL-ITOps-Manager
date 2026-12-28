import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/screens/reports/widgets/report_kpis.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_reports.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

const _inventory = '/v1/reports/inventory';
const _tickets = '/v1/reports/tickets';

/// Raporlar ekranını açar. [settle] false ise bitmeyen istek beklenmez.
Future<AppHarness> _open(
  WidgetTester tester, {
  String role = 'IT_STAFF',
  Map<String, Future<ResponseBody> Function()> responses = const {},
  bool settle = true,
}) async {
  final app = AppHarness(token: 't');
  app.repo.onFetchMe = () async => sampleUser(role: role);
  app.responses.addAll(responses);
  await app.pump(tester);
  GoRouter.of(tester.element(find.byType(Scaffold).last)).go('/reports');
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
  return app;
}

Future<void> _tab(WidgetTester tester, String name) =>
    tapAndSettle(tester, find.widgetWithText(Tab, name));

/// Açık sekmenin kaydırılan sayfası; sekme çubuğunun kendi kaydırması sayılmaz.
final _page = find.descendant(
  of: find.byType(TabBarView),
  matching: find.byType(SingleChildScrollView),
);

Future<void> _pull(WidgetTester tester) async {
  await tester.fling(_page, const Offset(0, 400), 1000);
  await tester.pumpAndSettle();
}

/// Özet kutusu: başlığı ve değeri aynı kutuda.
Finder _kpi(String title, String value) => find.ancestor(
  of: find.text(value),
  matching: find.ancestor(
    of: find.text(title),
    matching: find.byType(ReportKpi),
  ),
);

/// Ekran okuyucunun okuduğu satır; aynı adda birden çok satır olmaz.
Finder _spoken(String label) => find.bySemanticsLabel(label);

void main() {
  group('T17 yükleme (FR-46, NFR-01, K17)', () {
    testWidgets('sekme ilk açılışta bir kez istenir, geri dönünce yeniden '
        'istenmez', (tester) async {
      final app = await _open(tester);
      expect(app.requestCount(_inventory), 1);
      expect(app.requestCount(_tickets), 0);

      await _tab(tester, 'Talepler');
      expect(app.requestCount(_tickets), 1);
      await _tab(tester, 'Cihazlar');
      await _tab(tester, 'Talepler');
      expect(app.requestCount(_inventory), 1);
      expect(app.requestCount(_tickets), 1);
    });

    testWidgets('bir sekmenin hatası diğerini etkilemez, "Tekrar dene" '
        'yalnızca onu ister', (tester) async {
      var isDown = true;
      final app = await _open(
        tester,
        responses: {
          _inventory: () async => isDown
              ? jsonResponse({'message': 'x'}, 500)
              : jsonResponse(inventoryReportJson(), 200),
        },
      );
      expect(find.text('Tekrar dene'), findsOneWidget);
      await _tab(tester, 'Talepler');
      expect(_kpi('Toplam talep', '140'), findsOneWidget);

      isDown = false;
      await _tab(tester, 'Cihazlar');
      await tapAndSettle(tester, find.text('Tekrar dene'));
      expect(_kpi('Toplam', '151'), findsOneWidget);
      expect(app.requestCount(_tickets), 1);
    });

    testWidgets('yüklenirken iskelet görünür', (tester) async {
      final answer = Completer<ResponseBody>();
      await _open(
        tester,
        settle: false,
        responses: {_inventory: () => answer.future},
      );
      expect(find.byType(AppSkeleton), findsOneWidget);
      answer.complete(jsonResponse(inventoryReportJson(), 200));
      await tester.pumpAndSettle();
      expect(find.byType(AppSkeleton), findsNothing);
      expect(find.text('Cihaz durumu'), findsOneWidget);
    });

    testWidgets('hiç kayıt yoksa boş durum çizimi ve "Yenile"', (tester) async {
      final app = await _open(
        tester,
        responses: {
          _inventory: () async => jsonResponse({
            'assetStatus': <Object>[],
            'categories': <Object>[],
            'departmentDistribution': <Object>[],
          }, 200),
        },
      );
      expect(find.text('Gösterilecek veri yok'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      await tapAndSettle(tester, find.text('Yenile'));
      expect(app.requestCount(_inventory), 2);
    });

    testWidgets('aşağı çekince yalnızca açık sekme yenilenir; hatada eski '
        'grafikler kalır (NFR-02)', (tester) async {
      var requests = 0;
      final app = await _open(
        tester,
        responses: {
          _inventory: () async {
            requests++;
            if (requests == 3) return jsonResponse({'message': 'x'}, 500);
            final json = inventoryReportJson();
            if (requests == 2) {
              (json['assetStatus'] as List).first['count'] = 63;
            }
            return jsonResponse(json, 200);
          },
        },
      );
      await _pull(tester);
      expect(_kpi('Toplam', '152'), findsOneWidget);
      await _pull(tester);
      expect(requests, 3);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(_kpi('Toplam', '152'), findsOneWidget);
      expect(app.requestCount(_tickets), 0);
    });
  });

  testWidgets('T18 özet kutuları: Cihazlar ve Talepler; değerler sekmenin tek '
      'isteğinden gelir (FR-46, K13)', (tester) async {
    final app = await _open(tester);
    expect(_kpi('Toplam', '151'), findsOneWidget);
    expect(_kpi('Müsait', '60'), findsOneWidget);
    expect(_kpi('Arızalı', '9'), findsOneWidget);
    await _tab(tester, 'Talepler');
    expect(_kpi('Toplam talep', '140'), findsOneWidget);
    expect(_kpi('Açık talep', '26'), findsOneWidget);
    expect(
      app.requests.where(
        (path) =>
            path.startsWith('/v1/reports/') && path != '/v1/reports/overview',
      ),
      [_inventory, _tickets],
    );
  });

  group('T18 grafikler (FR-46, K13, K15)', () {
    testWidgets('Ç1 - Ç3: her ad ve değer yazıyla ve ekran okuyucuda; sıfır '
        'olan satır da yazılır', (tester) async {
      setScreen(tester, const Size(360, 2400));
      final semantics = tester.ensureSemantics();
      await _open(tester);
      for (final label in [
        'Zimmetli, 62 cihaz',
        'Müsait, 60 cihaz',
        'Emekli, 13 cihaz',
        'Arızalı, 9 cihaz',
        'Bakımda, 7 cihaz',
        'Dizüstü Bilgisayar, 55 cihaz',
        'Sunucu, 0 cihaz',
        'Muhasebe, 30 kişisel, 28 ortak cihaz',
        'Bilgi İşlem, 1 kişisel, 14 ortak cihaz',
      ]) {
        expect(_spoken(label), findsOneWidget, reason: label);
      }
      expect(find.text('62'), findsOneWidget);
      expect(find.text('30 kişisel · 28 ortak'), findsOneWidget);
      expect(find.text('Kişisel'), findsOneWidget);
      expect(find.text('Ortak'), findsOneWidget);
      expect(
        find.text('Zimmetli olmayan: 44 cihaz. Emekli hariç.'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('çubukların uzunluğu değerle orantılı, ölçek ortaktır', (
      tester,
    ) async {
      setScreen(tester, const Size(360, 2400));
      await _open(tester);
      final charts = tester
          .widgetList<BarChart>(find.byType(BarChart))
          .map((c) => c.data)
          .toList();
      // Ç1: beş satır, en büyüğü 62.
      expect(
        [for (final c in charts.take(5)) c.barGroups.single.barRods.single.toY],
        [62, 60, 13, 9, 7],
      );
      expect({for (final c in charts.take(5)) c.maxY}, {62});
      // Ç3: iki parça, aralarında boşluk; boylar değerin kendisi.
      final stacked = charts
          .map((c) => c.barGroups.single.barRods)
          .where((rods) => rods.length == 2);
      expect(
        [
          for (final rods in stacked)
            [for (final r in rods) (r.toY - r.fromY).round()],
        ],
        [
          [30, 28],
          [1, 14],
        ],
      );
      for (final rods in stacked) {
        expect(rods.last.fromY, greaterThan(rods.first.toY));
      }
    });

    testWidgets('Ç5: açık, çözülen ve ortalama süre; süresi olmayan yazılmaz', (
      tester,
    ) async {
      setScreen(tester, const Size(360, 2400));
      await _open(tester);
      await _tab(tester, 'Talepler');
      expect(
        find.text('12 açık · 54 çözülen · ortalama 30,5 saat'),
        findsOneWidget,
      );
      expect(find.text('2 açık · 0 çözülen'), findsOneWidget);
    });

    testWidgets('Ç4: aya dokununca değerleri yazar; tablo aynı on iki sayıyı '
        'verir', (tester) async {
      setScreen(tester, const Size(360, 2400));
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await _tab(tester, 'Talepler');
      expect(find.text('(sürüyor)'), findsOneWidget);
      expect(_spoken('Temmuz 2026: 24 açılan, 20 çözülen'), findsOneWidget);

      await tapAndSettle(tester, find.text('Ara'));
      expect(find.text('Aralık 2026: 21 açılan, 9 çözülen'), findsOneWidget);
      await tapAndSettle(tester, find.text('Kas'));
      expect(find.text('Kasım 2026: 19 açılan, 0 çözülen'), findsOneWidget);

      await tapAndSettle(tester, find.text('Tablo olarak göster'));
      final cells = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(Table),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data)
          .toList();
      expect(cells, [
        ...['Ay', 'Açılan', 'Çözülen'],
        ...['Temmuz 2026', '24', '20'],
        ...['Ağustos 2026', '31', '27'],
        ...['Eylül 2026', '18', '22'],
        ...['Ekim 2026', '27', '25'],
        ...['Kasım 2026', '19', '0'],
        ...['Aralık 2026 (sürüyor)', '21', '9'],
      ]);
      await tapAndSettle(tester, find.text('Grafik olarak göster'));
      expect(find.byType(Table), findsNothing);
      semantics.dispose();
    });

    testWidgets('yalnızca bir grafiğin değerleri 0 ise kartında yazar', (
      tester,
    ) async {
      final json = ticketReportJson();
      for (final month in json['trend'] as List) {
        month['opened'] = 0;
        month['resolved'] = 0;
      }
      await _open(
        tester,
        responses: {_tickets: () async => jsonResponse(json, 200)},
      );
      await _tab(tester, 'Talepler');
      expect(find.text('Gösterilecek veri yok'), findsOneWidget);
      expect(find.text('Tablo olarak göster'), findsNothing);
      expect(find.text('Kategoriye göre talepler'), findsOneWidget);
    });
  });

  group('T17 rol (FR-47, K14)', () {
    testWidgets('IT_STAFF: "Maliyet" yok ve isteği hiç gitmez', (tester) async {
      final app = await _open(tester);
      for (final name in ['Talepler', 'Bakım', 'Cihazlar']) {
        await _tab(tester, name);
      }
      expect(find.byType(Tab), findsNWidgets(3));
      expect(find.text('Maliyet'), findsNothing);
      expect(app.requestCount('/v1/reports/costs'), 0);
    });

    testWidgets('ADMIN: "Maliyet" var, isteği sekme açılınca gider', (
      tester,
    ) async {
      final app = await _open(tester, role: 'ADMIN');
      expect(find.byType(Tab), findsNWidgets(4));
      expect(app.requestCount('/v1/reports/costs'), 0);
      await _tab(tester, 'Maliyet');
      expect(app.requestCount('/v1/reports/costs'), 1);
    });
  });

  group('T18 bakım ve maliyet (FR-46, FR-47, K13, K15)', () {
    testWidgets('Ç6, Ç7: sayılar ve kapsam notları', (tester) async {
      setScreen(tester, const Size(360, 2400));
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await _tab(tester, 'Bakım');
      expect(_kpi('Geciken', '9'), findsOneWidget);
      expect(_kpi('Yaklaşan', '8'), findsOneWidget);
      for (final label in [
        'Geciken, 9 bakım',
        'Planlandı, 10 bakım',
        'Devam ediyor, 4 bakım',
        'Beklemede, 3 bakım',
        'Süresi geçti, planı yok, 37 cihaz',
        'Süresi geçti, planlı, 18 cihaz',
        'Süresi gelmedi, 52 cihaz',
      ]) {
        expect(_spoken(label), findsOneWidget, reason: label);
      }
      expect(find.textContaining('En eski 100'), findsNothing);
      semantics.dispose();
    });

    testWidgets('Ç6: 100 satır gelirse sınır yazar', (tester) async {
      await _open(
        tester,
        responses: {
          '/v1/reports/maintenance': () async => jsonResponse(
            maintenanceReportJson(overdue: 50, planned: 43),
            200,
          ),
        },
      );
      await _tab(tester, 'Bakım');
      expect(find.text('En eski 100 açık bakıma göre.'), findsOneWidget);
    });

    testWidgets('Ç8, Ç9: tutarlar; satır cihaz detayını açar', (tester) async {
      setScreen(tester, const Size(360, 2400));
      final semantics = tester.ensureSemantics();
      await _open(tester, role: 'ADMIN');
      await _tab(tester, 'Maliyet');
      expect(_kpi('Bakım maliyeti', '41.000,50 ₺'), findsOneWidget);
      expect(_kpi('Satın alma değeri', '2.768.500,00 ₺'), findsOneWidget);
      for (final label in [
        'Yazıcı, 28.700,00 ₺',
        'Dizüstü Bilgisayar, 12.300,50 ₺',
        'Aksesuar, 0,00 ₺',
        'YZ-0018, HP LaserJet M404, 20.450,00 ₺',
        'PC-0007, Dell Latitude 5440, 4.100,25 ₺',
      ]) {
        expect(_spoken(label), findsOneWidget, reason: label);
      }
      semantics.dispose();
      await tapAndSettle(tester, find.text('YZ-0018'));
      expect(pageTitle('A-0001'), findsOneWidget);
    });
  });

  group('T20 yerleşim (NFR-05, NFR-10, K18)', () {
    for (final size in checkedSizes) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${size.width.toInt()} × ${size.height.toInt()}, yazı '
            '×$scale: taşma yok', (tester) async {
          setScreen(tester, size, textScale: scale);
          await _open(tester, role: 'ADMIN');
          for (final tab in tester.widgetList<Tab>(find.byType(Tab)).toList()) {
            await _tab(tester, tab.text!);
            await tester.drag(_page, const Offset(0, -3000));
            await tester.pumpAndSettle();
            final position = tester
                .state<ScrollableState>(
                  find
                      .descendant(of: _page, matching: find.byType(Scrollable))
                      .first,
                )
                .position;
            expect(position.pixels, closeTo(position.maxScrollExtent, 0.01));
            expect(tester.takeException(), isNull, reason: tab.text);
          }
        });
      }
    }

    testWidgets('tablette iki sütun, telefonda tek sütun', (tester) async {
      setScreen(tester, const Size(800, 1000));
      await _open(tester);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('Cihaz durumu'), top('Kategoriye göre cihaz'));
      tester.view.physicalSize = const Size(360, 2400);
      await tester.pumpAndSettle();
      expect(top('Kategoriye göre cihaz'), greaterThan(top('Cihaz durumu')));
    });

    testWidgets('animasyonlar kapalıyken grafik beklemeden çizilir (NFR-12)', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _open(tester);
      expect(
        {
          for (final c in tester.widgetList<BarChart>(find.byType(BarChart)))
            c.duration,
        },
        {Duration.zero},
      );
    });
  });
}
