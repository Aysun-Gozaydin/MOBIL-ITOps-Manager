import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/core/app_icons.dart';
import 'package:itops_mobile/providers/auth_provider.dart';
import 'package:itops_mobile/screens/assets/asset_scan_screen.dart';
import 'package:itops_mobile/widgets/app_list_row.dart';
import 'package:itops_mobile/widgets/app_search_bar.dart';
import 'package:itops_mobile/widgets/offline_banner.dart';

import '../fakes/pump_app.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_maintenance.dart';
import '../fakes/sample_notifications.dart';
import '../fakes/sample_tickets.dart';
import '../fakes/sample_user.dart';
import 'assets/asset_test_helpers.dart';

/// Liste adresi → (istek yolu, satırın yazısı, ekleme düğmesinin yazısı).
const _lists = {
  '/assets': ('/v1/assets', 'Dell Latitude 5440', 'Cihaz ekle'),
  '/tickets': ('/v1/tickets', 'KOPYA-TALEP', 'Talep aç'),
  '/assignments': ('/v1/assignments', 'Dell Latitude 5440', 'Zimmetle'),
  '/maintenance': ('/v1/maintenance', 'Dell Latitude 5440', 'Bakım planla'),
  '/notifications': ('/v1/notifications', 'KOPYA-BILDIRIM', null),
};

Map<String, dynamic> _page(String path, {int total = 1}) => pageJson([
  switch (path) {
    '/v1/assets' => assetListItemJson(),
    '/v1/tickets' => ticketItemJson(title: 'KOPYA-TALEP'),
    '/v1/assignments' => assignmentJson(),
    '/v1/maintenance' => maintenanceJson(cost: 987654),
    _ => notificationJson(title: 'KOPYA-BILDIRIM'),
  },
], total: total);

const _filtersClosed = 'Arama ve filtreler internet gelince açılır.';
const _resetFilters = 'Arama ve filtreyi sıfırla';
const _strip = 'Çevrimdışı · Son güncelleme 26.12.2026 10:00';

void _go(WidgetTester tester, String location) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);

Future<void> _visit(WidgetTester tester, String location) async {
  _go(tester, location);
  await tester.pumpAndSettle();
  await tester.pumpAndSettle();
}

void _cutInternet(AppHarness app) {
  for (final path in app.responses.keys.toList()) {
    app.responses[path] = networkError;
  }
}

/// Uygulama kapanıp açılır: bellekteki her şey gider, telefonda saklanan kalır. Sunucu yalnızca
/// oturumu doğrulayana kadar açıktır.
Future<AppHarness> _reopenOffline(
  WidgetTester tester,
  AppHarness before,
  String location, {
  String role = 'ADMIN',
}) async {
  await tester.pumpWidget(const SizedBox());
  final app = AppHarness(token: 't', listStorage: before.listStorage);
  app.repo.onFetchMe = () async => sampleUser(role: role);
  final health = app.responses['/health']!;
  _cutInternet(app);
  app.responses['/health'] = health;
  await app.pump(tester);
  await _visit(tester, location);
  return app;
}

VoidCallback? _fabAction(WidgetTester tester, String label) => tester
    .widget<FloatingActionButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.byType(FloatingActionButton),
      ),
    )
    .onPressed;

