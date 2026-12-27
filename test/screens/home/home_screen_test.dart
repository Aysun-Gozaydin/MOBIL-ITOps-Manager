import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/widgets/stat_card.dart';
import 'package:itops_mobile/widgets/skeleton.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/pump_app.dart';
import '../../fakes/sample_summaries.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

const _me = '/v1/reports/me';
const _overview = '/v1/reports/overview';
const _unread = '/v1/notifications/unread-count';

Future<ResponseBody> _networkError() async => throw DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
);

Finder _title(String text) => pageTitle(text);

/// Karttaki sayı; başlığı [title] olan kart yoksa test kalır.
int _count(WidgetTester tester, String title) => tester
    .widgetList<StatCard>(find.byType(StatCard))
    .singleWhere((card) => card.title == title)
    .count;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pullDown(WidgetTester tester) async {
  await tester.fling(
    find.textContaining('Günaydın'),
    const Offset(0, 400),
    1000,
  );
  await tester.pumpAndSettle();
}

void main() {
  Future<AppHarness> open(
    WidgetTester tester,
    String role, {
    Map<String, Future<ResponseBody> Function()> responses = const {},
    Size size = const Size(400, 800),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = AppHarness(token: 't')..responses.addAll(responses);
    app.repo.onFetchMe = () async => sampleUser(role: role);
    await app.pump(tester);
    return app;
  }

  testWidgets('T05 EMPLOYEE yalnızca kendi özetini ister ve görür (FR-10)', (
    tester,
  ) async {
    final app = await open(tester, 'EMPLOYEE');
    expect(app.requests, contains(_me));
    expect(app.requests, isNot(contains(_overview)));
    expect(find.text('Günaydın, Deneme'), findsOneWidget);
    expect(_count(tester, 'Cihazlarım'), 3);
    expect(_count(tester, 'Açık taleplerim'), 1);
    expect(_count(tester, 'Tüm taleplerim'), 5);
    expect(find.byType(StatCard), findsNWidgets(3));
  });

  for (final role in ['ADMIN', 'IT_STAFF']) {
    testWidgets('T05 $role yalnızca kurum özetini ister ve görür (FR-11)', (
      tester,
    ) async {
      final app = await open(tester, role);
      expect(app.requests, contains(_overview));
      expect(app.requests, isNot(contains(_me)));
      const expected = {
        'Toplam cihaz': 100,
        'Müsait': 31,
        'Zimmetli': 52,
        'Bakımda': 11,
        'Arızalı': 6,
        'Aktif zimmet': 53,
        'Açık talep': 24,
        'Acil talep': 7,
        'Atanmamış talep': 5,
        'Geciken bakım': 2,
        'Yaklaşan bakım': 14,
      };
      expected.forEach((title, count) {
        expect(_count(tester, title), count, reason: title);
      });
      expect(find.byType(StatCard), findsNWidgets(expected.length));
      expect(find.text('Emekli hariç'), findsOneWidget);
    });
  }

  testWidgets('T06 yüklenirken gösterge, menü açık (NFR-01)', (tester) async {
    final answer = Completer<ResponseBody>();
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = AppHarness(token: 't');
    app.responses[_me] = () => answer.future;
    await app.pump(tester, settle: false);
    expect(_title('Ana sayfa'), findsOneWidget);
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    answer.complete(jsonResponse(mySummaryJson(), 200));
    await tester.pumpAndSettle();
    expect(find.byType(AppSkeleton), findsNothing);
    expect(_count(tester, 'Cihazlarım'), 3);
  });

  testWidgets('T06 hata: Türkçe mesaj, "Tekrar dene" yeniler (NFR-01)', (
    tester,
  ) async {
    final app = await open(tester, 'EMPLOYEE', responses: {_me: _networkError});
    expect(find.text(AppErrorMessages.network), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    app.responses[_me] = () async => jsonResponse(mySummaryJson(), 200);
    await _tap(tester, find.text('Tekrar dene'));
    expect(_count(tester, 'Cihazlarım'), 3);
  });

  testWidgets('T06 eksik alanlı cevap 0 değil hata gösterir (NFR-04)', (
    tester,
  ) async {
    await open(
      tester,
      'ADMIN',
      responses: {
        _overview: () async => jsonResponse({
          'summary': orgSummaryJson()..remove('faultyAssets'),
        }, 200),
      },
    );
    expect(find.text(AppErrorMessages.server), findsOneWidget);
    expect(find.byType(StatCard), findsNothing);
  });

  testWidgets('T06 boş durum rolüne göre anlatılır (NFR-01)', (tester) async {
    await open(
      tester,
      'EMPLOYEE',
      responses: {
        _me: () async => jsonResponse(
          mySummaryJson(assets: 0, pending: 0, open: 0, total: 0),
          200,
        ),
      },
    );
    expect(find.text('Üzerinize kayıtlı cihaz veya talep yok'), findsOneWidget);
    expect(find.text('Yenile'), findsOneWidget);
  });

  testWidgets('T06 kurum boşsa ayrı mesaj (NFR-01)', (tester) async {
    await open(
      tester,
      'ADMIN',
      responses: {
        _overview: () async => jsonResponse({
          'summary': orgSummaryJson().map((key, _) => MapEntry(key, 0)),
        }, 200),
      },
    );
    expect(find.text('Kurumda henüz kayıt yok'), findsOneWidget);
  });

  testWidgets('T07 aşağı çekince yenilenir; hatada eski sayı kalır (NFR-02)', (
    tester,
  ) async {
    final app = await open(tester, 'EMPLOYEE');
    final badgeRequests = app.requestCount(_unread);
    app.responses[_me] = () async =>
        jsonResponse(mySummaryJson(assets: 8), 200);
    await _pullDown(tester);
    expect(_count(tester, 'Cihazlarım'), 8);
    expect(app.requestCount(_unread), badgeRequests + 1);

    app.responses[_me] = _networkError;
    await _pullDown(tester);
    expect(_count(tester, 'Cihazlarım'), 8);
    expect(
      find.widgetWithText(SnackBar, AppErrorMessages.network),
      findsOneWidget,
    );
  });

  testWidgets('T07 yenilerken oturum bittiyse giriş ekranı (FR-07)', (
    tester,
  ) async {
    final app = await open(tester, 'EMPLOYEE');
    app.responses[_me] = () async => jsonResponse({'status': 401}, 401);
    await _pullDown(tester);
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.text(AppErrorMessages.sessionExpired), findsOneWidget);
    expect(app.storage.token, isNull);
  });

  testWidgets('T08 teslim onayı uyarısı 2 ise en üstte, dokununca zimmetler '
      '(FR-10, FR-12)', (tester) async {
    await open(tester, 'EMPLOYEE');
    final warning = find.text('2 cihaz teslim onayınızı bekliyor');
    expect(
      tester.getTopLeft(warning).dy,
      lessThan(tester.getTopLeft(find.byType(StatCard).first).dy),
    );
    await _tap(tester, warning);
    expect(_title('Zimmetlerim'), findsOneWidget);
    await _tap(tester, find.byTooltip('Geri'));
    expect(_title('Ana sayfa'), findsOneWidget);
  });

  testWidgets('T08 bekleyen teslim yoksa uyarı da yok (FR-10)', (tester) async {
    await open(
      tester,
      'EMPLOYEE',
      responses: {
        _me: () async => jsonResponse(mySummaryJson(pending: 0), 200),
      },
    );
    expect(find.textContaining('teslim onayınızı'), findsNothing);
  });

  testWidgets('T09 kart ilgili bölümü açar (FR-12)', (tester) async {
    await open(tester, 'ADMIN');
    const targets = {
      'Toplam cihaz': 'Cihazlar',
      'Müsait': 'Cihazlar',
      'Zimmetli': 'Cihazlar',
      'Bakımda': 'Cihazlar',
      'Arızalı': 'Cihazlar',
      'Aktif zimmet': 'Zimmetler',
      'Açık talep': 'Talepler',
      'Acil talep': 'Talepler',
      'Atanmamış talep': 'Talepler',
      'Geciken bakım': 'Bakımlar',
      'Yaklaşan bakım': 'Bakımlar',
    };
    for (final MapEntry(key: card, value: section) in targets.entries) {
      await _tap(tester, find.widgetWithText(StatCard, card));
      expect(_title(section), findsOneWidget, reason: card);
      final isTab = !{'Bakımlar', 'Zimmetler'}.contains(section);
      expect(find.byType(NavigationBar), isTab ? findsOneWidget : findsNothing);
      await _tap(
        tester,
        isTab ? find.text('Ana sayfa') : find.byTooltip('Geri'),
      );
      expect(_title('Ana sayfa'), findsOneWidget, reason: card);
    }
  });

  group('rozet', () {
    Future<ResponseBody> Function() unread(int count) =>
        () async => jsonResponse({'unread': count}, 200);

    bool isVisible(WidgetTester tester) =>
        tester.widget<Badge>(find.byType(Badge).first).isLabelVisible;

    testWidgets('T10 0 ise yok, 3 ise "3", 120 ise "99+" (FR-42)', (
      tester,
    ) async {
      final app = await open(tester, 'EMPLOYEE');
      expect(isVisible(tester), isFalse);

      // Bildirimler sekmesine girilince yeniden alınır.
      app.responses[_unread] = unread(3);
      await _tap(tester, find.text('Bildirimler'));
      expect(find.text('3'), findsWidgets);
      expect(
        find.bySemanticsLabel(RegExp('3 okunmamış bildirim')),
        findsWidgets,
      );

      // Uygulama arka plandan dönünce de alınır.
      app.responses[_unread] = unread(120);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('99+'), findsWidgets);
    });

    testWidgets('T10 rozet hatası ana sayfayı etkilemez (FR-42)', (
      tester,
    ) async {
      await open(tester, 'EMPLOYEE', responses: {_unread: _networkError});
      expect(isVisible(tester), isFalse);
      expect(find.byType(SnackBar), findsNothing);
      expect(_count(tester, 'Cihazlarım'), 3);
    });
  });

  for (final (width, columns) in const [
    (360.0, 2),
    (599.0, 2),
    (600.0, 3),
    (800.0, 3),
    (1000.0, 4),
  ]) {
    testWidgets('T11 T12 ${width.toInt()} dp, %130 yazı: $columns sütun, '
        'taşma yok (NFR-05)', (tester) async {
      await open(tester, 'ADMIN', size: Size(width, 800), textScale: 1.3);
      final tops = [
        for (final element in find.byType(StatCard).evaluate().take(5))
          tester.getTopLeft(find.byWidget(element.widget)).dy,
      ];
      expect(tops.where((top) => top == tops.first), hasLength(columns));
      expect(tester.takeException(), isNull);
    });
  }
}
