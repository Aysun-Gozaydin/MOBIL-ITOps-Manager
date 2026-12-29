import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../fakes/fake_http_adapter.dart';
import '../fakes/pump_app.dart';
import '../fakes/sample_assets.dart';
import '../fakes/sample_assignments.dart';
import '../fakes/sample_catalog.dart';
import '../fakes/sample_user.dart';
import '../screens/assets/asset_test_helpers.dart' show networkError;
import '../screens/search/search_test_helpers.dart';

/// Denetlenen bir ekran. [role] yoksa oturum açılmaz; [then] ekran açıldıktan sonra yapılır.
class CheckedScreen {
  const CheckedScreen(
    this.name,
    this.location, {
    this.role,
    this.then,
    this.responses = const {},
    this.thenOffline = false,
  });

  final String name;
  final String location;
  final String? role;
  final Future<void> Function(WidgetTester tester)? then;
  final Map<String, Future<ResponseBody> Function()> responses;

  /// Ekran açıldıktan sonra internet kesilir ve liste yenilenir.
  final bool thenOffline;

  Future<void> open(WidgetTester tester) async {
    final app = AppHarness(
      token: role == null ? null : 't',
      introSeen: location != '/intro',
    );
    if (role case final role?) {
      app.repo.onFetchMe = () async => sampleUser(role: role);
    }
    for (final user in accountsJson()) {
      app.responses['/v1/users/${user['userId']}'] = () async =>
          jsonResponse(user, 200);
      app.responses['/v1/employees/${user['employeeId']}'] = () async =>
          jsonResponse(employeeJson(id: user['employeeId'] as int), 200);
    }
    app.responses['/v1/departments'] = () async =>
        jsonResponse(departmentsJson(), 200);
    app.responses['/v1/asset-categories'] = () async =>
        jsonResponse(categoriesJson(), 200);
    if (location == '/search') app.responses.addAll(searchResponses());
    app.responses.addAll(responses);
    await app.pump(tester);
    final router = GoRouter.of(tester.element(find.byType(Scaffold).last));
    router.go(location);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    // Yönlendirilen adres, başka ekranı iki kez denetlemek olurdu.
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      Uri.parse(location).path,
    );
    await then?.call(tester);
    if (thenOffline) await goOffline(tester, app);
  }
}

/// Sunucuya ulaşılamaz olur; açık liste yenilenince bunu fark eder.
Future<void> goOffline(WidgetTester tester, AppHarness app) async {
  for (final path in app.responses.keys.toList()) {
    app.responses[path] = networkError;
  }
  // Beklenmez: cevap, test saati ilerleyince gelir.
  unawaited(
    tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh(),
  );
  await tester.pumpAndSettle();
  // "Sunucuya ulaşılamadı" mesajı kapanır, geriye şerit kalır.
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
}

Future<void> Function(WidgetTester) _tap(Finder Function() finder) =>
    (tester) async {
      await tester.ensureVisible(finder());
      await tester.pumpAndSettle();
      await tester.tap(finder());
      await tester.pumpAndSettle();
    };

Future<void> Function(WidgetTester) _reportTab(String name) =>
    _tap(() => find.widgetWithText(Tab, name));

/// Uygulamanın 32 ekranı (docs/07 bölüm 3); raporların sekmeleri ayrı denetlenir.
/// Açılış ekranı sunucu beklerken göründüğü için kendi testindedir.
final checkedScreens = [
  const CheckedScreen('tanıtım', '/intro'),
  const CheckedScreen('giriş', '/login'),
  CheckedScreen(
    'giriş, alan hataları',
    '/login',
    then: _tap(() => find.widgetWithText(FilledButton, 'Giriş yap')),
  ),
  const CheckedScreen('kayıt', '/register'),
  const CheckedScreen('parola', '/change-password', role: 'EMPLOYEE'),
  for (final role in ['EMPLOYEE', 'IT_STAFF', 'ADMIN'])
    CheckedScreen('ana sayfa $role', '/home', role: role),
  const CheckedScreen('diğer', '/more', role: 'ADMIN'),
  const CheckedScreen('cihaz listesi', '/assets', role: 'ADMIN'),
  // Şerit, soluk ekleme düğmesi ve "20 / 245 kayıt" yazısı (FR-63).
  CheckedScreen(
    'cihaz listesi, çevrimdışı',
    '/assets',
    role: 'ADMIN',
    responses: {
      '/v1/assets': () async =>
          jsonResponse(pageJson([assetListItemJson()], total: 245), 200),
    },
    thenOffline: true,
  ),
  const CheckedScreen('cihaz detayı', '/assets/1', role: 'ADMIN'),
  const CheckedScreen('cihaz formu', '/assets/new', role: 'ADMIN'),
  const CheckedScreen('okutma', '/assets/scan', role: 'IT_STAFF'),
  const CheckedScreen('talep listesi', '/tickets', role: 'IT_STAFF'),
  const CheckedScreen('talep detayı', '/tickets/12', role: 'IT_STAFF'),
  const CheckedScreen('talep formu', '/tickets/new', role: 'EMPLOYEE'),
  const CheckedScreen(
    'zimmet listesi',
    '/assignments?filter=all',
    role: 'IT_STAFF',
  ),
  const CheckedScreen('zimmet detayı', '/assignments/7', role: 'IT_STAFF'),
  const CheckedScreen('zimmet formu', '/assignments/new', role: 'IT_STAFF'),
  const CheckedScreen(
    'bakım listesi',
    '/maintenance?filter=all',
    role: 'IT_STAFF',
  ),
  const CheckedScreen('bakım detayı', '/maintenance/5', role: 'IT_STAFF'),
  const CheckedScreen('bakım formu', '/maintenance/new', role: 'IT_STAFF'),
  const CheckedScreen('bildirimler', '/notifications', role: 'EMPLOYEE'),
  const CheckedScreen('profil', '/profile', role: 'EMPLOYEE'),
  const CheckedScreen('ayarlar', '/settings', role: 'EMPLOYEE'),
  const CheckedScreen('yardım', '/help', role: 'EMPLOYEE'),
  const CheckedScreen('hakkında', '/about', role: 'EMPLOYEE'),
  const CheckedScreen('rapor, cihazlar', '/reports', role: 'ADMIN'),
  for (final tab in ['Talepler', 'Bakım', 'Maliyet'])
    CheckedScreen(
      'rapor, $tab',
      '/reports',
      role: 'ADMIN',
      then: _reportTab(tab),
    ),
  const CheckedScreen('kullanıcı listesi', '/users', role: 'ADMIN'),
  const CheckedScreen('kullanıcı detayı', '/users/22', role: 'ADMIN'),
  const CheckedScreen('kullanıcı formu', '/users/new', role: 'ADMIN'),
  const CheckedScreen('kategori listesi', '/categories', role: 'ADMIN'),
  const CheckedScreen('kategori formu', '/categories/new', role: 'ADMIN'),
  const CheckedScreen('departman listesi', '/departments', role: 'ADMIN'),
  const CheckedScreen('departman formu', '/departments/new', role: 'ADMIN'),
  const CheckedScreen('denetim kaydı', '/audit-logs', role: 'ADMIN'),
  CheckedScreen(
    'genel arama',
    '/search',
    role: 'IT_STAFF',
    then: (tester) => search(tester, 'monitör'),
  ),
];