void main() {
  _lists.forEach((route, expected) {
    final (path, row, addLabel) = expected;

    testWidgets('T09 $route: internet kesilince son liste, zamanı ve kapalı '
        'ekleme düğmesi; internet gelince şerit kalkar (AC-20, FR-63)', (
      tester,
    ) async {
      final first = await openAt(
        tester,
        'ADMIN',
        route,
        responses: {path: ok(_page(path))},
      );
      expect(find.byType(OfflineBanner), findsNothing);
      if (addLabel != null) expect(_fabAction(tester, addLabel), isNotNull);

      final app = await _reopenOffline(tester, first, route);
      expect(find.text(_strip), findsOneWidget);
      expect(find.text(row), findsOneWidget);
      if (addLabel != null) expect(_fabAction(tester, addLabel), isNull);

      app.responses[path] = ok(_page(path));
      await tap(tester, find.text('Yenile'));
      expect(find.byType(OfflineBanner), findsNothing);
      expect(find.text(row), findsOneWidget);
      if (addLabel != null) expect(_fabAction(tester, addLabel), isNotNull);
    });

    testWidgets('T09 $route: kopya yoksa bugünkü hata ekranı (AC-14)', (
      tester,
    ) async {
      await openAt(tester, 'ADMIN', route, responses: {path: networkError});
      expect(find.byType(OfflineBanner), findsNothing);
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
    });

    testWidgets('T09 $route: 403 alan kullanıcıya kopya gösterilmez '
        '(FR-63)', (tester) async {
      final first = await openAt(
        tester,
        'ADMIN',
        route,
        responses: {path: ok(_page(path))},
      );
      final app = await _reopenOffline(tester, first, '/home');
      app.responses[path] = failure(403, 'x');
      await _visit(tester, route);
      expect(find.byType(AppListRow), findsNothing);
      expect(find.text(AppErrorMessages.forbidden), findsOneWidget);
    });
  });

  for (final (route, tab) in [
    ('/assets', 'Cihazlar'),
    ('/tickets', 'Talepler'),
  ]) {
    testWidgets('T09 $route: açık sekmeye internetsiz dönülünce şerit çıkar '
        '(AC-20)', (tester) async {
      final app = await openAt(tester, 'ADMIN', route);
      _cutInternet(app);
      final before = app.requestCount(_lists[route]!.$1);
      Finder menu(String name) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(name),
      );
      await tap(tester, menu('Ana sayfa'));
      await tap(tester, menu(tab));
      expect(app.requestCount(_lists[route]!.$1), before);
      expect(find.text(_strip), findsOneWidget);
      expect(find.byType(AppListRow), findsOneWidget);
    });
  }

  for (final route in ['/assets', '/tickets', '/assignments', '/maintenance']) {
    final (path, row, _) = _lists[route]!;
    TextField search(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField));
    Iterable<InputChip> filters(WidgetTester tester) =>
        tester.widgetList<InputChip>(find.byType(InputChip));

    testWidgets('T09 $route: çevrimdışı arama ve filtreler kapalı, aranan '
        'alanların ipucu yazmaz; internet gelince açılır (FR-63)', (
      tester,
    ) async {
      final app = await openAt(
        tester,
        'ADMIN',
        route,
        responses: {path: ok(_page(path))},
      );
      final helper = tester
          .widget<AppSearchBar>(find.byType(AppSearchBar))
          .helper!;
      expect(search(tester).enabled, isNot(false));
      expect(filters(tester).every((chip) => chip.isEnabled), isTrue);

      _cutInternet(app);
      await pullDown(tester, find.byType(AppListRow));
      expect(search(tester).enabled, isFalse);
      expect(filters(tester), isNotEmpty);
      expect(filters(tester).any((chip) => chip.isEnabled), isFalse);
      expect(find.text(helper), findsNothing);
      expect(find.text(_filtersClosed), findsOneWidget);
      expect(find.text(_resetFilters), findsNothing);

      app.responses[path] = ok(_page(path));
      await tap(tester, find.text('Yenile'));
      expect(search(tester).enabled, isNot(false));
      expect(filters(tester).every((chip) => chip.isEnabled), isTrue);
      expect(find.text(helper), findsOneWidget);
      expect(find.text(_filtersClosed), findsNothing);
    });

    testWidgets('T09 $route: arama sırasında internet kesilirse sıfırlayınca '
        'saklanan listeye dönülür (FR-63)', (tester) async {
      final app = await openAt(
        tester,
        'ADMIN',
        route,
        responses: {path: ok(_page(path))},
      );
      _cutInternet(app);
      await tester.enterText(find.byType(TextField), 'SN-DL-0001');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(row), findsNothing);
      expect(find.text(AppErrorMessages.network), findsOneWidget);
      expect(find.byTooltip('Aramayı temizle'), findsNothing);

      await tap(tester, find.text(_resetFilters));
      expect(search(tester).controller!.text, isEmpty);
      expect(find.text(row), findsOneWidget);
      expect(find.text(_strip), findsOneWidget);
      expect(find.text(_resetFilters), findsNothing);
    });
  }

  testWidgets('T09 bildirimlerde çevrimdışı "Okunmamış" kapalı, "Tümü" '
      'saklanan listeye döndürür (FR-63)', (tester) async {
    const path = '/v1/notifications';
    final app = await openAt(
      tester,
      'ADMIN',
      '/notifications',
      responses: {path: ok(_page(path))},
    );
    ChoiceChip chip(String label) =>
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));
    _cutInternet(app);
    await tap(tester, find.text('Okunmamış'));
    expect(find.text('KOPYA-BILDIRIM'), findsNothing);
    expect(chip('Okunmamış').isEnabled, isFalse);

    await tap(tester, find.text('Tümü'));
    expect(find.text('KOPYA-BILDIRIM'), findsOneWidget);
    expect(find.text(_strip), findsOneWidget);
    expect(chip('Okunmamış').isEnabled, isFalse);
    expect(find.text('Filtreler internet gelince açılır.'), findsOneWidget);
  });

  testWidgets('T09 çevrimdışı QR simgesi soluktur, dokununca nedenini söyler; '
      'internet gelince okutma açılır (FR-62, FR-63)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/assets');
    final qr = find.byTooltip('QR / barkod okut');
    Color? iconColor() =>
        IconTheme.of(tester.element(find.byIcon(AppIcons.qrCodeScanner))).color;
    final openColor = iconColor();

    final working = {...app.responses};
    _cutInternet(app);
    await pullDown(tester, find.byType(AppListRow));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(iconColor(), isNot(openColor));
    await tap(tester, qr);
    expect(find.text('QR okutma internet gelince açılır.'), findsOneWidget);
    expect(find.byType(AssetScanScreen), findsNothing);

    app.responses.addAll(working);
    await tap(tester, find.text('Yenile'));
    expect(iconColor(), openColor);
    await tap(tester, qr);
    expect(find.byType(AssetScanScreen), findsOneWidget);
  });

  testWidgets('T09 aşağı çekince internet yoksa satırlar kalır, şerit çıkar '
      '(FR-63, NFR-02)', (tester) async {
    final app = await openAt(tester, 'ADMIN', '/assets');
    _cutInternet(app);
    await pullDown(tester, find.byType(AppListRow));
    expect(find.text(_strip), findsOneWidget);
    expect(find.byType(AppListRow), findsOneWidget);
  });

  testWidgets('T09 listenin tamamı yoksa kaç kaydın gösterildiği yazar '
      '(FR-63)', (tester) async {
    final first = await openAt(
      tester,
      'ADMIN',
      '/assets',
      responses: {'/v1/assets': ok(_page('/v1/assets', total: 245))},
    );
    expect(find.textContaining('245 cihaz'), findsOneWidget);
    await _reopenOffline(tester, first, '/assets');
    expect(find.text('1 / 245 kayıt gösteriliyor'), findsOneWidget);
    expect(find.textContaining('245 cihaz'), findsNothing);
  });

  testWidgets('T09 çevrimdışı satır kaymaz, bildirimde menü ve "Tümünü okundu '
      'yap" kapalıdır (FR-63)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/notifications',
      responses: {
        '/v1/notifications/unread-count': ok({'unread': 1}),
        '/v1/assets': ok(pageJson([assetListItemJson(status: 'AVAILABLE')])),
      },
    );
    AppListRow rowOf() => tester.widget<AppListRow>(find.byType(AppListRow));
    VoidCallback? button(String tooltip) => tester
        .widget<IconButton>(
          find.ancestor(
            of: find.byTooltip(tooltip),
            matching: find.byType(IconButton),
          ),
        )
        .onPressed;
    expect(rowOf().swipeAction, isNotNull);
    expect(button('Tümünü okundu yap'), isNotNull);
    await _visit(tester, '/assets');
    expect(rowOf().swipeAction, isNotNull);

    _cutInternet(app);
    await pullDown(tester, find.byType(AppListRow));
    expect(rowOf().swipeAction, isNull);

    await _visit(tester, '/notifications');
    await pullDown(tester, find.byType(AppListRow));
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(rowOf().swipeAction, isNull);
    expect(button('Tümünü okundu yap'), isNull);
    expect(button('Bildirim işlemleri'), isNull);
  });

  testWidgets('T09 çevrimdışı açılan bildirim okundu isteği göndermez '
      '(FR-63)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/notifications',
      responses: {
        '/v1/notifications': ok(pageJson([notificationJson(id: 5)])),
      },
    );
    _cutInternet(app);
    await pullDown(tester, find.byType(AppListRow));
    app.sent.clear();
    await tap(tester, find.byType(AppListRow));
    expect(app.sent.where((r) => r.method != 'GET'), isEmpty);
  });

  testWidgets('T09 çalışan yalnızca kendi kopyasını görür; satırdan açılan '
      'detay bugünkü hata ekranıdır (FR-63)', (tester) async {
    final first = await openAt(tester, 'EMPLOYEE', '/assets');
    await _reopenOffline(tester, first, '/assets', role: 'EMPLOYEE');
    expect(find.text(_strip), findsOneWidget);
    await tap(tester, find.byType(AppListRow));
    expect(find.text(AppErrorMessages.network), findsOneWidget);
  });

  testWidgets('T07 saklanan metinlerde maliyet, token ve seri numarası yok '
      '(FR-63, NFR-06)', (tester) async {
    final app = await openAt(
      tester,
      'ADMIN',
      '/maintenance',
      responses: {
        for (final (path, _, _) in _lists.values) path: ok(_page(path)),
      },
    );
    for (final route in _lists.keys) {
      await _visit(tester, route);
    }
    expect(app.listStorage.data, hasLength(5));
    final all = app.listStorage.data.values.join().toLowerCase();
    for (final secret in [
      '987654',
      'cost',
      'price',
      'token',
      'password',
      'sn-dl-0001',
      'sn-1',
      'toz temizliği',
      'çantasıyla',
    ]) {
      expect(all, isNot(contains(secret)));
    }
  });

  group('T10 oturum (FR-63)', () {
    Future<AppHarness> openAssets(WidgetTester tester) async {
      final app = await openAt(tester, 'ADMIN', '/assets');
      expect(app.listStorage.data, isNotEmpty);
      return app;
    }

    testWidgets('çıkışta kopyalar silinir', (tester) async {
      final app = await openAssets(tester);
      await app.auth.logout();
      await tester.pumpAndSettle();
      expect(app.listStorage.data, isEmpty);
    });

    testWidgets('oturum bitince (401) kopyalar silinir, giriş ekranı gelir', (
      tester,
    ) async {
      final app = await openAssets(tester);
      app.responses['/v1/assets'] = failure(401, 'x');
      await pullDown(tester, find.byType(AppListRow));
      expect(app.auth.status, AuthStatus.signedOut);
      expect(find.byType(AppListRow), findsNothing);
      expect(app.listStorage.data, isEmpty);
    });

    testWidgets('oturum doğrulanamazsa (internetsiz açılış) kopya görünmez '
        've okunmaz', (tester) async {
      final before = await openAssets(tester);
      await tester.pumpWidget(const SizedBox());
      final app = AppHarness(token: 't', listStorage: before.listStorage);
      app.repo.onFetchMe = () async => throw const AppException.network();
      await app.pump(tester);
      expect(app.auth.status, AuthStatus.unknown);
      expect(find.byType(AppListRow), findsNothing);
      expect(find.byType(OfflineBanner), findsNothing);
      expect(before.listStorage.data, isNotEmpty, reason: 'sahibine kalır');
    });

    testWidgets('rolü düşürülen kullanıcı eski rolün listesini görmez '
        '(FR-09)', (tester) async {
      final before = await openAssets(tester);
      await _reopenOffline(tester, before, '/assets', role: 'EMPLOYEE');
      expect(find.byType(AppListRow), findsNothing);
      expect(find.text(AppErrorMessages.network), findsOneWidget);
    });
  });
}
